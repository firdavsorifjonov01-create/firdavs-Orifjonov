import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../data/repositories/feed_repository_impl.dart';
import '../../domain/entities/post.dart';
import '../../domain/entities/story.dart';
import '../../domain/repositories/feed_repository.dart';

final feedRepositoryProvider = Provider<FeedRepository>((ref) {
  ref.watch(authStateProvider); // akkaunt almashsa keshni tozalaydi
  return FeedRepositoryImpl(ref.watch(firestoreProvider), ref.watch(firebaseAuthProvider));
});

final storiesProvider = FutureProvider.autoDispose<List<StoryGroup>>(
  (ref) => ref.watch(feedRepositoryProvider).fetchStories(),
);

/// Ko'rilgan hikoyalar egalari (sessiya davomida). Keyin Firestore/local DB'ga ko'chiriladi.
final seenStoryAuthorsProvider = StateProvider<Set<String>>((_) => {});

class FeedState {
  const FeedState({required this.posts, this.hasMore = true, this.isLoadingMore = false});

  final List<Post> posts;
  final bool hasMore;
  final bool isLoadingMore;

  FeedState copyWith({List<Post>? posts, bool? hasMore, bool? isLoadingMore}) => FeedState(
        posts: posts ?? this.posts,
        hasMore: hasMore ?? this.hasMore,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      );
}

class FeedController extends AsyncNotifier<FeedState> {
  static const _pageSize = 10;
  FeedRepository get _repo => ref.read(feedRepositoryProvider);

  @override
  Future<FeedState> build() async {
    ref.watch(authStateProvider);
    final posts = await _repo.fetchFeed(limit: _pageSize);
    return FeedState(posts: posts, hasMore: posts.length == _pageSize);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// Cheksiz skroll: oxiriga yaqinlashganda chaqiriladi.
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.isLoadingMore || !current.hasMore || current.posts.isEmpty) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final more = await _repo.fetchFeed(before: current.posts.last.createdAt, limit: _pageSize);
      state = AsyncData(current.copyWith(
        posts: [...current.posts, ...more],
        hasMore: more.length == _pageSize,
        isLoadingMore: false,
      ));
    } catch (_) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
    }
  }

  void _patch(String id, Post Function(Post) fn) {
    final s = state.valueOrNull;
    if (s == null) return;
    state = AsyncData(s.copyWith(posts: [for (final p in s.posts) p.id == id ? fn(p) : p]));
  }

  Post? _find(String id) => state.valueOrNull?.posts.where((p) => p.id == id).firstOrNull;

  /// Optimistik yangilanish: UI darhol o'zgaradi, xato bo'lsa orqaga qaytadi.
  Future<void> setLike(String postId, bool like) async {
    final before = _find(postId);
    if (before == null || before.isLiked == like) return;
    _patch(postId, (p) => p.copyWith(isLiked: like, likesCount: p.likesCount + (like ? 1 : -1)));
    try {
      await _repo.setLike(postId, like);
    } catch (_) {
      _patch(postId, (_) => before);
    }
  }

  Future<void> setSaved(String postId, bool saved) async {
    final before = _find(postId);
    if (before == null || before.isSaved == saved) return;
    _patch(postId, (p) => p.copyWith(isSaved: saved));
    try {
      await _repo.setSaved(postId, saved);
    } catch (_) {
      _patch(postId, (_) => before);
    }
  }
}

final feedControllerProvider = AsyncNotifierProvider<FeedController, FeedState>(FeedController.new);
