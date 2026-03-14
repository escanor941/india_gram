import 'package:flutter/material.dart';

import '../screens/profile/profile_screen.dart';

class ProfileNavigation {
  static void openProfile(BuildContext context, String? profileId) {
    final id = profileId?.trim();
    if (id == null || id.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(profileId: id),
      ),
    );
  }
}
