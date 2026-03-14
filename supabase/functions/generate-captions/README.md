# generate-captions Edge Function

Generates caption suggestions for photo/reel posts.

## Request body

```json
{
  "postType": "photo" | "reel",
  "mood": "Casual" | "Fun" | "Aesthetic" | "Motivational" | "Minimal" | null,
  "hashtags": "#travel #sunset",
  "language": "English" | "Hinglish"
}
```

## Response body

```json
{
  "captions": ["...", "...", "..."]
}
```

## Required secrets

- `OPENAI_API_KEY`

## Deploy

```bash
supabase functions deploy generate-captions
supabase secrets set OPENAI_API_KEY=your_key_here
```
