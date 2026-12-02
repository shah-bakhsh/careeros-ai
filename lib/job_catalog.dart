bool matchesJob(Map<String,dynamic> job,{required String query,required String workMode,required String jobType,required String level}){
  final company=job['companies'];
  final companyName=company is Map?company['name']:'';
  final searchable=[job['title'],companyName,job['location'],job['category'],job['description'],...(job['required_skills'] is List?job['required_skills'] as List:const [])].where((x)=>x!=null).join(' ').toLowerCase();
  final words=query.trim().toLowerCase().split(RegExp(r'\s+')).where((word)=>word.isNotEmpty);
  return words.every(searchable.contains)&&(workMode=='all'||job['work_mode']==workMode)&&(jobType=='all'||job['employment_type']==jobType)&&(level=='all'||job['experience_level']==level);
}
bool isOpenJob(Map<String,dynamic> job,{DateTime? now}){
  final company=job['companies'];
  final deadline=DateTime.tryParse('${job['deadline']}');
  return job['status']=='published'&&job['moderated']!=true&&company is Map&&company['verified']==true&&deadline!=null&&deadline.isAfter(now??DateTime.now());
}
String applicationLabel({required bool alreadyApplied,required bool open})=>alreadyApplied?'View application':open?'Apply for this job':'Applications closed';
