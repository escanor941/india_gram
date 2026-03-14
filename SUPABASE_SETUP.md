# Supabase Backend Setup Guide

This guide will help you set up the Supabase backend for India Gram.

## Prerequisites

- Supabase account (https://supabase.com)
- Flutter SDK installed
- Git installed

## Step 1: Create Supabase Project

1. Go to https://supabase.com and sign in
2. Click "New Project"
3. Fill in project details:
   - **Name**: india-gram (or your preferred name)
   - **Database Password**: Choose a strong password (save it securely)
   - **Region**: Choose closest to your users
4. Click "Create new project"
5. Wait for project to be provisioned (~2 minutes)

## Step 2: Get Project Credentials

1. In your Supabase project dashboard, go to **Settings** → **API**
2. Copy the following:
   - **Project URL** (e.g., `https://xxxxx.supabase.co`)
   - **anon public** key (starts with `eyJ...`)

## Step 3: Configure Environment Variables

1. Create a `.env` file in the `india_gram` directory:

```bash
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key-here
```

2. Update `lib/config/supabase_config.dart`:

Replace the default values with your actual credentials:

```dart
static const String supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://your-project.supabase.co', // Replace this
);

static const String supabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'your-anon-key-here', // Replace this
);
```

## Step 4: Run Database Migrations

### Option A: Using Supabase Dashboard (Recommended for beginners)

1. Go to **SQL Editor** in your Supabase dashboard
2. Click "New query"
3. Copy and paste the contents of each migration file in order:
   - `supabase/migrations/001_initial_schema.sql`
   - `supabase/migrations/002_rls_policies.sql`
   - `supabase/migrations/003_storage_setup.sql`
   - `supabase/migrations/004_feed_functions.sql`
4. Click "Run" for each migration
5. Verify no errors appear

### Option B: Using Supabase CLI (Advanced)

1. Install Supabase CLI:
```bash
npm install -g supabase
```

2. Login to Supabase:
```bash
supabase login
```

3. Link your project:
```bash
cd india_gram
supabase link --project-ref your-project-ref
```

4. Push migrations:
```bash
supabase db push
```

## Step 5: Verify Database Setup

1. Go to **Table Editor** in Supabase dashboard
2. You should see these tables:
   - `profiles`
   - `posts`
   - `follows`
   - `likes`
   - `comments`
   - `comment_likes`

3. Go to **Database** → **Functions**
4. Verify these functions exist:
   - `get_reel_feed`
   - `get_post_with_profile`
   - `get_user_posts`
   - `increment_view_count`
   - `get_trending_posts`
   - `get_post_comments`
   - `search_posts_by_hashtag`

## Step 6: Configure Storage

1. Go to **Storage** in Supabase dashboard
2. Verify these buckets exist:
   - `profile-photos`
   - `post-images`
   - `post-videos`
   - `thumbnails`

3. For each bucket, verify policies:
   - Public read access ✓
   - Authenticated write access ✓

## Step 7: Configure Authentication

1. Go to **Authentication** → **Providers**
2. Enable **Phone** authentication:
   - Toggle "Enable Phone provider"
   - Configure SMS provider (Twilio recommended)
   - Add your Twilio credentials
3. Enable **Email** authentication:
   - Toggle "Enable Email provider"
   - Configure email templates (optional)

### Twilio Setup for Phone Auth

1. Create Twilio account: https://www.twilio.com
2. Get your credentials:
   - Account SID
   - Auth Token
   - Phone Number
3. In Supabase, go to **Authentication** → **Providers** → **Phone**
4. Select "Twilio" as SMS provider
5. Enter your Twilio credentials

## Step 8: Install Flutter Dependencies

```bash
cd india_gram
flutter pub get
```

## Step 9: Test the Setup

1. Run the app:
```bash
flutter run
```

2. The app should start without errors
3. Database errors are expected until you implement auth flow

## Step 10: Initialize Supabase in App

The app is already configured to initialize Supabase in `main.dart`.

Make sure this code is present:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase
  await SupabaseConfig.initialize();
  
  // ... rest of initialization
  
  runApp(const ProviderScope(child: IndiaGramApp()));
}
```

## Troubleshooting

### Error: "Invalid API key"
- Double-check your `SUPABASE_URL` and `SUPABASE_ANON_KEY`
- Make sure there are no extra spaces or quotes
- Verify you're using the **anon public** key, not the service role key

### Error: "relation does not exist"
- Run all migrations in order
- Check SQL Editor for any error messages
- Verify tables exist in Table Editor

### Error: "RLS policy violation"
- Verify RLS policies were created (migration 002)
- Check that RLS is enabled on all tables
- Test with authenticated user

### Storage upload fails
- Verify storage buckets exist
- Check bucket policies allow authenticated writes
- Verify file size limits

### Phone auth not working
- Verify Twilio credentials are correct
- Check Twilio account has sufficient balance
- Verify phone number format (+1234567890)

## Security Best Practices

1. **Never commit credentials**:
   - Add `.env` to `.gitignore`
   - Use environment variables in production

2. **Use Row Level Security**:
   - All tables have RLS enabled
   - Policies restrict data access appropriately

3. **Validate on client and server**:
   - Client-side validation for UX
   - Server-side validation via RLS and constraints

4. **Rotate keys regularly**:
   - Regenerate anon key periodically
   - Update in all environments

## Next Steps

1. Implement authentication UI
2. Test feed functionality
3. Implement post creation
4. Add real-time features (optional)
5. Deploy to production

## Production Deployment

### Environment Variables

Set these in your deployment platform:

```
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key
```

### Build Commands

```bash
# Android
flutter build apk --release --dart-define=SUPABASE_URL=$SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY

# iOS
flutter build ios --release --dart-define=SUPABASE_URL=$SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY
```

## Support

For issues:
1. Check Supabase logs: **Logs** → **Postgres Logs**
2. Check Flutter logs: `flutter logs`
3. Review Supabase documentation: https://supabase.com/docs

## Additional Resources

- [Supabase Documentation](https://supabase.com/docs)
- [Flutter Supabase Package](https://pub.dev/packages/supabase_flutter)
- [Row Level Security Guide](https://supabase.com/docs/guides/auth/row-level-security)
- [Storage Guide](https://supabase.com/docs/guides/storage)
