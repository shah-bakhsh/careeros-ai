-- Run once in a NEW dedicated Supabase project. Transactional installation.
begin;
create schema if not exists career_private;
revoke all on schema career_private from public;
grant usage on schema career_private to authenticated;
create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 role text not null check (role in ('candidate','employer','admin')),
 name text not null default '', headline text not null default '',
 education text not null default '', experience text not null default '',
 experience_level text not null default 'entry' check (experience_level in ('entry','junior','mid','senior')),
 skills text[] not null default '{}', location text not null default '',
 work_preference text not null default 'any' check (work_preference in ('any','remote','hybrid','onsite')),
 portfolio text not null default '', created_at timestamptz not null default now()
);
create table public.companies (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null unique references public.profiles(id) on delete cascade,
 name text not null check (length(trim(name)) between 1 and 150), description text not null default '',
 location text not null default '', website text not null default '', verified boolean not null default false,
 created_at timestamptz not null default now()
);
create table public.jobs (
 id uuid primary key default gen_random_uuid(), company_id uuid not null references public.companies(id) on delete cascade,
 title text not null check (length(trim(title)) between 1 and 150), description text not null check (length(trim(description)) between 1 and 12000),
 location text not null default '', work_mode text not null check (work_mode in ('remote','hybrid','onsite')),
 employment_type text not null check (employment_type in ('internship','full-time','part-time','contract')),
 experience_level text not null check (experience_level in ('entry','junior','mid','senior')),
 category text not null default 'Other', salary text not null default '', required_skills text[] not null default '{}',
 status text not null default 'draft' check (status in ('draft','published','closed')), moderated boolean not null default false,
 deadline timestamptz not null, created_at timestamptz not null default now()
);
create table public.resumes (
 id uuid primary key default gen_random_uuid(), candidate_id uuid not null references public.profiles(id) on delete cascade,
 path text not null unique, filename text not null, created_at timestamptz not null default now(),
 unique(id,candidate_id), check (split_part(path,'/',1)=candidate_id::text)
);
create table public.applications (
 id uuid primary key default gen_random_uuid(), job_id uuid not null references public.jobs(id) on delete cascade,
 candidate_id uuid not null references public.profiles(id) on delete cascade,
 resume_id uuid not null, cover_letter text not null default '' check(length(cover_letter)<=6000),
 status text not null default 'submitted' check (status in ('submitted','review','shortlisted','interview','offered','hired','rejected','withdrawn')),
 created_at timestamptz not null default now(), unique(job_id,candidate_id),
 foreign key(resume_id,candidate_id) references public.resumes(id,candidate_id)
);
create table public.application_status_history (
 id uuid primary key default gen_random_uuid(), application_id uuid not null references public.applications(id) on delete cascade,
 status text not null, created_at timestamptz not null default now()
);
create table public.saved_jobs (
 candidate_id uuid not null references public.profiles(id) on delete cascade, job_id uuid not null references public.jobs(id) on delete cascade,
 created_at timestamptz not null default now(), primary key(candidate_id,job_id)
);
create table public.notifications (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
 message text not null, is_read boolean not null default false, created_at timestamptz not null default now()
);
create table public.reports (
 id uuid primary key default gen_random_uuid(), reporter_id uuid not null references public.profiles(id) on delete cascade,
 job_id uuid not null references public.jobs(id) on delete cascade, reason text not null check(length(trim(reason)) between 1 and 2000),
 resolved boolean not null default false, created_at timestamptz not null default now(), unique(reporter_id,job_id)
);
create index jobs_status_deadline_idx on public.jobs(status,deadline);
create index jobs_company_idx on public.jobs(company_id);
create index applications_candidate_idx on public.applications(candidate_id);
create index applications_resume_idx on public.applications(resume_id);
create index notifications_user_idx on public.notifications(user_id,created_at desc);
create index history_application_idx on public.application_status_history(application_id);
-- Only the signup trigger may establish the initial role; admin promotion is SQL-dashboard-only.
create function career_private.new_profile() returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into public.profiles(id,role,name) values(new.id,case when new.raw_user_meta_data->>'role'='employer' then 'employer' else 'candidate' end,left(coalesce(new.raw_user_meta_data->>'name',''),150));
 return new;
end $$;
create trigger careeros_new_user after insert on auth.users for each row execute function career_private.new_profile();
create function career_private.my_role() returns text language sql stable security definer set search_path='' as $$ select role from public.profiles where id=auth.uid() $$;
revoke all on function career_private.my_role() from public;
grant execute on function career_private.my_role() to authenticated;
-- A user cannot change verification via the normal company editor.
create function career_private.protect_company() returns trigger language plpgsql set search_path='' as $$
begin
 if tg_op='INSERT' then
  if new.verified then raise exception 'Verification is administrator-only'; end if;
 elsif old.verified is distinct from new.verified and career_private.my_role() is distinct from 'admin' then
  raise exception 'Verification is administrator-only';
 end if;
 return new;
end $$;
create trigger protect_company before insert or update on public.companies for each row execute function career_private.protect_company();
-- Revoke default grants, then grant only the operations/columns required by the client.
revoke all on public.profiles,public.companies,public.jobs,public.resumes,public.applications,public.application_status_history,public.saved_jobs,public.notifications,public.reports from anon,authenticated;
grant select on public.profiles,public.companies,public.jobs,public.resumes,public.applications,public.application_status_history,public.saved_jobs,public.notifications,public.reports to authenticated;
grant update(name,headline,education,experience,experience_level,skills,location,work_preference,portfolio) on public.profiles to authenticated;
grant insert(owner_id,name,description,location,website) on public.companies to authenticated;
grant update(name,description,location,website,verified) on public.companies to authenticated;
grant insert(company_id,title,description,location,work_mode,employment_type,experience_level,category,salary,required_skills,status,deadline) on public.jobs to authenticated;
grant update(title,description,location,work_mode,employment_type,experience_level,category,salary,required_skills,status,deadline,moderated) on public.jobs to authenticated;
grant insert(candidate_id,path,filename) on public.resumes to authenticated;
grant insert(job_id,candidate_id,resume_id,cover_letter) on public.applications to authenticated;
grant update(status) on public.applications to authenticated;
grant insert(candidate_id,job_id),delete on public.saved_jobs to authenticated;
grant update(is_read) on public.notifications to authenticated;
grant insert(reporter_id,job_id,reason),update(resolved) on public.reports to authenticated;
-- Enable RLS on every exposed table.
alter table public.profiles enable row level security;
alter table public.companies enable row level security;
alter table public.jobs enable row level security;
alter table public.resumes enable row level security;
alter table public.applications enable row level security;
alter table public.application_status_history enable row level security;
alter table public.saved_jobs enable row level security;
alter table public.notifications enable row level security;
alter table public.reports enable row level security;
create policy profiles_read on public.profiles for select to authenticated using (id=(select auth.uid()) or career_private.my_role()='admin' or exists(select 1 from public.applications a join public.jobs j on j.id=a.job_id join public.companies c on c.id=j.company_id where a.candidate_id=profiles.id and c.owner_id=(select auth.uid())));
create policy profiles_update on public.profiles for update to authenticated using(id=(select auth.uid())) with check(id=(select auth.uid()));
create policy companies_read on public.companies for select to authenticated using(verified or owner_id=(select auth.uid()) or career_private.my_role()='admin');
create policy companies_insert on public.companies for insert to authenticated with check(owner_id=(select auth.uid()) and career_private.my_role()='employer' and not verified);
create policy companies_update on public.companies for update to authenticated using(owner_id=(select auth.uid()) or career_private.my_role()='admin') with check(owner_id=(select auth.uid()) or career_private.my_role()='admin');
create function career_private.has_applied(job uuid) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.applications where job_id=job and candidate_id=auth.uid()) $$;
revoke all on function career_private.has_applied(uuid) from public;
grant execute on function career_private.has_applied(uuid) to authenticated;
create policy jobs_read on public.jobs for select to authenticated using(career_private.my_role()='admin' or career_private.has_applied(id) or exists(select 1 from public.companies c where c.id=jobs.company_id and (c.owner_id=(select auth.uid()) or (c.verified and jobs.status='published' and jobs.deadline>now()))));
create policy jobs_insert on public.jobs for insert to authenticated with check(career_private.my_role()='employer' and exists(select 1 from public.companies c where c.id=jobs.company_id and c.owner_id=(select auth.uid()) and (jobs.status<>'published' or (c.verified and not jobs.moderated and jobs.deadline>now()))));
create policy jobs_update on public.jobs for update to authenticated using(career_private.my_role()='admin' or exists(select 1 from public.companies c where c.id=jobs.company_id and c.owner_id=(select auth.uid()))) with check(career_private.my_role()='admin' or exists(select 1 from public.companies c where c.id=jobs.company_id and c.owner_id=(select auth.uid()) and (jobs.status<>'published' or (c.verified and not jobs.moderated and jobs.deadline>now()))));
-- A moderated job cannot be republished by its owner. Only administrators may change moderation.
create function career_private.protect_job() returns trigger language plpgsql set search_path='' as $$
begin
 if old.moderated is distinct from new.moderated and career_private.my_role() is distinct from 'admin' then
  raise exception 'Moderation is administrator-only';
 end if;
 if new.moderated and new.status='published' then raise exception 'Moderated listing cannot be published'; end if;
 return new;
end $$;
create trigger protect_job before update on public.jobs for each row execute function career_private.protect_job();
revoke all on function career_private.protect_job() from public;
-- Keep authorization independent of the jobs public-visibility policy for historical applications.
create function career_private.owns_job(job uuid) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.jobs j join public.companies c on c.id=j.company_id where j.id=job and c.owner_id=auth.uid()) $$;
revoke all on function career_private.owns_job(uuid) from public;
grant execute on function career_private.owns_job(uuid) to authenticated;
create policy applications_read on public.applications for select to authenticated using(candidate_id=(select auth.uid()) or career_private.owns_job(job_id));
create policy applications_insert on public.applications for insert to authenticated with check(candidate_id=(select auth.uid()) and career_private.my_role()='candidate' and status='submitted' and exists(select 1 from public.jobs j join public.companies c on c.id=j.company_id where j.id=applications.job_id and j.status='published' and j.deadline>now() and c.verified));
create policy applications_update on public.applications for update to authenticated using(candidate_id=(select auth.uid()) or career_private.owns_job(job_id)) with check(candidate_id=(select auth.uid()) or career_private.owns_job(job_id));
create policy resumes_read on public.resumes for select to authenticated using(candidate_id=(select auth.uid()) or exists(select 1 from public.applications a where a.resume_id=resumes.id and career_private.owns_job(a.job_id)));
create policy resumes_insert on public.resumes for insert to authenticated with check(candidate_id=(select auth.uid()) and career_private.my_role()='candidate');
create policy saved_read on public.saved_jobs for select to authenticated using(candidate_id=(select auth.uid()));
create policy saved_insert on public.saved_jobs for insert to authenticated with check(candidate_id=(select auth.uid()) and career_private.my_role()='candidate' and exists(select 1 from public.jobs j where j.id=saved_jobs.job_id and j.status='published' and j.deadline>now()));
create policy saved_delete on public.saved_jobs for delete to authenticated using(candidate_id=(select auth.uid()));
create policy history_read on public.application_status_history for select to authenticated using(exists(select 1 from public.applications a where a.id=application_status_history.application_id));
create policy notifications_read on public.notifications for select to authenticated using(user_id=(select auth.uid()));
create policy notifications_update on public.notifications for update to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()));
create policy reports_read on public.reports for select to authenticated using(reporter_id=(select auth.uid()) or career_private.my_role()='admin');
create policy reports_insert on public.reports for insert to authenticated with check(reporter_id=(select auth.uid()) and exists(select 1 from public.jobs j where j.id=reports.job_id));
create policy reports_update on public.reports for update to authenticated using(career_private.my_role()='admin') with check(career_private.my_role()='admin');
-- Verify a real uploaded object exists before registering the resume.
create function career_private.check_resume_object() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.candidate_id is distinct from auth.uid() or not exists(select 1 from storage.objects where bucket_id='resumes' and name=new.path) then
  raise exception 'Upload the resume file first';
 end if;
 return new;
end $$;
create trigger check_resume_object before insert on public.resumes for each row execute function career_private.check_resume_object();
revoke all on function career_private.check_resume_object() from public;
-- Serialize submission with closing the vacancy or revoking verification.
create function career_private.check_open_job() returns trigger language plpgsql security definer set search_path='' as $$
declare j_status text; j_deadline timestamptz; c_verified boolean;
begin
 if new.candidate_id is distinct from auth.uid() then raise exception 'Not authorized'; end if;
 select j.status,j.deadline,c.verified into j_status,j_deadline,c_verified
 from public.jobs j join public.companies c on c.id=j.company_id where j.id=new.job_id for share of j,c;
 if not found or j_status<>'published' or j_deadline<=clock_timestamp() or not c_verified then raise exception 'This vacancy is no longer open'; end if;
 return new;
end $$;
create trigger check_open_job before insert on public.applications for each row execute function career_private.check_open_job();
revoke all on function career_private.check_open_job() from public;
-- State transitions enforced on the server, not only the Flutter UI.
create function career_private.application_transition() returns trigger language plpgsql set search_path='' as $$
begin
 if old.status=new.status then return new; end if;
 if old.status in ('hired','rejected','withdrawn') then raise exception 'Application is final'; end if;
 if old.candidate_id=auth.uid() then
  if new.status<>'withdrawn' then raise exception 'Candidate can only withdraw'; end if;
 elsif career_private.owns_job(old.job_id) then
  if not (new.status='rejected' or (old.status='submitted' and new.status='review') or (old.status='review' and new.status='shortlisted') or (old.status='shortlisted' and new.status='interview') or (old.status='interview' and new.status='offered') or (old.status='offered' and new.status='hired')) then raise exception 'Invalid status transition'; end if;
 else raise exception 'Not authorized'; end if;
 return new;
end $$;
create trigger application_transition before update on public.applications for each row execute function career_private.application_transition();
-- Private trigger writes trusted status history and notifications.
create function career_private.application_event() returns trigger language plpgsql security definer set search_path='' as $$
declare job_title text; employer uuid;
begin
 if tg_op='UPDATE' then if new.status=old.status then return new; end if; end if;
 select j.title,c.owner_id into job_title,employer from public.jobs j join public.companies c on c.id=j.company_id where j.id=new.job_id;
 insert into public.application_status_history(application_id,status) values(new.id,new.status);
 insert into public.notifications(user_id,message) values(new.candidate_id,job_title||': '||new.status);
 if tg_op='INSERT' then insert into public.notifications(user_id,message) values(employer,'New application for '||job_title); end if;
 return new;
end $$;
create trigger application_event after insert or update on public.applications for each row execute function career_private.application_event();
-- Private bucket; only owner or employer receiving an application may read a resume.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('resumes','resumes',false,5242880,array['application/pdf']);
create policy career_resume_upload on storage.objects for insert to authenticated with check(bucket_id='resumes' and (storage.foldername(name))[1]=(select auth.uid())::text and career_private.my_role()='candidate');
create policy career_resume_read on storage.objects for select to authenticated using(bucket_id='resumes' and ((storage.foldername(name))[1]=(select auth.uid())::text or exists(select 1 from public.resumes r where r.path=storage.objects.name and exists(select 1 from public.applications a where a.resume_id=r.id and career_private.owns_job(a.job_id)))));
create policy career_resume_cleanup on storage.objects for delete to authenticated using(bucket_id='resumes' and (storage.foldername(name))[1]=(select auth.uid())::text and not exists(select 1 from public.resumes r where r.path=storage.objects.name));
-- Private functions are not callable via public Data API.
revoke all on function career_private.new_profile(),career_private.application_event(),career_private.application_transition(),career_private.protect_company() from public;
create index if not exists applications_resume_candidate_idx on public.applications(resume_id,candidate_id);
create index if not exists reports_job_idx on public.reports(job_id);
create index if not exists resumes_candidate_idx on public.resumes(candidate_id);
create index if not exists saved_jobs_job_idx on public.saved_jobs(job_id);

commit;
