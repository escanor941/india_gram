#!/usr/bin/env python3
import re

# Read the file
with open('lib/screens/post_detail_screen.dart', 'r') as f:
    content = f.read()

# Pattern to match the FutureBuilder
old_pattern = r'                FutureBuilder<List<Map<String, dynamic>>>\(\s*future: _commentsFuture,[\s\S]*?const SizedBox\(height: 16\),'

new_text = '''                CommentsRealtimeList(postId: widget.postId),
                const SizedBox(height: 16),'''

content = re.sub(old_pattern, new_text, content)

# Write back
with open('lib/screens/post_detail_screen.dart', 'w') as f:
    f.write(content)

print('✅ Fixed comment realtime in post_detail_screen.dart')
