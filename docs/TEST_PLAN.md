# Acceptance and security test plan

**Execution status:** Not run in authoring environment; Flutter/Dart/PostgreSQL are unavailable. Run after setup in a dedicated test project. Use synthetic data.

## Build checks
- `flutter doctor -v`
- `python3 scripts/bootstrap.py`
- `flutter analyze --no-fatal-infos`
- `flutter test`
- `flutter build apk --debug --dart-define-from-file=config.local.json`
- Install APK and run on a real phone; test small display, keyboard, network loss and session restoration.

## Multi-account tests
| ID | Action | Expected |
|---|---|---|
| T01 | Register candidate and employer | Separate roles, each sees appropriate navigation |
| T02 | Restart app after login | Session restored |
| T03 | Employer attempts publishing before approval | RLS rejects |
| T04 | Admin verifies employer, employer publishes | Candidate sees listing |
| T05 | Search/filter by skill/type/mode | Appropriate results |
| T06 | Save/remove job | Saved list persists |
| T07 | Upload valid PDF / non-PDF / over 5 MB | Valid accepted, invalid rejected |
| T08 | Apply using own resume | Application and submitted history created |
| T09 | Duplicate application | Unique constraint rejects |
| T10 | Apply after close or deadline | Trigger/RLS rejects |
| T11 | Employer changes submitted to review | Candidate history and notification update |
| T12 | Employer skips invalid state | Trigger rejects |
| T13 | Candidate withdraws | Final withdrawn state, history written |
| T14 | Candidate tries to set offered/hired | Trigger rejects |
| T15 | Employer tries to view another employer's applications | Zero rows/denied |
| T16 | Candidate tries another user's resume or signed URL | Denied |
| T17 | Employer tries non-applicant resume | Denied |
| T18 | Candidate tries to update role or verify company | Column grant or RLS denies |
| T19 | Employer attempts to reopen moderated listing | Denied |
| T20 | Employer verification revoked | Listing no longer discoverable or applicable |
| T21 | Report job; admin resolves | Resolution persists |
| T22 | Skill match with missing/duplicate skills | Correct deterministic score |
| T23 | Android password recovery | Link opens reset screen, new password works |

Direct API policy tests should use the publishable key and real user JWTs, NOT the
service-role key or SQL editor owner role (which bypasses RLS). Never use real CVs.
Record device, date, pass/fail, evidence and defects for every test. A complete
production claim requires separate security and privacy review.
