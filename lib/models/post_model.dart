import 'user_model.dart';

enum PostType { video, image, text }

class PostModel {
  final String id;
  final UserModel user;
  final PostType type;
  final String mediaUrl;
  final String thumbnailUrl;
  final String caption;
  final List<String> hashtags;
  final String audioName;
  final int likesCount;        // ✅ Now immutable
  final int commentsCount;     // ✅ Now immutable
  final int sharesCount;
  final int viewsCount;
  final bool isLiked;          // ✅ Now immutable
  final DateTime createdAt;
  final double aspectRatio;
  final bool isOptimistic;

  PostModel({
    required this.id,
    required this.user,
    required this.type,
    required this.mediaUrl,
    required this.thumbnailUrl,
    required this.caption,
    this.hashtags = const [],
    this.audioName = 'Original Audio',
    this.likesCount = 0,
    this.commentsCount = 0,
    this.sharesCount = 0,
    this.viewsCount = 0,
    this.isLiked = false,
    required this.createdAt,
    this.aspectRatio = 9 / 16,
    this.isOptimistic = false,
  });

  /// Create PostModel from Supabase JSON (from feed function)
  factory PostModel.fromJson(Map<String, dynamic> json) {
    final rawMediaUrl = (json['media_url'] ?? '').toString();
    final rawPostType = json['post_type']?.toString();
    final createdAtRaw = json['created_at'] ?? json['post_created_at'];

    final normalizedThumbnail = _normalizeThumbnailUrl(
      thumbnailUrl: (json['thumbnail_url'] ?? '').toString(),
      mediaUrl: rawMediaUrl,
    );

    return PostModel(
      id: (json['post_id'] ?? json['id']).toString(),
      user: UserModel(
        id: json['user_id'],
        username: json['username'],
        displayName: json['full_name'] ?? '',
        profileImageUrl: json['profile_photo_url'] ?? json['avatar_url'] ?? '',
        isVerified: json['is_verified'] ?? false,
        isFollowing: json['is_following'] ?? false,
      ),
      type: _parsePostType(
        (rawPostType == null || rawPostType.isEmpty)
            ? _inferPostTypeFromMedia(rawMediaUrl)
            : rawPostType.toLowerCase(),
      ),
      mediaUrl: rawMediaUrl,
      thumbnailUrl: normalizedThumbnail,
      caption: json['caption'] ?? '',
      hashtags: (json['hashtags'] as List<dynamic>?)?.cast<String>() ?? [],
      audioName: json['audio_name'] ?? 'Original Audio',
      likesCount: json['likes_count'] ?? 0,
      commentsCount: json['comments_count'] ?? 0,
      sharesCount: json['shares_count'] ?? 0,
      viewsCount: json['views_count'] ?? 0,
      isLiked: json['is_liked'] ?? false,
      createdAt: createdAtRaw != null
          ? DateTime.parse(createdAtRaw.toString())
          : DateTime.now(),
      aspectRatio: (json['aspect_ratio'] as num?)?.toDouble() ?? 9 / 16,
    );
  }

  /// Create PostModel from Supabase table row
  factory PostModel.fromTableRow(Map<String, dynamic> json, UserModel user) {
    final rawMediaUrl = (json['media_url'] as String? ?? '');
    final rawThumbnailUrl = (json['thumbnail_url'] as String? ?? '');

    return PostModel(
      id: json['id'] as String,
      user: user,
      type: _parsePostType(json['post_type'] as String),
      mediaUrl: rawMediaUrl,
      thumbnailUrl: _normalizeThumbnailUrl(
        thumbnailUrl: rawThumbnailUrl,
        mediaUrl: rawMediaUrl,
      ),
      caption: json['caption'] as String? ?? '',
      hashtags: (json['hashtags'] as List<dynamic>?)?.cast<String>() ?? [],
      audioName: json['audio_name'] as String? ?? 'Original Audio',
      likesCount: json['likes_count'] as int? ?? 0,
      commentsCount: json['comments_count'] as int? ?? 0,
      sharesCount: json['shares_count'] as int? ?? 0,
      viewsCount: json['views_count'] as int? ?? 0,
      isLiked: false, // Will be set separately
      createdAt: DateTime.parse(json['created_at'] as String),
      aspectRatio: (json['aspect_ratio'] as num?)?.toDouble() ?? 9 / 16,
    );
  }

  /// Convert PostModel to Supabase JSON
  Map<String, dynamic> toJson() {
    return {
      'user_id': user.id,
      'post_type': type.name,
      'caption': caption,
      'media_url': mediaUrl.isEmpty ? null : mediaUrl,
      'thumbnail_url': thumbnailUrl.isEmpty ? null : thumbnailUrl,
      'audio_name': audioName,
      'hashtags': hashtags,
      'aspect_ratio': aspectRatio,
    };
  }

  /// Parse post type from string
  static PostType _parsePostType(String type) {
    switch (type.toLowerCase()) {
      case 'video':
        return PostType.video;
      case 'image':
        return PostType.image;
      case 'text':
        return PostType.text;
      default:
        return PostType.video;
    }
  }

  static String _inferPostTypeFromMedia(String mediaUrl) {
    final lower = mediaUrl.toLowerCase();
    if (lower.endsWith('.mp4') || lower.endsWith('.mov') || lower.endsWith('.webm') || lower.endsWith('.mkv')) {
      return 'video';
    }
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.png') || lower.endsWith('.webp') || lower.endsWith('.gif')) {
      return 'image';
    }
    return 'image';
  }

  static String _normalizeThumbnailUrl({
    required String thumbnailUrl,
    required String mediaUrl,
  }) {
    final normalizedThumbnail = thumbnailUrl.trim();
    if (normalizedThumbnail.isEmpty) return '';

    final lowerThumb = normalizedThumbnail.toLowerCase();
    final lowerMedia = mediaUrl.toLowerCase();
    final thumbIsVideo =
        lowerThumb.endsWith('.mp4') ||
        lowerThumb.endsWith('.mov') ||
        lowerThumb.endsWith('.webm') ||
        lowerThumb.endsWith('.mkv');
    final mediaIsVideo =
        lowerMedia.endsWith('.mp4') ||
        lowerMedia.endsWith('.mov') ||
        lowerMedia.endsWith('.webm') ||
        lowerMedia.endsWith('.mkv');

    if (thumbIsVideo) return '';
    if (mediaIsVideo && normalizedThumbnail == mediaUrl) return '';

    return normalizedThumbnail;
  }

  PostModel copyWith({
    String? id,
    UserModel? user,
    PostType? type,
    String? mediaUrl,
    String? thumbnailUrl,
    String? caption,
    List<String>? hashtags,
    String? audioName,
    int? likesCount,
    int? commentsCount,
    int? sharesCount,
    int? viewsCount,
    bool? isLiked,
    DateTime? createdAt,
    double? aspectRatio,
  }) {
    return PostModel(
      id: id ?? this.id,
      user: user ?? this.user,
      type: type ?? this.type,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      caption: caption ?? this.caption,
      hashtags: hashtags ?? this.hashtags,
      audioName: audioName ?? this.audioName,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      sharesCount: sharesCount ?? this.sharesCount,
      viewsCount: viewsCount ?? this.viewsCount,
      isLiked: isLiked ?? this.isLiked,
      createdAt: createdAt ?? this.createdAt,
      aspectRatio: aspectRatio ?? this.aspectRatio,
    );
  }
}
