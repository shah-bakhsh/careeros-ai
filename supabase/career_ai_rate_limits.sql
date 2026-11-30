create table if not exists career_private.career_ai_usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  day date not null,
  requests integer not null default 1 check(requests between 1 and 10),
  last_request timestamptz not null default now(),
  primary key(user_id,day)
);
alter table career_private.career_ai_usage enable row level security;
revoke all on career_private.career_ai_usage from public,anon,authenticated;
grant usage on schema career_private to service_role;
grant select,insert,update on career_private.career_ai_usage to service_role;
create or replace function public.reserve_career_ai_request(p_user uuid)
returns boolean language plpgsql security invoker set search_path='' as $$
declare accepted boolean;
begin
  insert into career_private.career_ai_usage(user_id,day,requests,last_request)
  values(p_user,(now() at time zone 'utc')::date,1,now())
  on conflict(user_id,day) do update set requests=career_ai_usage.requests+1,last_request=now()
  where career_ai_usage.requests<10 and career_ai_usage.last_request<=now()-interval '15 seconds'
  returning true into accepted;
  return coalesce(accepted,false);
end;
$$;
revoke all on function public.reserve_career_ai_request(uuid) from public,anon,authenticated;
grant execute on function public.reserve_career_ai_request(uuid) to service_role;