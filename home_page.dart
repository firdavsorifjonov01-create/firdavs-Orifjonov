import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/feed_providers.dart';
import '../../../chat/presentation/pages/inbox_page.dart';
import '../../../notifications/presentation/notifications_page.dart';
import '../widgets/post_card.dart';
import '../widgets/stories_bar.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 800) {
        ref.read(feedControllerProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(storiesProvider);
    await ref.read(feedControllerProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(feedControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Gramly',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.favorite_border), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsPage()))),
          IconButton(icon: const Icon(Icons.send_outlined), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InboxPage()))),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: feed.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              const SizedBox(height: 160),
              Center(child: Text('Lentani yuklab bo\'lmadi\n$e', textAlign: TextAlign.center)),
              Center(child: TextButton(onPressed: _refresh, child: const Text('Qayta urinish'))),
            ],
          ),
          data: (s) => ListView.builder(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: s.posts.length + 2, // [stories] + postlar + [footer]
            itemBuilder: (context, i) {
              if (i == 0) {
                return const Column(children: [StoriesBar(), Divider()]);
              }
              if (i == s.posts.length + 1) {
                if (s.isLoadingMore) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  );
                }
                if (s.posts.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(48),
                    child: Center(child: Text('Hozircha postlar yo\'q.\nFoydalanuvchilarga obuna bo\'ling!', textAlign: TextAlign.center)),
                  );
                }
                return const SizedBox(height: 24);
              }
              final post = s.posts[i - 1];
              return PostCard(key: ValueKey(post.id), post: post);
            },
          ),
        ),
      ),
    );
  }
}
