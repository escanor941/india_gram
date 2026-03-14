#!/usr/bin/env python3
"""
Delete the follow approval between dan1 and dan1294 so we can test the private screen.
This will show you the lock screen instead of posts.
"""

from supabase import create_client
import os
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_ANON_KEY = os.getenv("SUPABASE_ANON_KEY")

if not SUPABASE_URL or not SUPABASE_ANON_KEY:
    print("❌ ERROR: Missing SUPABASE_URL or SUPABASE_ANON_KEY")
    exit(1)

supabase = create_client(SUPABASE_URL, SUPABASE_ANON_KEY)

# User IDs
DAN1_ID = "acdce624-38d2-4a9c-9dbf-331adf429cb1"  # Current user (dan1)
DAN1294_ID = "b4bb8129-1b05-429e-8915-8c37081703b6"  # Private profile (dan1294)

print("🔍 Checking current follow status...")
try:
    response = supabase.table("followers").select("*").eq(
        "follower_id", DAN1_ID
    ).eq("following_id", DAN1294_ID).execute()
    
    if response.data:
        print(f"✅ Found follow record:")
        print(f"   Status: {response.data[0]['status']}")
        print("\n🗑️  Deleting approval record...")
        
        delete_response = supabase.table("followers").delete().eq(
            "follower_id", DAN1_ID
        ).eq("following_id", DAN1294_ID).execute()
        
        print("✅ Approval deleted! Now when you view dan1294, you should see the private lock screen.")
    else:
        print("❌ No follow record found between dan1 and dan1294")
        
except Exception as e:
    print(f"❌ Error: {e}")
