import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_selector/file_selector.dart';
import 'package:url_launcher/url_launcher.dart';
import 'demo_catalog.dart';

typedef RowData = Map<String, dynamic>;
final db = Supabase.instance.client;
String get uid => db.auth.currentUser!.id;
List<RowData> rows(dynamic data) => List<RowData>.from(data as List);
String str(RowData r, String k, [String fallback = '']) => (r[k] ?? fallback).toString();
RowData nested(RowData r, String k) => r[k] is Map ? Map<String,dynamic>.from(r[k] as Map) : {};
List<String> splitSkills(String value) => value.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toSet().toList();
String joined(dynamic value) => value is List ? value.join(', ') : '';
String readable(String value) => value.replaceAll('_',' ').replaceAll('onsite','on-site');

class CareerRepository {
  Future<RowData> profile() async => await db.from('profiles').select().eq('id', uid).single();
  Future<void> updateProfile(RowData fields) async { await db.from('profiles').update(fields).eq('id',uid).select('id').single(); }
  Future<List<RowData>> jobs() async => rows(await db.from('jobs').select('*, companies!inner(name,verified)').eq('companies.verified',true).eq('status','published').gt('deadline',DateTime.now().toUtc().toIso8601String()).order('created_at',ascending:false).limit(200));
  Future<RowData?> company() async => await db.from('companies').select().eq('owner_id',uid).maybeSingle();
  Future<List<RowData>> myJobs(String companyId) async => rows(await db.from('jobs').select().eq('company_id',companyId).order('created_at',ascending:false));
  Future<List<RowData>> saved() async => rows(await db.from('saved_jobs').select('job_id,jobs(*,companies(name,verified))').eq('candidate_id',uid).order('created_at',ascending:false));
  Future<({bool saved,RowData? application})> jobState(String jobId) async {
    final userId=uid;
    final savedRow=await db.from('saved_jobs').select('job_id').eq('candidate_id',userId).eq('job_id',jobId).maybeSingle();
    final application=await db.from('applications').select('*,jobs(title,companies(name))').eq('candidate_id',userId).eq('job_id',jobId).maybeSingle();
    return (saved:savedRow!=null,application:application);
  }
  Future<int> publishDemoJobs() async {
    final owner=uid;
    final employer=await profile();
    final current=await company();
    if(employer['role']!='employer'||current==null||!canPublishDemoJobs(current,owner))throw StateError('Create and approve the dedicated simulation company first.');
    final existing=await myJobs(str(current,'id'));
    final pending=missingDemoJobs(current,ownerId:owner,existing:existing,now:DateTime.now());
    if(pending.isNotEmpty)await db.from('jobs').insert(pending);
    return pending.length;
  }
  Future<void> save(String jobId) async { await db.from('saved_jobs').insert({'candidate_id':uid,'job_id':jobId}); }
  Future<void> unsave(String jobId) async { await db.from('saved_jobs').delete().eq('candidate_id',uid).eq('job_id',jobId); }
  Future<List<RowData>> resumes() async => rows(await db.from('resumes').select().eq('candidate_id',uid).order('created_at',ascending:false));
  Future<void> uploadResume() async {
    final file=await openFile(acceptedTypeGroups: const [XTypeGroup(label:'PDF documents',extensions:['pdf'],mimeTypes:['application/pdf'],uniformTypeIdentifiers:['com.adobe.pdf'])]);
    if(file==null) return;
    if(await file.length()>5*1024*1024) throw Exception('Select a valid PDF up to 5 MB.');
    final bytes=await file.readAsBytes();
    if(bytes.length<5 || bytes.length>5*1024*1024 || String.fromCharCodes(bytes.take(5))!='%PDF-') {throw Exception('Select a valid PDF up to 5 MB.');}
    final path='$uid/${DateTime.now().microsecondsSinceEpoch}.pdf';
    await db.storage.from('resumes').uploadBinary(path,bytes,fileOptions:const FileOptions(contentType:'application/pdf',upsert:false));
    try {await db.from('resumes').insert({'candidate_id':uid,'path':path,'filename':file.name});}
    catch (_) {try {await db.storage.from('resumes').remove([path]);} catch (_) {} rethrow;}
  }
  Future<void> openResume(String path) async {
    final url=await db.storage.from('resumes').createSignedUrl(path,60);
    if(!await launchUrl(Uri.parse(url),mode:LaunchMode.externalApplication)) throw Exception('No PDF viewer or browser is available.');
  }
  Future<void> apply(String jobId,String resumeId,String letter) async {await db.from('applications').insert({'job_id':jobId,'candidate_id':uid,'resume_id':resumeId,'cover_letter':letter});}
  Future<List<RowData>> applications() async => rows(await db.from('applications').select('*, jobs(title, companies(name))').eq('candidate_id',uid).order('created_at',ascending:false));
  Future<List<RowData>> applicants(String jobId) async => rows(await db.from('applications').select('*,profiles(name,headline,skills,education,experience,portfolio),resumes(path,filename)').eq('job_id',jobId).order('created_at',ascending:false));
  Future<List<RowData>> history(String id) async => rows(await db.from('application_status_history').select().eq('application_id',id).order('created_at'));
  Future<void> status(String id,String status) async {await db.from('applications').update({'status':status}).eq('id',id).select('id').single();}
  Future<List<RowData>> notifications() async => rows(await db.from('notifications').select().eq('user_id',uid).order('created_at',ascending:false).limit(100));
  Future<void> markRead(String id) async {await db.from('notifications').update({'is_read':true}).eq('id',id);}
}
final repo=CareerRepository();
