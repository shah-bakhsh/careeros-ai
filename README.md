# CareerOS AI

**Project #45 — Job Portal Application** | Flutter · Dart · Supabase · PostgreSQL

A student-first job portal with candidate and employer accounts, verified companies,
job publication, search, saved jobs, private PDF resumes, applications, status history,
notifications, administration and explainable candidate-side skill matching.

## Status

Source-level MVP implementation, not a verified production release. The authoring
runtime did not have Flutter, Dart, PostgreSQL or network package access. The Flutter
compiler, automated tests, hosted SQL installation and multi-account runtime tests
must still be run. The intelligence module uses deterministic Dart rules (not an LLM).
No API keys, real vacancies, accounts or private applicant data are included.

## 1. Prerequisites

- Flutter stable with Dart 3.6+ (recent Flutter recommended), Android SDK and JDK for Android.
- Python 3.9+ for the platform bootstrap script; Git; optional GitHub CLI.
- A NEW Supabase project. Never apply this schema to an unrelated existing project.

```bash
flutter doctor -v
python3 scripts/bootstrap.py
flutter analyze --no-fatal-infos
flutter test
```

Windows: replace `python3` with `py -3` or `python`.
The bootstrap generates Android/Linux/Web scaffolding from your installed Flutter SDK
without overwriting `lib/`, `test/`, or `pubspec.yaml`. It adds Android INTERNET permission
and an auth deep link, then resolves pinned direct dependencies. Commit the generated
platform folders, `.metadata` and `pubspec.lock` after successful validation.

## 2. Supabase setup

1. Open https://supabase.com/dashboard and create a dedicated project named `careeros-ai`.
2. SQL Editor > New query. Paste **all** of `supabase/schema.sql` and run once.
   The installation is transactional and expects an empty dedicated project.
3. Authentication > URL Configuration: add `io.careeros.app://login-callback/` to
   redirect URLs. Set the Site URL to your real web deployment or valid local web URL.
   Email confirmation may be completed in the browser; Android password recovery uses the app deep link.
   Web and Linux password recovery need platform-specific redirect configuration; Android is the MVP target.
4. Authentication: keep email confirmation enabled for real use. Configure a real SMTP service
   for production email delivery. Do not reuse personal or sensitive data in testing.
5. In the project Connect panel obtain the **project URL** and **publishable key** (legacy anon key also works).
   Never put a secret or service-role key in the app or repository.
6. Copy `config.example.json` to `config.local.json` and replace placeholders.

## 3. Run the app

```bash
cp config.example.json config.local.json
# Edit config.local.json with your project's URL and publishable key.
flutter devices
flutter run --dart-define-from-file=config.local.json
```

For Linux development:

```bash
flutter run -d linux --dart-define-from-file=config.local.json
```

For Android, connect an Android phone with USB debugging or launch an emulator,
then use the ID from `flutter devices`:

```bash
flutter run -d YOUR_ANDROID_DEVICE_ID --dart-define-from-file=config.local.json
flutter build apk --release --dart-define-from-file=config.local.json
```

The generated APK path is `build/app/outputs/flutter-apk/app-release.apk`.
A production-signed Play Store release requires a signing key and additional release checks.

## 4. Administrator setup

Register a separate test account through the app, verify its email, then run in the
Supabase SQL Editor (replace the example email with the account you created):

```sql
update public.profiles
set role = 'admin'
where id = (select id from auth.users where email = 'admin@example.com');
```

Sign out and sign in as the admin. The public app cannot assign itself the admin role.
Use a different email for the employer and candidate. Verify companies manually using
real evidence in production; the demo approval screen only records an admin decision.

## 5. Demo workflow

1. Employer registers, creates company and drafts a job.
2. Admin approves the company.
3. Employer signs back in and publishes a vacancy with a future deadline and skills.
4. Candidate registers and fills in their skills/profile; searches and saves the vacancy.
5. Candidate views advisory match and skill gaps, uploads a synthetic PDF and applies.
6. Employer views applicants and the explicitly shared resume, moves to Review then Shortlisted.
7. Candidate opens Applied and Updates to see status and history.
8. Candidate reports an inappropriate listing; admin may resolve reports or moderate jobs.

Use only fictitious demo companies and resumes unless you have consent.

## 6. Publish source to GitHub

The package includes GitHub Actions CI. Create a NEW empty repository `careeros-ai`
(choose private until you are ready to share). With GitHub CLI installed and authenticated:

```bash
git init -b main
git add .
git commit -m "Initial CareerOS job portal MVP"
gh auth login
gh repo create careeros-ai --private --source=. --remote=origin --push
```

Alternatively create an empty repo in the GitHub website, then use:

```bash
git remote add origin https://github.com/YOUR_USERNAME/careeros-ai.git
git push -u origin main
```

Never commit local configuration, signing keys or test resumes. Check the Actions tab
for analysis, test and Android build results before claiming a working release.

## 7. Documentation

- `docs/SRS.md` — scope, requirements, acceptance and limitations.
- `docs/ARCHITECTURE.md` — data model, security and intelligence design.
- `docs/TEST_PLAN.md` — functional and security test checklist.
- `supabase/schema.sql` — schema, constraints, RLS, storage and triggers.
- `supabase/verify.sql` — read-only schema inspection queries after installation.

## CareerOS 1.2 quick launch
The dedicated CareerOS public URL and publishable key are defaults. After bootstrap, run `flutter run -d chrome --web-port=8080` or `flutter run -d emulator-5554`. Explicit Dart defines override defaults. For labeled training vacancies and role acceptance, see [demo and release guide](docs/DEMO_AND_RELEASE.md). Never commit provider secrets.

## RochPath branding (v1.3)
RochPath is the working public identity of the existing CareerOS AI university project. Repository, Dart package, Android application ID, auth callback scheme, Supabase project, database and accounts remain unchanged. Run `python3 scripts/bootstrap.py` for a clean checkout or `python3 scripts/apply_brand.py` for existing platform directories. Then run Flutter as usual. See [brand guide](docs/BRAND.md).