import '../config/supabase_config.dart';

/// Manual SQL execution to create/update get_home_feed function
/// ✅ Database = Authority, Flutter = Viewer + Sender
Future<void> ensureGetHomeFeedExists() async {
  try {
    const sql = '''
    CREATE OR REPLACE FUNCTION get_home_feed(
        uid UUID,
        p_limit INTEGER DEFAULT 20,
        p_cursor TIMESTAMP WITH TIME ZONE DEFAULT NULL
    )
    RETURNS TABLE (
        post_id UUID,
        user_id UUID,
        post_type TEXT,
        caption TEXT,
        media_url TEXT,
        likes_count INTEGER,
        comments_count INTEGER,
        views_count INTEGER,
        post_created_at TIMESTAMP WITH TIME ZONE,
        is_liked BOOLEAN,
        username TEXT,
        full_name TEXT,
        profile_photo_url TEXT,
        is_verified BOOLEAN
    ) AS \$\$
    BEGIN
        RETURN QUERY
        SELECT 
            p.id AS post_id,
            p.user_id,
            p.post_type::text,
            p.caption,
            p.media_url,
            p.likes_count,
            p.comments_count,
            p.views_count,
            p.created_at AS post_created_at,
            EXISTS(
                SELECT 1 FROM likes l 
                WHERE l.user_id = uid 
                AND l.post_id = p.id
            ) AS is_liked,
            prof.username,
            prof.full_name,
            prof.profile_photo_url,
            prof.is_verified
        FROM posts p
        INNER JOIN profiles prof ON p.user_id = prof.id
        WHERE 
            (p_cursor IS NULL OR p.created_at < p_cursor)
            AND (
            p.user_id = uid
            OR EXISTS(
                SELECT 1 FROM followers f
                WHERE f.follower_id = uid
                AND f.following_id = p.user_id
                AND f.status = 'approved'
            )
            )
        ORDER BY p.created_at DESC
        LIMIT p_limit;
    END;
    \$\$ LANGUAGE plpgsql SECURITY DEFINER;
    ''';

    await SupabaseConfig.client.rpc('execute_sql', params: {'sql': sql});
    print('✅ get_home_feed function updated (Database = Authority)');
  } catch (e) {
    print('ℹ️ get_home_feed check: $e (might already exist)');
  }
}
