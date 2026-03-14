import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/follow_request_model.dart';
import '../../services/follow_service_v2.dart';
import '../../utils/constants.dart';

class FollowRequestsScreen extends ConsumerStatefulWidget {
  const FollowRequestsScreen({super.key});

  @override
  ConsumerState<FollowRequestsScreen> createState() =>
      _FollowRequestsScreenState();
}

class _FollowRequestsScreenState extends ConsumerState<FollowRequestsScreen> {
  final _followService = FollowServiceV2();
  late Future<List<FollowRequest>> _requestsFuture;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  void _loadRequests() {
    setState(() {
      _requestsFuture = _fetchFollowRequests();
    });
  }

  Future<List<FollowRequest>> _fetchFollowRequests() async {
    try {
      final requests = await _followService.getPendingFollowRequests();
      return requests.map((req) => FollowRequest.fromMap(req)).toList();
    } catch (e) {
      debugPrint('Error fetching follow requests: $e');
      return [];
    }
  }

  Future<void> _approveRequest(String followerId, String requestId) async {
    try {
      await _followService.approveFollowRequest(followerId);
      
      // NOTE: Removed manual incrementFollowers() - database trigger + realtime listener handle this automatically
      
      // 🗑️ Delete notification after approval
      try {
        await Supabase.instance.client
            .from('notifications')
            .delete()
            .eq('id', requestId);
        debugPrint('✅ Notification deleted: $requestId');
      } catch (e) {
        debugPrint('⚠️ Error deleting notification: $e');
      }
      
      _loadRequests();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Follow request approved'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
          ),
        );
      }
    }
  }

  Future<void> _rejectRequest(String followerId) async {
    try {
      await _followService.rejectFollowRequest(followerId);
      _loadRequests();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Follow request rejected'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Follow Requests'),
        elevation: 0,
      ),
      body: FutureBuilder<List<FollowRequest>>(
        future: _requestsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          final requests = snapshot.data ?? [];

          if (requests.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.person_add_disabled_outlined,
                    size: 64,
                    color: AppConstants.textSecondaryColor,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No follow requests',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'When someone requests to follow you,\nit will appear here',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppConstants.textSecondaryColor,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            itemCount: requests.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final request = requests[index];
              return _FollowRequestTile(
                request: request,
                onApprove: () => _approveRequest(request.followerId, request.id),
                onReject: () => _rejectRequest(request.followerId),
              );
            },
          );
        },
      ),
    );
  }
}

class _FollowRequestTile extends StatelessWidget {
  final FollowRequest request;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _FollowRequestTile({
    required this.request,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMedium,
        vertical: AppConstants.paddingSmall,
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 28,
            backgroundColor: AppConstants.surfaceColor,
            backgroundImage: request.followerAvatarUrl != null
                ? NetworkImage(request.followerAvatarUrl!)
                : null,
            child: request.followerAvatarUrl == null
                ? const Icon(Icons.person)
                : null,
          ),
          const SizedBox(width: 12),
          // User info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.followerFullName ?? request.followerUsername,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                Text(
                  '@${request.followerUsername}',
                  style: const TextStyle(
                    color: AppConstants.textSecondaryColor,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          // Action buttons
          SizedBox(
            width: 100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      side: const BorderSide(
                        color: AppConstants.textSecondaryColor,
                      ),
                    ),
                    child: const Text(
                      'Reject',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onApprove,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      backgroundColor: AppConstants.primaryColor,
                    ),
                    child: const Text(
                      'Approve',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
