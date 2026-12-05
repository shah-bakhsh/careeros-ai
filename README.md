# RochPath — AI-assisted career workspace

**Project #45 — Job Portal Application** | Flutter · Dart · Supabase · PostgreSQL

RochPath (formerly CareerOS AI) connects students, graduates and employers through job discovery, career guidance and recruitment workflows. It uses real Supabase records, not simulated success messages.

## Quick start (existing project)

```bash
git pull --ff-only origin main
python3 scripts/bootstrap.py
flutter analyze --no-fatal-infos
flutter test
flutter run -d chrome --web-port=8080
```

Android: launch an emulator, check `flutter devices`, then run `flutter run -d emulator-5554` (replace the ID if needed). Linux: `flutter run -d linux`. The bootstrap requires Flutter and Python 3.9+; Python is setup tooling, not application logic. For a release APK use `flutter build apk --release`; public distribution requires release signing.

## Backend
The original dedicated CareerOS Supabase project public URL and publishable key are defaults. No service-role or Gemini secret belongs in the app. To use a different dedicated project, copy config.example.json to config.local.json, fill its public values, and run with --dart-define-from-file=config.local.json. Do not run schema.sql again on an installed database or on an unrelated project. Fresh installations require schema.sql and the additional AI rate-limit migration and Edge Function setup in docs/AI_SETUP.md.

For Android recovery allow io.careeros.app://login-callback/ in Supabase redirect URLs. Web/Linux password recovery still requires platform-specific configuration. For real users enable email confirmation and production SMTP. Disable confirmation only in a controlled demo; it applies to all roles.

## Administrator setup
Create a separate account you control, then use the SQL Editor as project owner to promote that exact account (replace the example email):

```sql
update public.profiles set role='admin'
where id=(select id from auth.users where email='admin@example.com');
```

Sign out and back in as that account. Public users cannot assign themselves admin privileges. Verify real companies using real evidence.

## Demonstrate the full recruitment cycle
1. Create a dedicated employer account and company named exactly CareerOS Demo Company (Simulation).
2. Sign in as your administrator and approve only that company.
3. Sign back in as the employer, open Vacancies and click Publish demo jobs. This inserts missing labeled training listings using normal employer permissions; no SQL is needed for this step. Existing demo titles, including closed listings, are skipped. Do not publish concurrently from multiple sessions.
4. Sign in as a student, complete the profile, browse/search/filter, save jobs, upload a synthetic PDF and apply.
5. Employer opens Applicants and updates recruitment stages. Candidate views Applied, history and Updates. Admin can moderate reports.
6. Career Studio supports semantic matching and optional consented Gemini coaching. See docs/AI_SETUP.md.

Never use real personal resumes for simulation. Demo listings are not real job offers. The optional original SQL seed remains in supabase/demo_jobs.sql.

## Release evidence and documentation
- GitHub Actions runs analysis, unit/widget tests and Android/web builds.
- [Brand guide](docs/BRAND.md)
- [Demo and release guide](docs/DEMO_AND_RELEASE.md)
- [AI setup](docs/AI_SETUP.md)
- [Requirements](docs/SRS.md), [architecture](docs/ARCHITECTURE.md), [test plan](docs/TEST_PLAN.md)
- supabase/schema.sql, supabase/verify.sql

Automated builds do not prove live recruitment, file upload, email recovery or AI inference. The current release still requires the live acceptance checks and commercial trademark clearance. The Gemini Edge Function uses TypeScript server-side; obtain teacher approval if the Dart-only requirement extends beyond the Flutter client and database.
