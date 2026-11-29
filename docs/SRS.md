# Software Requirements Specification — CareerOS AI

Academic category: #45 Job Portal Application. Sixth-semester application development.

## Purpose
Connect students and graduates with employer-posted vacancies and help candidates understand skill gaps. Employers manage their own listings and applications. Administrators moderate the marketplace.

## MVP requirements
| ID | Requirement | Acceptance condition |
|---|---|---|
| FR01 | Email registration, login and sign-out | Candidate and employer authenticate with distinct protected roles |
| FR02 | Candidate profile | Skills and preferences persist after relaunch |
| FR03 | Company profile and verification | Unverified employer cannot publish even via direct API |
| FR04 | Vacancy lifecycle | Owner creates draft, publishes, edits, closes; admin can moderate |
| FR05 | Search and filtering | Published open jobs filter by search, work mode, employment type |
| FR06 | Saved jobs | Candidate saves and removes a job |
| FR07 | PDF resume library | Candidate uploads valid PDF up to 5 MB; file is private |
| FR08 | Application submission | Candidate selects own resume; duplicate, closed, expired submissions rejected |
| FR09 | Employer applicant review | Employer can access only own job applicants and shared resumes |
| FR10 | Application statuses | Allowed transitions recorded in immutable history; candidate can withdraw |
| FR11 | Advisory matching | Rule-based score, matched and missing skills, unknown data handled |
| FR12 | Notifications | Status updates and new applications create database notifications |
| FR13 | Moderation | Candidate reports a listing, admin resolves report or closes listing |

## Nonfunctional requirements
- Security: RLS on every exposed table; column-level grants; private Storage; no secret keys in client.
- Accessibility: Material 3 controls, scrollable layouts, text labels, readable contrast. Validate with real device text scaling and screen reader.
- Reliability: database constraints and atomic status triggers; loading, error and empty states.
- Privacy: share candidate profile and selected resume only with the receiving company; obtain explicit consent for external AI if introduced.
- Maintainability: separate data access, matching and screens; reproducible bootstrap and CI.

## Out of scope / future development
Generative AI, embeddings, automated resume analysis, interview coaching, scholarship aggregation, push notifications, payments, employer teams, automated identity checks, candidate account deletion UI, comprehensive audit and retention workflow, pagination beyond initial 200 job records, institutional analytics, accessibility audit, production deployment. No automated employment decision-making.

## Use cases
Candidate: register → profile → discover → job details → upload resume → apply → monitor status.
Employer: register → company → admin approval → publish job → review candidates → update status.
Admin: sign in with provisioned role → verify employer → moderate job → resolve report.
