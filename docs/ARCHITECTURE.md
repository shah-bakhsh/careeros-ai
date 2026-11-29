# Architecture

## Layers
Flutter Material 3 screens -> CareerRepository / Dart matching -> Supabase Flutter SDK -> Auth + PostgreSQL + Storage.

The application uses a lightweight feature-oriented screen collection and local widget state rather than adding Riverpod/GoRouter before runtime validation. `data.dart` centralizes the key data operations; some editor/admin screens perform direct SDK calls. Android first; Linux/Web scaffolding is optional development support, not a tested target.

## Relational model
```mermaid
erDiagram
 PROFILES ||--o| COMPANIES : owns
 COMPANIES ||--o{ JOBS : posts
 PROFILES ||--o{ RESUMES : uploads
 PROFILES ||--o{ APPLICATIONS : submits
 JOBS ||--o{ APPLICATIONS : receives
 RESUMES ||--o{ APPLICATIONS : attaches
 APPLICATIONS ||--o{ APPLICATION_STATUS_HISTORY : records
 PROFILES ||--o{ SAVED_JOBS : saves
 JOBS ||--o{ SAVED_JOBS : bookmarked
 PROFILES ||--o{ NOTIFICATIONS : receives
 PROFILES ||--o{ REPORTS : submits
 JOBS ||--o{ REPORTS : reported
```

## Trust boundary
The Flutter app is untrusted; auth roles, RLS policies and column grants protect each row. Private security-definer helpers read the current authenticated role or ownership to avoid recursive RLS; triggers enforce transitions and generate history/notifications. Jobs are public to authenticated users only when verified, published and not expired; applicants can still see their historical listings. Owner-only resume uploads use UUID-prefixed object paths. Applicant resume access is granted only via an application to a job the employer owns. Private bucket URLs expire after 60 seconds; downloaded copies cannot be revoked.

## Candidate-side compatibility
Normalized case-insensitive skills: 70% of available weight. Experience level: 15%; work preference: 10%; location: 5% (not considered for remote work). Unspecified factors are omitted, and remaining weights normalized. Score is not a hiring probability, and employers do not receive a ranking. No sensitive demographic attributes used. Unit tests check normalization, matching and missing data. Education remains profile information, not a scored factor.

## Production follow-up
Verify all policy paths with multiple real test sessions, add rate limiting and abuse controls, audit role changes, immutable snapshots/retention and deletion mechanisms, ensure accessibility and privacy review, add pagination and monitoring, and validate market demand. LLM integration requires a teacher-approved secure server gateway and explicit candidate consent; no API keys in Dart source.
