import 'package:flutter/material.dart';

import '../services/profile_service.dart';
import 'main_screen.dart';

class UsernamePage extends StatefulWidget {
  const UsernamePage({super.key});

  @override
  State<UsernamePage> createState() => _UsernamePageState();
}

class _UsernamePageState extends State<UsernamePage> {
  final _usernameCtrl = TextEditingController();
  final _profileService = ProfileService();
  bool loading = false;
  String? error;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    super.dispose();
  }

  Future<void> saveUsername() async {
    final username = _usernameCtrl.text.trim();
    if (username.isEmpty) {
      setState(() => error = 'Username required');
      return;
    }

    setState(() {
      loading = true;
      error = null;
    });
    try {
      // Current user is authenticated (checked in initState)
      final available = await _profileService.isUsernameAvailable(username);
      if (!available) {
        setState(() {
          loading = false;
          error = 'Username is taken';
        });
        return;
      }

      await _profileService.setUsername(username);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => error = 'Error saving username: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a username')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _usernameCtrl,
                decoration: const InputDecoration(hintText: 'Username'),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: loading ? null : saveUsername,
                child: loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
