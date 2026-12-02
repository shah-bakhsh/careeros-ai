# CareerOS AI 1.2 — launch and acceptance
The app uses the existing CareerOS project URL and PUBLIC publishable key by default. Override with --dart-define-from-file=config.local.json for another environment. Never embed Gemini, service-role or admin credentials.

## Demonstrate all roles
1. Register a candidate with email and password. Disable Confirm email in Supabase only for a controlled classroom demo if immediate registration is required; this applies to all roles. Turn it back on for public launch.
2. Register a separate employer from the landing page. Create a dedicated company named exactly CareerOS Demo Company (Simulation).
3. Sign in using a separate admin account (promote only a trusted existing account via SQL Dashboard as documented in README). Approve the demo company. Use real verified employers for actual postings.
4. Run supabase/demo_jobs.sql in Supabase SQL Editor only if you want labeled simulated training vacancies. It is additive and avoids inserting existing titles; it refuses to run without exactly one approved demo company. It does not create accounts or change verification. Do not upload personal resumes to demonstration listings.
5. Candidate: Explore, search, filter, save, unsave, upload a synthetic PDF, apply, view status. Employer: view applicants, update stages. Candidate: confirm history and notifications. Admin: report moderation.
6. AI Career Studio: test semantic inference and consented Gemini coaching with configured secrets.
7. Before public launch, close demo jobs, enable email verification, check password recovery, privacy and release signing.

## Verification boundaries
Prior main passed CI. New 1.2 branch runs analyzer, tests, web and Android builds. The live Supabase connection was not available, so no demo SQL, auth changes, or new live AI tests were executed remotely. 
