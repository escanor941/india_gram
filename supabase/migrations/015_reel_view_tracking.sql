-- Reels view tracking (safe/id-type-agnostic)
-- Adds views_count to reels and provides RPC to count one view per user per reel.

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM information_schema.tables
    WHERE table_schema = 'public'
      AND table_name = 'reels'
  ) THEN
    ALTER TABLE public.reels
      ADD COLUMN IF NOT EXISTS views_count INTEGER NOT NULL DEFAULT 0;
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS public.reel_view_events (
  reel_id TEXT NOT NULL,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  viewed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (reel_id, user_id)
);

ALTER TABLE public.reel_view_events ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can insert own reel views" ON public.reel_view_events;
CREATE POLICY "Users can insert own reel views"
ON public.reel_view_events
FOR INSERT
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can select own reel views" ON public.reel_view_events;
CREATE POLICY "Users can select own reel views"
ON public.reel_view_events
FOR SELECT
USING (auth.uid() = user_id);

CREATE OR REPLACE FUNCTION public.record_reel_view(p_reel_id TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  current_user_id UUID;
  inserted_count INTEGER := 0;
BEGIN
  IF p_reel_id IS NULL OR LENGTH(TRIM(p_reel_id)) = 0 THEN
    RETURN;
  END IF;

  current_user_id := auth.uid();
  IF current_user_id IS NULL THEN
    RETURN;
  END IF;

  INSERT INTO public.reel_view_events (reel_id, user_id)
  VALUES (p_reel_id, current_user_id)
  ON CONFLICT DO NOTHING;

  GET DIAGNOSTICS inserted_count = ROW_COUNT;

  IF inserted_count > 0 AND to_regclass('public.reels') IS NOT NULL THEN
    UPDATE public.reels
    SET views_count = COALESCE(views_count, 0) + 1
    WHERE id::TEXT = p_reel_id;
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.record_reel_view(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.record_reel_view(TEXT) TO authenticated;