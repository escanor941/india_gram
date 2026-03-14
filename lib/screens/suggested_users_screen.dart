import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../services/suggested_users_service.dart';
import 'main_screen.dart';

class SuggestedUsersScreen extends StatefulWidget {
  const SuggestedUsersScreen({super.key});

  @override
  State<SuggestedUsersScreen> createState() => _SuggestedUsersScreenState();
}

class _SuggestedUsersScreenState extends State<SuggestedUsersScreen> {
  late Future<List<Map<String, dynamic>>> _suggestedUsersFuture;
  final _suggestedUsersService = SuggestedUsersService();
  final Set<String> _removedUsers = {};

  @override
  void initState() {
    super.initState();
    _suggestedUsersFuture = _suggestedUsersService.fetchSuggestedUsers();
  }

  Future<void> _followUser(String userId) async {
    try {
      await _suggestedUsersService.followUser(userId);
      setState(() => _removedUsers.add(userId));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error following user: $e')),
      );
    }
  }

  void _navigateToFeed() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppConstants.backgroundColor,
        elevation: 0,
        title: const Text(
          'Suggested Users',
          style: TextStyle(
            color: AppConstants.textPrimaryColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _suggestedUsersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final allUsers = snapshot.data ?? [];
          // Filter out already removed users
          final users = allUsers
              .where((user) => !_removedUsers.contains(user['id']))
              .toList();

          return Column(
            children: [
              Expanded(
                child: users.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.people_outline,
                              size: 64,
                              color: AppConstants.textSecondaryColor,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No suggestions yet.',
                              style: TextStyle(
                                color: AppConstants.textPrimaryColor,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Invite friends to join India-Gram.',
                              style: TextStyle(
                                color: AppConstants.textSecondaryColor,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: users.length,
                        itemBuilder: (context, index) {
                          final user = users[index];
                          final userId = user['id'] as String;

                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: AppConstants.dividerColor,
                                  width: 0.5,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                // Avatar
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppConstants.surfaceColor,
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.person,
                                      color: AppConstants.textSecondaryColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                // User info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user['username'] ?? 'Unknown',
                                        style: const TextStyle(
                                          color:
                                              AppConstants.textPrimaryColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Follow button
                                ElevatedButton(
                                  onPressed: () => _followUser(userId),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        AppConstants.primaryColor,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 8,
                                    ),
                                  ),
                                  child: const Text(
                                    'Follow',
                                    style: TextStyle(
                                      color: AppConstants.textPrimaryColor,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              // Go to Feed button
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: AppConstants.dividerColor,
                      width: 0.5,
                    ),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _navigateToFeed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConstants.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Go to Feed',
                      style: TextStyle(
                        color: AppConstants.textPrimaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
