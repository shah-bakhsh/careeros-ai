# CareerOS 1.1 release candidate

Design changes: responsive desktop sidebar/mobile navigation; candidate home backed by live counts; profile readiness checklist; accessible Material 3 light/dark themes; improved sign-up validation, confirm password, password visibility, persistent feedback and resend confirmation. The official Flutter file_selector replaces file_picker after Android plugin failure. Existing data and roles are unchanged.

Required before production:
- CI: dependency resolution, Dart analysis, unit tests, web build, Android debug build.
- Test actual Android, Ubuntu and deployed web builds with distinct candidate, employer and administrator accounts.
- Configure production SMTP, allowed redirect URLs, verified sender, password recovery callbacks and test delivery. Linux recovery requires a platform-specific registered callback or another approved recovery flow.
- Verify company identity before granting posting rights. Do not insert fake vacancies into live data.
- Run docs/TEST_PLAN.md; include direct API RLS negative cases, resume isolation and status transitions.
- Set up privacy notice, account deletion/retention process, rate limiting, abuse moderation, monitoring, backups, release signing and accessibility review.
- No external LLM or generative AI integration yet. Compatibility score is advisory and candidate-side only.
- Do not claim production ready until the checklist is passed. 
