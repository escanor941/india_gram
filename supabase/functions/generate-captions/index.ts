import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

type CaptionRequest = {
  postType?: string;
  mood?: string;
  hashtags?: string;
  language?: string;
};

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const openAiApiKey = Deno.env.get('OPENAI_API_KEY');
    if (!openAiApiKey) {
      return new Response(
        JSON.stringify({ error: 'OPENAI_API_KEY is not configured' }),
        {
          status: 500,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        },
      );
    }

    const body = (await req.json()) as CaptionRequest;

    const postType = (body.postType ?? 'photo').toLowerCase();
    const mood = body.mood?.trim();
    const hashtags = body.hashtags?.trim();
    const language = body.language?.trim() || 'English';

    const prompt = [
      'You are a social media caption writer for IndiaGram.',
      'Generate exactly 5 short caption options.',
      `Post type: ${postType}.`,
      `Language: ${language}.`,
      mood ? `Mood: ${mood}.` : 'Mood: neutral.',
      hashtags
          ? `Hashtag hints: ${hashtags}. Use only relevant hashtags and keep them concise.`
          : 'Include at most 2 relevant hashtags only when needed.',
      'Return a strict JSON object with this shape: {"captions":["...","...","...","...","..."]}.',
      'Do not include markdown or extra text.',
    ].join('\n');

    const openAiResponse = await fetch('https://api.openai.com/v1/chat/completions', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${openAiApiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        model: 'gpt-4o-mini',
        temperature: 0.8,
        messages: [
          {
            role: 'system',
            content: 'You generate short social captions and always return valid JSON.',
          },
          {
            role: 'user',
            content: prompt,
          },
        ],
      }),
    });

    if (!openAiResponse.ok) {
      const errorText = await openAiResponse.text();
      return new Response(
        JSON.stringify({ error: 'LLM request failed', detail: errorText }),
        {
          status: 502,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        },
      );
    }

    const completion = await openAiResponse.json();
    const raw = completion?.choices?.[0]?.message?.content;

    if (!raw || typeof raw !== 'string') {
      return new Response(
        JSON.stringify({ captions: [] }),
        { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    let parsed: unknown;
    try {
      parsed = JSON.parse(raw);
    } catch (_) {
      const lines = raw
        .split('\n')
        .map((line: string) => line.replace(/^[-*\d.\s]+/, '').trim())
        .filter((line: string) => line.length > 0)
        .slice(0, 5);

      return new Response(
        JSON.stringify({ captions: lines }),
        { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const captions =
      parsed &&
      typeof parsed === 'object' &&
      'captions' in parsed &&
      Array.isArray((parsed as { captions: unknown[] }).captions)
        ? (parsed as { captions: unknown[] }).captions
            .map((item) => String(item).trim())
            .filter((item) => item.length > 0)
            .slice(0, 5)
        : [];

    return new Response(
      JSON.stringify({ captions }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  } catch (error) {
    return new Response(
      JSON.stringify({
        error: 'Failed to generate captions',
        detail: error instanceof Error ? error.message : String(error),
      }),
      {
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      },
    );
  }
});
