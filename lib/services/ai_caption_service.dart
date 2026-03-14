import 'package:supabase_flutter/supabase_flutter.dart';

class AICaptionService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<String>> generateCaptions({
    required String postType,
    String? mood,
    String? hashtags,
    required String language,
  }) async {
    final requestBody = {
      'postType': postType,
      if (mood != null && mood.trim().isNotEmpty) 'mood': mood.trim(),
      if (hashtags != null && hashtags.trim().isNotEmpty)
        'hashtags': hashtags.trim(),
      'language': language,
    };

    final functionNames = ['generate-captions', 'generate_captions'];

    for (final functionName in functionNames) {
      try {
        final response = await _supabase.functions.invoke(
          functionName,
          body: requestBody,
        );

        final parsed = _parseCaptions(response.data);
        if (parsed.isNotEmpty) return parsed;
      } on FunctionException catch (e) {
        final message = e.toString().toLowerCase();
        final isNotFound =
            message.contains('404') || message.contains('not found');
        if (!isNotFound) {
          break;
        }
      } catch (_) {
        break;
      }
    }

    return _buildLocalFallbackCaptions(
      postType: postType,
      mood: mood,
      hashtags: hashtags,
      language: language,
    );
  }

  List<String> _parseCaptions(dynamic data) {
    if (data == null) return [];

    if (data is Map<String, dynamic>) {
      final raw = data['captions'];
      if (raw is List) {
        return raw
            .map((item) => item.toString().trim())
            .where((item) => item.isNotEmpty)
            .toList();
      }
    }

    return [];
  }

  List<String> _buildLocalFallbackCaptions({
    required String postType,
    String? mood,
    String? hashtags,
    required String language,
  }) {
    final normalizedLanguage = language.toLowerCase();
    final normalizedMood = (mood ?? 'Casual').trim();
    final typeLabel = postType.toLowerCase() == 'reel' ? 'reel' : 'photo';

    final seeds = normalizedLanguage == 'hinglish'
        ? [
            'Aaj ka vibe: $normalizedMood ✨',
            'Small moments, big feels 💫',
            'Scene set hai, energy on hai ⚡',
            'Is $typeLabel ne mood bana diya 📸',
            'Bas yahi feeling share karni thi 💜',
          ]
        : [
            'Current mood: $normalizedMood ✨',
            'Keeping it simple, keeping it real 💫',
            'Little moment, big memory 📸',
            'This $typeLabel says it all 💜',
            'Just posting this good energy ⚡',
          ];

    final tags = _normalizeHashtags(hashtags);

    return seeds
        .map((seed) {
          if (tags.isEmpty) return seed;
          return '$seed ${tags.join(' ')}';
        })
        .take(5)
        .toList();
  }

  List<String> _normalizeHashtags(String? hashtags) {
    if (hashtags == null || hashtags.trim().isEmpty) return [];

    final cleaned = hashtags
        .split(RegExp(r'[\s,]+'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .map((item) => item.startsWith('#') ? item : '#$item')
        .toSet()
        .toList();

    return cleaned.take(3).toList();
  }
}
