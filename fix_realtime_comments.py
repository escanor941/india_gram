#!/usr/bin/env python3
import re

# Read the file
with open('lib/screens/post_detail_screen.dart', 'r', encoding='utf-8') as f:
    content = f.read()

# Replace all occurrences of the FutureBuilder pattern with CommentsRealtimeList
# Match the FutureBuilder block and replace it
pattern = r'FutureBuilder<List<Map<String, dynamic>>>\(\s*future: _commentsFuture,\s*builder: \(context, snapshot\) \{[^}]*?(?:\{[^}]*\}[^}]*?)*\},\s*\),'

replacement = 'CommentsRealtimeList(postId: widget.postId),'

# Try a simpler approach - find and replace key markers
if 'FutureBuilder<List<Map<String, dynamic>>>' in content:
    # Split on the FutureBuilder
    parts = content.split('FutureBuilder<List<Map<String, dynamic>>>(')
    
    if len(parts) > 1:
        # Process first occurrence
        before = parts[0]
        after = parts[1]
        
        # Find where the FutureBuilder ends (matching braces)
        depth = 0
        i = 0
        builder_end = -1
        
        for idx, char in enumerate(after):
            if char == '{':
                depth += 1
            elif char == '}':
                depth -= 1
                if depth == 0:
                    builder_end = idx
                    break
        
        if builder_end > 0:
            # Extract the rest after the first FutureBuilder
            rest_after = after[builder_end + 2:]  # +2 for },
            
            # Reconstruct with CommentsRealtimeList
            new_content = before + 'CommentsRealtimeList(postId: widget.postId),' + rest_after
            
            # Now handle the second occurrence if it exists
            parts2 = new_content.split('FutureBuilder<List<Map<String, dynamic>>>(')
            if len(parts2) > 1:
                before2 = parts2[0]
                after2 = parts2[1]
                
                depth = 0
                for idx, char in enumerate(after2):
                    if char == '{':
                        depth += 1
                    elif char == '}':
                        depth -= 1
                        if depth == 0:
                            builder_end = idx
                            break
                
                if builder_end > 0:
                    rest_after2 = after2[builder_end + 2:]
                    new_content = before2 + 'CommentsRealtimeList(postId: widget.postId),' + rest_after2
            
            # Write back
            with open('lib/screens/post_detail_screen.dart', 'w', encoding='utf-8') as f:
                f.write(new_content)
            
            print('✅ Fixed comment sections - replaced FutureBuilder with CommentsRealtimeList')
        else:
            print('❌ Could not find end of FutureBuilder')
    else:
        print('❌ Could not find FutureBuilder pattern')
else:
    print('❌ No FutureBuilder found in file')
