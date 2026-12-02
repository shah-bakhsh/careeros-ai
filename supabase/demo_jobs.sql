-- OPT-IN training data. Register a separate employer and approve its
-- company in the admin dashboard. Never use real applicant data.
begin;
do $$
declare company uuid;
begin
  select id into company from public.companies
    where name='CareerOS Demo Company (Simulation)' and verified=true;
  if company is null then
    raise exception 'Create and approve CareerOS Demo Company (Simulation) first. No jobs inserted.';
  end if;
  if (select count(*) from public.companies where name='CareerOS Demo Company (Simulation)' and verified=true)<>1 then
    raise exception 'Exactly one approved demo company is required.';
  end if;
  insert into public.jobs(company_id,title,description,location,work_mode,employment_type,experience_level,category,salary,required_skills,status,deadline)
  select company,v.title,'SIMULATION ONLY — not a real job offer. Use only synthetic test information. '||v.description,v.location,v.mode,v.kind,'entry',v.category,'Demo compensation only',v.skills,'published',now()+interval '45 days'
  from (values
    ('[DEMO] Flutter Development Intern','Build a small mobile application, connect a database and test the user journey.','Remote','remote','internship','Software development',array['Dart','Flutter','SQL','Git']),
    ('[DEMO] Junior Web Developer','Practice accessible web interfaces and REST APIs.','Turbat','hybrid','full-time','Software development',array['HTML','CSS','JavaScript','Git']),
    ('[DEMO] AI Research Intern','Practice dataset preparation, baseline modeling and evaluation.','Remote','remote','internship','AI and data',array['Python','Machine Learning','SQL']),
    ('[DEMO] UI/UX Design Intern','Practice interviews, wireframes, prototypes and usability testing.','Turbat','onsite','internship','Design',array['Figma','Prototyping','HCI']),
    ('[DEMO] Cloud Support Trainee','Practice Linux administration and cloud deployment in a sandbox.','Remote','remote','part-time','Cloud',array['Linux','Networking','AWS']),
    ('[DEMO] Data Analyst Trainee','Practice cleaning data and presenting useful metrics in a dashboard.','Turbat','hybrid','contract','Data analysis',array['SQL','Spreadsheets','Python'])
  ) as v(title,description,location,mode,kind,category,skills)
  where not exists(select 1 from public.jobs j where j.company_id=company and j.title=v.title);
end $$;
commit;
