import 'user_model.dart';

class CommentModel {
  final String id;
  final UserModel user;
  final String text;
  final int likesCount;
  final bool isLiked;
  final DateTime createdAt;
  final String? replyToId;

  CommentModel({
    required this.id,
    required this.user,
    required this.text,
    this.likesCount = 0,
    this.isLiked = false,
    required this.createdAt,
    this.replyToId,
  });

  /// Create CommentModel from Supabase JSON (from get_post_comments function)
  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      id: json['comment_id'] as String,
      user: UserModel(
        id: json['user_id'] as String,
        username: json['username'] as String,
        displayName: json['full_name'] as String? ?? '',
        profileImageUrl: json['profile_photo_url'] as String? ?? '',
        isVerified: json['is_verified'] as bool? ?? false,
      ),
      text: json['comment_text'] as String,
      likesCount: json['likes_count'] as int? ?? 0,
      isLiked: json['is_liked'] as bool? ?? false,
      createdAt: DateTime.parse(json['comment_created_at'] as String),
      replyToId: json['reply_to_id'] as String?,
    );
  }

  /// Create CommentModel from Supabase table row
  factory CommentModel.fromTableRow(Map<String, dynamic> json, UserModel user) {
    return CommentModel(
      id: json['id'] as String,
      user: user,
      text: (json['comment_text'] as String?) ?? (json['content'] as String?) ?? '',
      likesCount: json['likes_count'] as int? ?? 0,
      isLiked: false, // Will be set separately
      createdAt: DateTime.parse(json['created_at'] as String),
      replyToId: json['reply_to_id'] as String?,
    );
  }

  /// Convert CommentModel to Supabase JSON
  Map<String, dynamic> toJson() {
    return {
      'comment_text': text,
      'reply_to_id': replyToId,
    };
  }

  CommentModel copyWith({
    String? id,
    UserModel? user,
    String? text,
    int? likesCount,
    bool? isLiked,
    DateTime? createdAt,
    String? replyToId,
  }) {
    return CommentModel(
      id: id ?? this.id,
      user: user ?? this.user,
      text: text ?? this.text,
      likesCount: likesCount ?? this.likesCount,
      isLiked: isLiked ?? this.isLiked,
      createdAt: createdAt ?? this.createdAt,
      replyToId: replyToId ?? this.replyToId,
    );
  }
}
