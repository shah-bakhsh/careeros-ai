import 'package:flutter_test/flutter_test.dart';
import 'package:careeros_ai/job_catalog.dart';

Map<String,dynamic> job({String status='published',String deadline='2030-01-01T00:00:00Z',bool verified=true})=>{'id':'a','title':'Flutter Developer','companies':{'name':'Example Studio','verified':verified},'location':'Turbat','work_mode':'remote','employment_type':'internship','experience_level':'entry','required_skills':['Dart','SQL'],'status':status,'deadline':deadline};
void main(){
  final now=DateTime.utc(2026,12,3);
  test('search matches all terms across title, company, skills and city',(){
    expect(matchesJob(job(),query:'  SQL flutter  Turbat ',workMode:'all',jobType:'all',level:'all'),isTrue);
    expect(matchesJob(job(),query:'Flutter nursing',workMode:'all',jobType:'all',level:'all'),isFalse);
  });
  test('all three filters are applied together',(){
    expect(matchesJob(job(),query:'',workMode:'remote',jobType:'internship',level:'entry'),isTrue);
    expect(matchesJob(job(),query:'',workMode:'onsite',jobType:'internship',level:'entry'),isFalse);
    expect(matchesJob(job(),query:'',workMode:'remote',jobType:'full-time',level:'entry'),isFalse);
    expect(matchesJob(job(),query:'',workMode:'remote',jobType:'internship',level:'senior'),isFalse);
  });
  test('closed, expired, unverified and malformed vacancies cannot be applied to',(){
    expect(isOpenJob(job(),now:now),isTrue);
    expect(isOpenJob(job(status:'closed'),now:now),isFalse);
    expect(isOpenJob(job(deadline:'2026-12-03T00:00:00Z'),now:now),isFalse);
    expect(isOpenJob(job(verified:false),now:now),isFalse);
    expect(isOpenJob(job(deadline:'invalid'),now:now),isFalse);
  });
  test('application state takes precedence over open status',(){
    expect(applicationLabel(alreadyApplied:true,open:false),'View application');
    expect(applicationLabel(alreadyApplied:false,open:false),'Applications closed');
    expect(applicationLabel(alreadyApplied:false,open:true),'Apply for this job');
  });
}
