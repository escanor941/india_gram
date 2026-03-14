import 'package:flutter/material.dart';
import '../core/theme/indiagram_theme.dart';

class AppConstants {
  // Brand Colors (from IndiagramTheme)
  static const Color primaryColor = IndiagramTheme.saffron;     // Gold (#FFB703)
  static const Color secondaryColor = IndiagramTheme.teal;       // Emerald (#2EC4B6)
  static const Color accentColor = IndiagramTheme.saffron;       // Saffron Gold
  static const Color backgroundColor = IndiagramTheme.background; // Deep Purple Black (#090013)
  static const Color surfaceColor = IndiagramTheme.surface;      // Card Purple (#14001F)
  static const Color cardColor = IndiagramTheme.surface;         // Card Purple
  static const Color textPrimaryColor = IndiagramTheme.textMain; // White
  static const Color textSecondaryColor = IndiagramTheme.textSoft; // Grey (#B8B3C7)
  static const Color dividerColor = IndiagramTheme.purple;       // Royal Purple
  
  // India Brand Gradient (Purple + Saffron + Teal)
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [
      IndiagramTheme.purple,   // Royal Purple
      IndiagramTheme.saffron,  // Saffron Gold
      IndiagramTheme.teal,     // Emerald Teal
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  // Sizes
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double borderRadius = 12.0;
  static const double iconSize = 24.0;
  static const double iconSizeLarge = 32.0;
  static const double avatarSizeSmall = 32.0;
  static const double avatarSizeMedium = 48.0;
  static const double avatarSizeLarge = 80.0;
  
  // Animation Durations
  static const Duration animationDurationShort = Duration(milliseconds: 200);
  static const Duration animationDurationMedium = Duration(milliseconds: 300);
  static const Duration animationDurationLong = Duration(milliseconds: 500);
  
  // Video Settings
  static const Duration videoViewCountDelay = Duration(seconds: 3);
  static const int preloadCount = 2;
  
  // Text Limits
  static const int captionMaxLines = 2;
  static const int captionMaxLength = 2200;
  static const int bioMaxLength = 150;
  static const int commentMaxLength = 500;
  
  // API (Mock)
  static const String baseUrl = 'https://api.indiagram.com';
  
  // Asset Paths
  static const String imagesPath = 'assets/images/';
  static const String videosPath = 'assets/videos/';
}

class AppStrings {
  // App
  static const String appName = 'India-Gram';
  
  // Navigation
  static const String home = 'Home';
  static const String reels = 'Reels';
  static const String discover = 'Discover';
  static const String create = 'Create';
  static const String notifications = 'Notifications';
  static const String profile = 'Profile';
  
  // Actions
  static const String like = 'Like';
  static const String comment = 'Comment';
  static const String share = 'Share';
  static const String follow = 'Follow';
  static const String following = 'Following';
  static const String unfollow = 'Unfollow';
  static const String edit = 'Edit';
  static const String delete = 'Delete';
  static const String report = 'Report';
  static const String save = 'Save';
  static const String cancel = 'Cancel';
  
  // Labels
  static const String followers = 'Followers';
  static const String followingLabel = 'Following';
  static const String posts = 'Posts';
  static const String videos = 'Videos';
  static const String views = 'views';
  static const String likes = 'likes';
  static const String comments = 'comments';
  
  // Placeholders
  static const String searchPlaceholder = 'Search';
  static const String captionPlaceholder = 'Write a caption...';
  static const String commentPlaceholder = 'Add a comment...';
  static const String bioPlaceholder = 'Add a bio...';
  
  // Messages
  static const String noNotifications = 'No notifications yet';
  static const String noPosts = 'No posts yet';
  static const String noComments = 'No comments yet';
  static const String uploadingPost = 'Uploading your post...';
  static const String postUploaded = 'Post uploaded successfully!';
  
  // Settings
  static const String settings = 'Settings';
  static const String language = 'Language';
  static const String english = 'English';
  static const String hindi = 'हिंदी';
  static const String accountSettings = 'Account Settings';
  static const String privacy = 'Privacy';
  static const String logout = 'Logout';
}
