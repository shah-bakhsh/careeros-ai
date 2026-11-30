# CareerOS AI career studio

Semantic mode uses the Supabase built-in gte-small text-embedding model to rank six curated career pathways based on candidate-provided goals and skills. The learning steps are curated, not generated. It does not rank applicants or predict employment outcomes. The existing explainable job match remains separate.

The Flutter app is Dart. The managed Supabase Edge Function uses TypeScript because that runtime requires it; verify the academic Dart-only rule permits backend functions. Apply supabase/schema.sql on a NEW database only, then supabase/career_ai_rate_limits.sql; deploy supabase/functions/career-ai/index.ts with JWT verification. The live project already has the migration.

The endpoint checks the actual auth user, candidate profile role and a server-only quota of ten requests per UTC day, with a 15 second interval. No goals or skills are persisted in the usage table. Semantic mode does not require third-party API credentials.

Optional generative coach: configure GEMINI_API_KEY and GEMINI_MODEL in the Supabase Edge Function Secrets dashboard. Use an available supported model identifier and review its cost, quotas and privacy terms. No key belongs in Dart, GitHub or config.local.json. Only explicitly consented goal/skill text is sent to Gemini. Without both secrets the coach returns a configuration message; semantic mode is still available.

Test signed-in candidate semantic mode, sign-out rejection, non-candidate rejection, rate-limit behavior, and optional Gemini response. Do not claim runtime verification until actual inference is observed.
