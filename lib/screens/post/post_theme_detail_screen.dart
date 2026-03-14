import 'package:flutter/material.dart';
import '../../features/feed/widgets/feed_card.dart';

class PostThemeDetailScreen extends StatelessWidget {
  final String postId;

  const PostThemeDetailScreen({
    super.key,
    required this.postId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Post'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          children: [
            FeedCard(postId: postId),
          ],
        ),
      ),
    );
  }
}
