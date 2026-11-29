-- Read-only structural checks; run after schema.sql in the dedicated project.
select tablename, rowsecurity from pg_tables where schemaname='public' order by tablename;
select tablename, policyname, cmd from pg_policies where schemaname in ('public','storage') order by tablename, policyname;
select id, public, file_size_limit, allowed_mime_types from storage.buckets where id='resumes';
select event_object_table, trigger_name, action_timing, event_manipulation from information_schema.triggers where trigger_schema in ('public','auth') and trigger_name in ('careeros_new_user','protect_company','protect_job','check_resume_object','check_open_job','application_transition','application_event') order by event_object_table,trigger_name;
