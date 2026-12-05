import 'package:flutter_test/flutter_test.dart';
import 'package:careeros_ai/demo_catalog.dart';
import 'package:careeros_ai/form_rules.dart';

void main(){
  final now=DateTime.utc(2026,12,5);
  final company={'id':'demo-company','name':demoCompanyName,'verified':true,'owner_id':'owner'};
  test('only approved dedicated simulation company can seed vacancies',(){
    expect(canPublishDemoJobs(company,'owner'),isTrue);
    expect(canPublishDemoJobs({...company,'verified':false},'owner'),isFalse);
    expect(canPublishDemoJobs({...company,'name':'Real company'},'owner'),isFalse);
    expect(canPublishDemoJobs(company,'other'),isFalse);
    expect(canPublishDemoJobs(null,'owner'),isFalse);
  });
  test('creates six valid labeled vacancies, skips existing titles including closed jobs',(){
    final rows=missingDemoJobs(company,ownerId:'owner',existing:[],now:now);
    expect(rows.length,6);
    expect(rows.map((r)=>r['title']).toSet().length,6);
    for(final row in rows){
      expect(row['title'].toString(),startsWith('[DEMO]'));
      expect(row['description'].toString(),contains('SIMULATION ONLY'));
      expect(row['company_id'],'demo-company');
      expect(row['status'],'published');
      expect(DateTime.parse(row['deadline'] as String).isAfter(now),isTrue);
      expect(row['required_skills'],isNotEmpty);
    }
    expect(missingDemoJobs(company,ownerId:'owner',existing:[{...rows.first,'status':'closed'}],now:now).length,5);
    expect(missingDemoJobs(company,ownerId:'owner',existing:rows,now:now),isEmpty);
    expect(()=>missingDemoJobs(company,ownerId:'other',existing:[],now:now),throwsStateError);
  });
  test('login accepts existing passwords while new registrations require eight characters',(){
    expect(passwordError('123456',register:false),isNull);
    expect(passwordError('',register:false),isNotNull);
    expect(passwordError('123456',register:true),isNotNull);
    expect(passwordError('12345678',register:true),isNull);
  });
  test('one resume is selected automatically; stale selections are cleared',(){
    final resumes=[{'id':'one'},{'id':'two'}];
    expect(selectedResume([resumes.first],null),'one');
    expect(selectedResume(resumes,'two'),'two');
    expect(selectedResume(resumes,'old'),isNull);
    expect(selectedResume([],null),isNull);
  });
}
