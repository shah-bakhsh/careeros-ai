/// Clearly labeled training listings. No changes to database permissions.
const demoCompanyName='CareerOS Demo Company (Simulation)';
bool canPublishDemoJobs(Map<String,dynamic>? company,String ownerId)=>company!=null&&ownerId.isNotEmpty&&company['owner_id']==ownerId&&company['name']==demoCompanyName&&company['verified']==true&&company['id'] is String&&(company['id'] as String).isNotEmpty;
const _templates=[
  ('Flutter Development Intern','Build a small mobile application and test the user journey.','Remote','remote','internship','Software development',['Dart','Flutter','SQL','Git']),
  ('Junior Web Developer','Practice accessible web interfaces and REST APIs.','Turbat','hybrid','full-time','Software development',['HTML','CSS','JavaScript','Git']),
  ('AI Research Intern','Practice dataset preparation, baseline modeling and evaluation.','Remote','remote','internship','AI and data',['Python','Machine Learning','SQL']),
  ('UI/UX Design Intern','Practice interviews, wireframes, prototypes and usability testing.','Turbat','onsite','internship','Design',['Figma','Prototyping','HCI']),
  ('Cloud Support Trainee','Practice Linux administration and cloud deployment in a sandbox.','Remote','remote','part-time','Cloud',['Linux','Networking','AWS']),
  ('Data Analyst Trainee','Practice cleaning data and presenting useful metrics in a dashboard.','Turbat','hybrid','contract','Data analysis',['SQL','Spreadsheets','Python']),
];
List<Map<String,dynamic>> missingDemoJobs(Map<String,dynamic> company,{required String ownerId,required List<Map<String,dynamic>> existing,required DateTime now}){
  if(!canPublishDemoJobs(company,ownerId))throw StateError('An approved dedicated simulation company is required.');
  final titles=existing.map((row)=>row['title']).toSet();
  return [for(final t in _templates)if(!titles.contains('[DEMO] '+t.$1)){
    'company_id':company['id'],'title':'[DEMO] '+t.$1,
    'description':'SIMULATION ONLY — not a real job offer. Use only synthetic test information. '+t.$2,
    'location':t.$3,'work_mode':t.$4,'employment_type':t.$5,'experience_level':'entry',
    'category':t.$6,'salary':'Demo compensation only','required_skills':t.$7,
    'status':'published','deadline':now.toUtc().add(const Duration(days:45)).toIso8601String(),
  }];
}
