#!/usr/bin/env python3
import subprocess
import sys

# Restore from git
try:
    result = subprocess.run(
        ['git', 'checkout', 'HEAD', '--', 'lib/screens/post_detail_screen.dart'],
        cwd='c:\\indiagravscode\\1\\india_gram',
        capture_output=True,
        text=True
    )
    print("Restored:", result.stdout)
    print("Errors:", result.stderr)
    sys.exit(0)
except Exception as e:
    print(f"Error: {e}")
    sys.exit(1)
