# Gramly — Instagram'ga o'xshash to'liq ilova (Flutter + Firebase + Riverpod)

## Funksiyalar xaritasi
| Talab | Qayerda |
|---|---|
| Splash, Email/parol, SMS, Google, Apple | `features/auth` (`AuthGate` sessiyani boshqaradi) |
| Bottom Navigation (5 bo'lim) | `features/main_shell/main_shell.dart` |
| Home: Stories, karusel, double-tap, layk/izoh/share/saqlash | `features/feed` |
| Kamera/galereya, crop, filtrlar, caption, location | `features/post_creation` |
| Reels (vertikal, avto-ijro, ovoz) | `features/reels` |
| Explore (staggered) + user/#heshteg qidiruv | `features/search` |
| Direct (matn + rasm, real-time) | `features/chat` |
| Push (FCM) + bildirishnomalar ro'yxati | `core/services/notification_service.dart`, `features/notifications`, `functions/` |
| Profil: tahrirlash, statistika, posts/saved, follow | `features/profile` |
| Light/Dark (tizimga moslashuvchi) | `core/theme/app_theme.dart` |

## Tuzilma
```
lib/
├─ main.dart · app.dart · firebase_options.dart (flutterfire yaratadi)
├─ core/        providers.dart · models/ · services/ · theme/ · widgets/
└─ features/    auth · main_shell · feed · post_creation · reels · search · chat · notifications · profile
                (feed: domain/data/presentation to'liq Clean Architecture;
                 qolganlarda ixchamlik uchun repository + presentation)
functions/      Cloud Functions (push, hisoblagichlar)
firestore.rules · storage.rules · firestore.indexes.json · firebase.json
```

## Ishga tushirish
```bash
# 1) Flutter platforma papkalari
flutter create . --org com.gramly --platforms android,ios
# 2) Firebase
dart pub global activate flutterfire_cli
flutterfire configure                       # firebase_options.dart
firebase deploy --only firestore,storage    # rules + indekslar + TTL (stories.expiresAt)
(cd functions && npm i) && firebase deploy --only functions   # Blaze tarifi kerak
# 3) Ilova
flutter pub get && flutter run
```
Firebase Console: Authentication'da Email, Phone, Google, Apple'ni yoqing; Firestore va Storage'ni yarating.

## Platforma sozlamalari (majburiy)
**Android** (`android/app/src/main/AndroidManifest.xml`):
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<application ...>
  <activity android:name="com.yalantis.ucrop.UCropActivity"
            android:screenOrientation="portrait"
            android:theme="@style/Theme.AppCompat.Light.NoActionBar"/>
</application>
```
`minSdkVersion 23`. Google Sign-In uchun SHA-1/SHA-256'ni Firebase'ga qo'shing.

**iOS** (`ios/Runner/Info.plist`): `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`,
`NSMicrophoneUsageDescription`. Xcode'da *Sign in with Apple*, *Push Notifications*, *Background Modes → Remote notifications*
yoqing; APNs kalitini Firebase'ga yuklang. `platform :ios, '13.0'`.

## Bilingan cheklovlar
- Kodni men ishga tushirib sinamadim (muhitda Flutter yo'q). Birinchi `flutter analyze` da kichik tuzatishlar
  chiqishi mumkin; xato matnini yuborsangiz tuzataman.
- Lenta `whereIn` bilan 30 ta obunagacha ishlaydi; kattaroq uchun fan-out (docs/firestore_schema.md).
- Reels: video siqish va thumbnail yo'q; feed postlari faqat rasm (video — Reels orqali).
- Profil rasmi/username o'zgarganda eski postlardagi denormalizatsiya qilingan nusxa yangilanmaydi.
- Qo'ng'iroqlar, xabarda "ko'rildi", hikoyaga javob, post o'chirish/tahrirlash — hali yo'q.
