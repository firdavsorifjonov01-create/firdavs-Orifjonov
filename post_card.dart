import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../domain/entities/post.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../pages/comments_page.dart';
import '../providers/feed_providers.dart';
import 'double_tap_heart.dart';

class PostCard extends ConsumerStatefulWidget {
  const PostCard({super.key, required this.post, this.onLike, this.onSave});

  final Post post;

  /// Berilmasa — lenta controller'i ishlatiladi (Home Feed). Detail sahifada lokal.
  final ValueChanged<bool>? onLike, onSave;

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> {
  final _pageController = PageController();
  int _page = 0;
  int _heartTick = 0;
  bool _captionExpanded = false;

  Post get post => widget.post;
  FeedController get _ctrl => ref.read(feedControllerProvider.notifier);

  void _setLike(bool v) => widget.onLike != null ? widget.onLike!(v) : _ctrl.setLike(post.id, v);
  void _setSaved(bool v) => widget.onSave != null ? widget.onSave!(v) : _ctrl.setSaved(post.id, v);

  void _openComments() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CommentsPage(postId: post.id)));
  void _openProfile() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProfilePage(uid: post.authorId)));

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onDoubleTap() {
    setState(() => _heartTick++);
    _setLike(true); // double-tap faqat layk qo'yadi (olib tashlamaydi)
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final multi = post.mediaUrls.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---- Sarlavha ----
        InkWell(onTap: _openProfile, child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          child: Row(
            children: [
              UserAvatar(url: post.authorAvatarUrl, radius: 16),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.authorUsername, style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (post.location != null && post.location!.isNotEmpty)
                      Text(post.location!, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              IconButton(icon: const Icon(Icons.more_horiz), onPressed: () {/* TODO: menyu */}),
            ],
          ),
        )),

        // ---- Media (karusel) + double-tap ----
        GestureDetector(
          onDoubleTap: _onDoubleTap,
          child: AspectRatio(
            aspectRatio: post.aspectRatio.clamp(0.8, 1.91), // Instagram chegaralari: 4:5 .. 1.91:1
            child: Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  controller: _pageController,
                  itemCount: post.mediaUrls.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) => CachedNetworkImage(
                    imageUrl: post.mediaUrls[i],
                    fit: BoxFit.cover,
                    memCacheWidth: 1080, // xotirani tejash
                    fadeInDuration: const Duration(milliseconds: 150),
                    placeholder: (_, __) => ColoredBox(color: theme.colorScheme.surfaceContainerHighest),
                    errorWidget: (_, __, ___) => const Center(child: Icon(Icons.broken_image_outlined, size: 40)),
                  ),
                ),
                if (multi)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(14)),
                      child: Text('${_page + 1}/${post.mediaUrls.length}',
                          style: const TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                  ),
                DoubleTapHeart(tick: _heartTick),
              ],
            ),
          ),
        ),

        // ---- Amallar paneli ----
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => _setLike(!post.isLiked),
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                      child: Icon(
                        post.isLiked ? Icons.favorite : Icons.favorite_border,
                        key: ValueKey(post.isLiked),
                        color: post.isLiked ? Colors.red : null,
                        size: 28,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.mode_comment_outlined, size: 26),
                    onPressed: _openComments,
                  ),
                  IconButton(
                    icon: const Icon(Icons.send_outlined, size: 26),
                    onPressed: () => Share.share('https://gramly.app/p/${post.id}'),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => _setSaved(!post.isSaved),
                    icon: Icon(post.isSaved ? Icons.bookmark : Icons.bookmark_border, size: 28),
                  ),
                ],
              ),
              if (multi)
                IgnorePointer(
                  child: SmoothPageIndicator(
                    controller: _pageController,
                    count: post.mediaUrls.length,
                    effect: ScrollingDotsEffect(
                      dotHeight: 6,
                      dotWidth: 6,
                      maxVisibleDots: 5,
                      activeDotColor: AppTheme.brand,
                      dotColor: Colors.grey.shade500,
                    ),
                  ),
                ),
            ],
          ),
        ),

        // ---- Layklar, caption, izohlar, vaqt ----
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (post.likesCount > 0)
                Text('${post.likesCount} ta layk', style: const TextStyle(fontWeight: FontWeight.w600)),
              if (post.caption.isNotEmpty) ...[
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: () => setState(() => _captionExpanded = !_captionExpanded),
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '${post.authorUsername} ', style: const TextStyle(fontWeight: FontWeight.w600)),
                      TextSpan(text: post.caption),
                    ]),
                    maxLines: _captionExpanded ? null : 2,
                    overflow: _captionExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                  ),
                ),
              ],
              if (post.commentsCount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: GestureDetector(
                    onTap: _openComments,
                    child: Text('${post.commentsCount} ta izohni ko\'rish',
                        style: TextStyle(color: theme.hintColor)),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 16),
                child: Text(timeago.format(post.createdAt),
                    style: TextStyle(color: theme.hintColor, fontSize: 11)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
