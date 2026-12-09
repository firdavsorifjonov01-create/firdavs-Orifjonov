# Firestore sxemasi

```
users/{uid}
  username, usernameLower, fullName, bio, avatarUrl, website,
  postsCount, followersCount, followingCount, fcmTokens: [string],
  createdAt, isPrivate
  ├─ following/{targetUid}     { createdAt }
  ├─ followers/{followerUid}   { createdAt }
  └─ saved/{postId}            { postId, createdAt }

posts/{postId}
  authorId, authorUsername, authorAvatarUrl,      // denormalizatsiya (o'qishni kamaytiradi)
  mediaUrls: [string], mediaType: 'image'|'video', aspectRatio: number,
  caption, hashtags: [string], location, likesCount, commentsCount, createdAt
  ├─ likes/{uid}               { userId, createdAt }
  └─ comments/{commentId}      { authorId, username, avatarUrl, text, likesCount, parentId?, createdAt }

stories/{storyId}
  authorId, authorUsername, authorAvatarUrl, mediaUrl, mediaType,
  createdAt, expiresAt (= createdAt + 24h)       // Firestore TTL policy: expiresAt maydoni
  └─ views/{uid}               { viewedAt }

reels/{reelId}
  authorId, authorUsername, authorAvatarUrl, videoUrl, thumbnailUrl, caption,
  audioName, likesCount, commentsCount, viewsCount, createdAt
  └─ likes/{uid}, comments/{commentId}

chats/{chatId}                 // chatId = sorted(uidA, uidB).join('_')
  participants: [uid, uid], lastMessage, lastMessageAt, unread: { uid: n }
  └─ messages/{messageId}      { senderId, text?, imageUrl?, createdAt, seenBy: [uid] }

notifications/{uid}/items/{id} { type: 'like'|'follow'|'comment', fromUid, fromUsername,
                                 fromAvatarUrl, postId?, createdAt, read }
```

## Kerakli kompozit indekslar
| Kolleksiya | Maydonlar |
|---|---|
| posts | `authorId` ASC + `createdAt` DESC |
| stories | `authorId` ASC + `expiresAt` ASC |
| posts (profil) | `authorId` ASC + `createdAt` DESC (bir xil) |
| reels | `createdAt` DESC |

## Masshtablash eslatmasi
`whereIn` 30 ta bilan cheklangan. Ko'p obunali foydalanuvchilar uchun **fan-out-on-write**:
Cloud Function `onPostCreated` post muallifining har bir follower'iga
`feeds/{followerUid}/items/{postId}` yozadi; Home Feed faqat shu kolleksiyani o'qiydi.

## Cloud Functions (keyingi qadamlarda)
- `onLikeCreated`, `onFollowCreated`, `onCommentCreated` → `notifications` + FCM push
- `onPostCreated` → fan-out, hashtags indeksi, `postsCount++`
- `onPostDeleted` → Storage fayllarini tozalash

## Xavfsizlik qoidalari (asosiy qism)
```
rules_version = '2';
service cloud.firestore {
  match /databases/{db}/documents {
    function signedIn() { return request.auth != null; }
    function isOwner(uid) { return request.auth.uid == uid; }

    match /users/{uid} {
      allow read: if signedIn();
      allow create, update: if isOwner(uid);
      match /{sub=**} { allow read: if signedIn(); allow write: if isOwner(uid); }
    }
    match /posts/{postId} {
      allow read: if signedIn();
      allow create: if signedIn() && request.resource.data.authorId == request.auth.uid;
      allow update: if signedIn() && (
        resource.data.authorId == request.auth.uid ||
        request.resource.data.diff(resource.data).affectedKeys().hasOnly(['likesCount','commentsCount']));
      allow delete: if resource.data.authorId == request.auth.uid;
      match /likes/{uid} { allow read: if signedIn(); allow write: if isOwner(uid); }
      match /comments/{id} { allow read: if signedIn();
        allow create: if signedIn(); allow delete: if resource.data.authorId == request.auth.uid; }
    }
    match /stories/{id} {
      allow read: if signedIn();
      allow create: if signedIn() && request.resource.data.authorId == request.auth.uid;
      allow delete: if resource.data.authorId == request.auth.uid;
    }
    match /chats/{chatId} {
      allow read, write: if signedIn() && request.auth.uid in resource.data.participants;
      match /messages/{m} { allow read, create: if signedIn() &&
        request.auth.uid in get(/databases/$(db)/documents/chats/$(chatId)).data.participants; }
    }
  }
}
```
> Production'da `likesCount` ni mijozdan emas, Cloud Function orqali yangilash xavfsizroq.

---
**Yangilanish:** to'liq va hozirgi xavfsizlik qoidalari `firestore.rules`, `storage.rules` fayllarida
(yuqoridagi qoidalar o'rniga shularni ishlating). `chats/{id}` hujjatiga `participantsInfo: {uid: {username, avatarUrl}}`
va `lastSenderId` qo'shilgan. Obuna hisoblagichlari va `postsCount` Cloud Functions orqali yuritiladi.
