import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/indiagram_theme.dart';
import 'notifications_provider.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Text('No notifications yet'),
            );
          }

          return ListView.builder(
            itemCount: list.length,
            itemBuilder: (_, i) {
              final n = list[i];

              final type = n['type'] as String? ?? '';
              final isRead = n['is_read'] ?? false;

              return ListTile(
                leading: Icon(
                  _icon(type),
                  color: isRead ? IndiagramTheme.textSoft : Colors.blue,
                ),
                title: Text(_title(type)),
                subtitle: Text(
                  n['created_at'].toString(),
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: isRead ? null : const Icon(Icons.circle, size: 8),
                onTap: () {
                  _markRead(n['id']);
                  _open(context, n);
                },
              );
            },
          );
        },
      ),
    );
  }

  static IconData _icon(String type) {
    switch (type) {
      case 'like':
        return Icons.favorite;
      case 'comment':
        return Icons.comment;
      case 'follow':
        return Icons.person_add;
      default:
        return Icons.notifications;
    }
  }

  static String _title(String type) {
    switch (type) {
      case 'like':
        return 'Someone liked your post';
      case 'comment':
        return 'Someone commented';
      case 'follow':
        return 'New follower';
      default:
        return 'Activity';
    }
  }

  static Future<void> _markRead(String id) async {
    final supabase = Supabase.instance.client;

    await supabase.from('notifications').update({'is_read': true}).eq('id', id);
  }

  static void _open(BuildContext context, Map n) {
    final postId = n['post_id'];

    if (postId != null) {
      Navigator.pushNamed(
        context,
        '/post',
        arguments: postId,
      );
    }
  }
}
