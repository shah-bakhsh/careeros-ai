import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data.dart';
import 'matching.dart';
import 'design.dart';
import 'welcome.dart';
import 'career_ai.dart';
import 'job_catalog.dart';
import 'demo_catalog.dart';
import 'form_rules.dart';

void toast(BuildContext c,String text) {if(c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(text)));}
String errorText(Object e) {
  if(e is PostgrestException && e.code=='23505') return 'This record already exists.';
  if(e is PostgrestException && e.code=='42501') return 'This action is not permitted.';
  if(e is AuthException) return e.message;
  if(e is PostgrestException && e.code=='P0001') return e.message;
  if(e is Exception && e.toString().startsWith('Exception: Select a valid PDF')) return 'Select a valid PDF up to 5 MB.';
  return 'Action failed. Check your connection and permissions, then retry.';
}
Future<void> action(BuildContext c,Future<void> Function() work,{String? success}) async {try {await work();if(success!=null) toast(c,success);}catch(e){toast(c,errorText(e));}}
Widget title(String t,String sub) => Padding(padding:const EdgeInsets.only(bottom:16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t,style:const TextStyle(fontSize:27,fontWeight:FontWeight.w800,letterSpacing:-.7)),const SizedBox(height:5),Text(sub)]));
Widget gap([double h=12])=>SizedBox(height:h);
Widget field(TextEditingController c,String label,{int lines=1,TextInputType? type,bool obscure=false,bool required=false})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(controller:c,decoration:InputDecoration(labelText:label),maxLines:lines,keyboardType:type,obscureText:obscure,validator:required?(v)=>(v==null||v.trim().isEmpty)?'Required':null:null));
Widget selectField(String label,String value,List<String> options,ValueChanged<String> change)=>Padding(padding:const EdgeInsets.only(bottom:12),child:DropdownButtonFormField<String>(value:value,decoration:InputDecoration(labelText:label),items:options.map((v)=>DropdownMenuItem(value:v,child:Text(readable(v)))).toList(),onChanged:(v){if(v!=null)change(v);}));
Widget panel(Widget child)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:child));
Widget empty(String t)=>Center(child:Padding(padding:const EdgeInsets.all(32),child:Text(t,textAlign:TextAlign.center)));
Future<T?> push<T>(BuildContext c,Widget w)=>Navigator.of(c).push<T>(MaterialPageRoute(builder:(_)=>w));

class AsyncPage<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext,T,VoidCallback) builder;
  const AsyncPage({super.key,required this.load,required this.builder});
  @override State<AsyncPage<T>> createState()=>_AsyncPageState<T>();
}
class _AsyncPageState<T> extends State<AsyncPage<T>> {
  late Future<T> future;
  @override void initState(){super.initState();future=widget.load();}
  void refresh(){if(mounted)setState(()=>future=widget.load());}
  @override Widget build(BuildContext c)=>FutureBuilder<T>(future:future,builder:(c,s){
    if(s.connectionState!=ConnectionState.done && !s.hasData)return const Center(child:CircularProgressIndicator());
    if(s.hasError)return Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(errorText(s.error!)),TextButton(onPressed:refresh,child:const Text('Retry'))]));
    return widget.builder(c,s.data as T,refresh);
  });
}
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override Widget build(BuildContext c)=>StreamBuilder<AuthState>(stream:db.auth.onAuthStateChange,builder:(c,s){
    final user=db.auth.currentUser;
    if(s.data?.event==AuthChangeEvent.passwordRecovery)return const PasswordScreen();
    return user==null?const PublicEntry():AsyncPage<RowData>(key:ValueKey(user.id),load:repo.profile,builder:(c,p,refresh)=>Shell(profile:p,reload:refresh));
  });
}
class PasswordScreen extends StatefulWidget {const PasswordScreen({super.key});@override State<PasswordScreen> createState()=>_PasswordScreenState();}
class _PasswordScreenState extends State<PasswordScreen>{final controller=TextEditingController();bool busy=false;@override void dispose(){controller.dispose();super.dispose();}@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Reset password')),body:Padding(padding:const EdgeInsets.all(24),child:Column(children:[field(controller,'New password',obscure:true),FilledButton(onPressed:busy?null:()async{if(controller.text.length<8){toast(c,'Use at least 8 characters.');return;}setState(()=>busy=true);await action(c,()async{await db.auth.updateUser(UserAttributes(password:controller.text));await db.auth.signOut();},success:'Password updated. Sign in again.');if(mounted)setState(()=>busy=false);},child:const Text('Save password'))])));}
class PublicEntry extends StatefulWidget {
  const PublicEntry({super.key});
  @override State<PublicEntry> createState()=>_PublicEntryState();
}
class _PublicEntryState extends State<PublicEntry>{
  String? mode;
  @override Widget build(BuildContext c){
    if(mode==null)return WelcomePage(
      onSignIn:()=>setState(()=>mode='login'),
      onCandidate:()=>setState(()=>mode='candidate'),
      onEmployer:()=>setState(()=>mode='employer'),
    );
    return PopScope(canPop:false,onPopInvokedWithResult:(didPop,result){if(!didPop)setState(()=>mode=null);},
      child:AuthScreen(initialRegister:mode!='login',initialRole:mode=='employer'?'employer':'candidate',onBack:()=>setState(()=>mode=null)));
  }
}
class AuthScreen extends StatefulWidget {
  final bool initialRegister;
  final String initialRole;
  final VoidCallback? onBack;
  const AuthScreen({super.key,this.initialRegister=false,this.initialRole='candidate',this.onBack});
  @override State<AuthScreen> createState()=>_AuthScreenState();
}
class _AuthScreenState extends State<AuthScreen>{
  final email=TextEditingController(),password=TextEditingController(),name=TextEditingController(),confirm=TextEditingController();
  final form=GlobalKey<FormState>();
  bool register=false,busy=false,visible=false,awaitingEmail=false;
  String role='candidate'; String? message;
  @override void initState(){super.initState();register=widget.initialRegister;role=widget.initialRole;}
  @override void dispose(){email.dispose();password.dispose();name.dispose();confirm.dispose();super.dispose();}
  String? validEmail(String? value)=>RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((value??'').trim())?null:'Enter a valid email address.';
  Future<void> submit() async {
    if(busy||!form.currentState!.validate())return;
    setState((){busy=true;message=null;});
    try{
      if(register){
        final res=await db.auth.signUp(email:email.text.trim(),password:password.text,data:{'name':name.text.trim(),'role':role});
        if(mounted&&res.session==null)setState((){register=false;awaitingEmail=true;message='Check your inbox (and spam folder) for the confirmation email, then sign in.';password.clear();confirm.clear();});
      }else{await db.auth.signInWithPassword(email:email.text.trim(),password:password.text);}
    }catch(e){if(mounted)setState(()=>message=errorText(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> emailAction(bool resend)async{
    if(validEmail(email.text)!=null){setState(()=>message='Enter your email address first.');return;}
    setState((){busy=true;message=null;});
    try{
      if(resend){await db.auth.resend(type:OtpType.signup,email:email.text.trim());}
      else{await db.auth.resetPasswordForEmail(email.text.trim(),redirectTo:'io.careeros.app://login-callback/');}
      if(mounted)setState(()=>message=resend?'If confirmation is pending, check your inbox.':'If the account exists, check your email for password recovery instructions.');
    }catch(e){if(mounted)setState(()=>message=errorText(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext c){
    final colors=Theme.of(c).colorScheme;
    final formCard=ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:Card(child:Padding(padding:const EdgeInsets.all(26),child:Form(key:form,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(widget.onBack!=null)Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:busy?null:widget.onBack,icon:const Icon(Icons.arrow_back),label:const Text('Back to home'))),gap(12),
      Row(children:[const BrandMark(),const SizedBox(width:12),Text('RochPath',style:Theme.of(c).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800))]),gap(26),
      title(register?'Create your account':'Welcome back',register?(role=='candidate'?'Start your student career journey with your email and password. Complete your profile later.':'Create your employer account and submit your company for verification.'):'Sign in to your career workspace.'),
      if(message!=null)...[Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:colors.secondaryContainer,borderRadius:BorderRadius.circular(12)),child:Text(message!,style:TextStyle(color:colors.onSecondaryContainer))),gap()],
      if(register&&role=='employer')...[field(name,'Full name',required:true),const Text('Company approval is required before you can publish vacancies.'),gap()],
      TextFormField(controller:email,keyboardType:TextInputType.emailAddress,autofillHints:const [AutofillHints.email],decoration:const InputDecoration(labelText:'Email address',prefixIcon:Icon(Icons.email_outlined)),validator:validEmail),gap(),
      TextFormField(controller:password,obscureText:!visible,autofillHints:[register?AutofillHints.newPassword:AutofillHints.password],decoration:InputDecoration(labelText:'Password',prefixIcon:const Icon(Icons.lock_outline),suffixIcon:IconButton(tooltip:visible?'Hide password':'Show password',icon:Icon(visible?Icons.visibility_off_outlined:Icons.visibility_outlined),onPressed:()=>setState(()=>visible=!visible))),validator:(v)=>passwordError(v,register:register)),gap(),
      if(register&&role=='employer')...[TextFormField(controller:confirm,obscureText:!visible,decoration:const InputDecoration(labelText:'Confirm password'),validator:(v)=>v!=password.text?'Passwords do not match.':null),gap()],
      FilledButton(onPressed:busy?null:submit,child:busy?const SizedBox.square(dimension:20,child:CircularProgressIndicator(strokeWidth:2)):Text(register?'Create account':'Sign in')),
      TextButton(onPressed:busy?null:()=>setState((){register=!register;message=null;confirm.clear();}),child:Text(register?'Already have an account? Sign in':'New to RochPath? Create an account')),
      if(!register)...[TextButton(onPressed:busy?null:()=>emailAction(false),child:const Text('Forgot password?')),TextButton(onPressed:busy?null:()=>emailAction(true),child:Text(awaitingEmail?'Resend confirmation email':'Resend verification email'))],
    ])))));
    return Scaffold(body:SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:LayoutBuilder(builder:(c,box){
      if(box.maxWidth<860)return formCard;
      return ConstrainedBox(constraints:const BoxConstraints(maxWidth:1050),child:Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
        const Expanded(child:HeroPanel(heading:'A smarter path to your next opportunity.',description:'Discover relevant roles, understand your skills and manage every step of your career. One workspace for candidates and employers.')),
        const SizedBox(width:32),Expanded(child:formCard),
      ]));
    })))));
  }
}
class Shell extends StatefulWidget {
  final RowData profile;final VoidCallback reload;
  const Shell({super.key,required this.profile,required this.reload});
  @override State<Shell> createState()=>_ShellState();
}
class _ShellState extends State<Shell>{
  int tab=0;
  void go(int index)=>setState(()=>tab=index);
  @override Widget build(BuildContext c){
    final p=widget.profile,role=str(p,'role');
    late List<Widget> pages;late List<(IconData,String)> nav;
    if(role=='employer'){
      pages=[EmployerHome(profile:p),const EmployerJobs(),const NotificationsPage(),ProfilePage(profile:p,onSaved:widget.reload)];
      nav=[(Icons.dashboard_outlined,'Overview'),(Icons.work_outline,'Vacancies'),(Icons.notifications_outlined,'Updates'),(Icons.person_outline,'Profile')];
    }else if(role=='admin'){
      pages=[const AdminPage(),const AdminJobs(),const ReportsPage(),ProfilePage(profile:p,onSaved:widget.reload)];
      nav=[(Icons.verified_user_outlined,'Employers'),(Icons.work_outline,'Jobs'),(Icons.flag_outlined,'Reports'),(Icons.person_outline,'Profile')];
    }else{
      pages=[CandidateOverview(profile:p,go:go),JobsPage(profile:p),SavedPage(profile:p),const ApplicationsPage(),CareerPage(profile:p),ProfilePage(profile:p,onSaved:widget.reload)];
      nav=[(Icons.space_dashboard_outlined,'Home'),(Icons.search,'Explore'),(Icons.bookmark_outline,'Saved'),(Icons.assignment_outlined,'Applied'),(Icons.auto_awesome_outlined,'Career'),(Icons.person_outline,'Profile')];
    }
    final wide=MediaQuery.sizeOf(c).width>=850;
    final content=Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:1050),child:KeyedSubtree(key:ValueKey(tab),child:pages[tab])));
    return Scaffold(
      appBar:AppBar(title:const Row(children:[BrandMark(size:34),SizedBox(width:10),Text('RochPath',style:TextStyle(fontWeight:FontWeight.w800))]),actions:[
        if(role=='candidate')IconButton(tooltip:'Notifications',onPressed:()=>push(c,const ScaffoldPage(title:'Notifications',child:NotificationsPage())),icon:const Icon(Icons.notifications_outlined)),
        IconButton(tooltip:'Sign out',onPressed:()=>action(c,()async{await db.auth.signOut();}),icon:const Icon(Icons.logout)),
        const SizedBox(width:8),
      ]),
      body:wide?Row(children:[
        NavigationRail(extended:MediaQuery.sizeOf(c).width>=1150,selectedIndex:tab,onDestinationSelected:go,labelType:MediaQuery.sizeOf(c).width>=1150?NavigationRailLabelType.none:NavigationRailLabelType.all,groupAlignment:-.85,destinations:nav.map((n)=>NavigationRailDestination(icon:Icon(n.$1),label:Text(n.$2))).toList()),
        const VerticalDivider(width:1),Expanded(child:content),
      ]):content,
      bottomNavigationBar:wide?null:NavigationBar(labelBehavior:NavigationDestinationLabelBehavior.onlyShowSelected,selectedIndex:tab,onDestinationSelected:go,destinations:nav.map((n)=>NavigationDestination(icon:Icon(n.$1),label:n.$2)).toList()),
    );
  }
}
class CandidateOverview extends StatelessWidget{
  final RowData profile;final ValueChanged<int> go;
  const CandidateOverview({super.key,required this.profile,required this.go});
  Future<({List<RowData> jobs,List<RowData> applications,List<RowData> saved,List<RowData> resumes})> load()async{
    final data=await Future.wait([repo.jobs(),repo.applications(),repo.saved(),repo.resumes()]);
    return (jobs:data[0],applications:data[1],saved:data[2],resumes:data[3]);
  }
  @override Widget build(BuildContext c)=>AsyncPage<({List<RowData> jobs,List<RowData> applications,List<RowData> saved,List<RowData> resumes})>(load:load,builder:(c,d,refresh){
    final completed=[str(profile,'name').trim().isNotEmpty,str(profile,'headline').trim().isNotEmpty,str(profile,'education').trim().isNotEmpty,joined(profile['skills']).isNotEmpty,str(profile,'location').trim().isNotEmpty,d.resumes.isNotEmpty].where((v)=>v).length;
    final ranked=[...d.jobs]..sort((a,b)=>(matchJob(profile,b).score??-1).compareTo(matchJob(profile,a).score??-1));
    return ListView(padding:const EdgeInsets.all(20),children:[
      HeroPanel(heading:str(profile,'name').trim().isEmpty?'Welcome to RochPath.':'Welcome, '+str(profile,'name')+'.',description:'Your career, organized. Discover opportunities and take the next step with confidence.',action:FilledButton.tonalIcon(onPressed:()=>go(1),icon:const Icon(Icons.search),label:const Text('Explore opportunities'))),
      gap(18),LayoutBuilder(builder:(c,box){final w=(box.maxWidth-(box.maxWidth>680?24:8))/(box.maxWidth>680?3:2);return Wrap(spacing:box.maxWidth>680?12:8,children:[
        SizedBox(width:w,child:MetricTile(icon:Icons.work_outline,label:'Open opportunities',value:d.jobs.length>=200?'200+':d.jobs.length.toString(),onTap:()=>go(1))),
        SizedBox(width:w,child:MetricTile(icon:Icons.assignment_outlined,label:'Applications',value:d.applications.length.toString(),onTap:()=>go(3))),
        SizedBox(width:w,child:MetricTile(icon:Icons.bookmark_outline,label:'Saved jobs',value:d.saved.length.toString(),onTap:()=>go(2))),
      ]);}),
      gap(),panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Expanded(child:Text('Career profile',style:TextStyle(fontSize:20,fontWeight:FontWeight.w800))),Text((completed/6*100).round().toString()+'%')]),gap(),LinearProgressIndicator(value:completed/6,minHeight:8,borderRadius:BorderRadius.circular(8)),gap(),Text(completed==6?'Your profile checklist is complete. Keep your information up to date.':'Add your headline, education, skills, location and a PDF resume to complete your profile.'),gap(),OutlinedButton.icon(onPressed:()=>go(5),icon:const Icon(Icons.edit_outlined),label:const Text('Manage profile')),
      ])),
      gap(16),Row(children:[const Expanded(child:Text('Recommended opportunities',style:TextStyle(fontSize:21,fontWeight:FontWeight.w800))),IconButton(tooltip:'Refresh dashboard',onPressed:refresh,icon:const Icon(Icons.refresh))]),
      if(ranked.isEmpty)panel(const Column(children:[Icon(Icons.work_outline,size:40),SizedBox(height:12),Text('No open vacancies yet.',style:TextStyle(fontWeight:FontWeight.bold)),SizedBox(height:8),Text('Verified employers have not posted jobs. In the meantime, complete your profile and resume.',textAlign:TextAlign.center)])),
      ...ranked.take(5).map((j)=>JobCard(job:j,profile:profile,onTap:()async{await push(c,JobDetail(job:j,profile:profile));refresh();})),
      FilledButton.tonalIcon(onPressed:()=>go(4),icon:const Icon(Icons.auto_awesome_outlined),label:const Text('Explore AI career guidance')),
    ]);
  });
}
class ScaffoldPage extends StatelessWidget{final String title;final Widget child;const ScaffoldPage({super.key,required this.title,required this.child});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Text(title)),body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:900),child:child)));}

class JobsPage extends StatefulWidget {
  final RowData profile;
  const JobsPage({super.key,required this.profile});
  @override State<JobsPage> createState()=>_JobsPageState();
}
class _JobsPageState extends State<JobsPage>{
  final search=TextEditingController();
  String query='',mode='all',type='all',level='all';
  bool ranked=true;
  @override void dispose(){search.dispose();super.dispose();}
  void reset(){search.clear();setState((){query='';mode='all';type='all';level='all';});}
  @override Widget build(BuildContext c)=>AsyncPage<List<RowData>>(load:repo.jobs,builder:(c,jobs,refresh){
    final filtered=jobs.where((j)=>matchesJob(j,query:query,workMode:mode,jobType:type,level:level)&&isOpenJob(j)).toList();
    if(ranked)filtered.sort((a,b)=>(matchJob(widget.profile,b).score??-1).compareTo(matchJob(widget.profile,a).score??-1));
    final colors=Theme.of(c).colorScheme;
    return ListView(padding:const EdgeInsets.all(20),children:[
      const HeroPanel(heading:'Find work that fits you.',description:'Discover internships and career opportunities. Search by role, skills or city.'),
      gap(18),
      panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        TextField(controller:search,decoration:InputDecoration(prefixIcon:const Icon(Icons.search_rounded),hintText:'Search jobs, companies or skills',suffixIcon:query.isEmpty?null:IconButton(tooltip:'Clear search',onPressed:(){search.clear();setState(()=>query='');},icon:const Icon(Icons.close))),onChanged:(v)=>setState(()=>query=v)),
        gap(16),
        LayoutBuilder(builder:(c,box){
          final cols=box.maxWidth>=700?3:1;final w=(box.maxWidth-(cols-1)*12)/cols;
          return Wrap(spacing:12,children:[
            SizedBox(width:w,child:KeyedSubtree(key:ValueKey('mode-$mode'),child:selectField('Work mode',mode,['all','remote','hybrid','onsite'],(v)=>setState(()=>mode=v)))),
            SizedBox(width:w,child:KeyedSubtree(key:ValueKey('type-$type'),child:selectField('Job type',type,['all','internship','full-time','part-time','contract'],(v)=>setState(()=>type=v)))),
            SizedBox(width:w,child:KeyedSubtree(key:ValueKey('level-$level'),child:selectField('Experience',level,['all','entry','junior','mid','senior'],(v)=>setState(()=>level=v)))),
          ]);
        }),
        SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Sort by my skill match'),subtitle:const Text('Advisory fit based on your profile'),value:ranked,onChanged:(v)=>setState(()=>ranked=v)),
        Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:reset,icon:const Icon(Icons.filter_alt_off_outlined),label:const Text('Reset filters'))),
      ])),
      gap(10),Row(children:[Expanded(child:Text('${filtered.length} opportunities',style:Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800))),IconButton(tooltip:'Refresh jobs',onPressed:refresh,icon:const Icon(Icons.refresh))]),
      if(filtered.isEmpty)panel(Padding(padding:const EdgeInsets.symmetric(vertical:18),child:Column(children:[
        Icon(Icons.work_outline_rounded,size:48,color:colors.primary),gap(),Text(jobs.isEmpty?'Your next opportunity starts here':'No matching opportunities',style:Theme.of(c).textTheme.titleLarge,textAlign:TextAlign.center),gap(8),
        Text(jobs.isEmpty?'Verified employers have not published open vacancies yet. Complete your profile and return to check for new listings.':'Try different keywords or reset your filters.',textAlign:TextAlign.center),gap(16),
        FilledButton.tonalIcon(onPressed:jobs.isEmpty?refresh:reset,icon:Icon(jobs.isEmpty?Icons.refresh:Icons.filter_alt_off_outlined),label:Text(jobs.isEmpty?'Check for jobs':'Reset all filters')),
      ]))),
      ...filtered.map((j)=>JobCard(job:j,profile:widget.profile,onTap:()async{await push(c,JobDetail(job:j,profile:widget.profile));refresh();})),
    ]);
  });
}
class JobCard extends StatelessWidget{
  final RowData job,profile;final VoidCallback onTap;
  const JobCard({super.key,required this.job,required this.profile,required this.onTap});
  @override Widget build(BuildContext c){
    final m=matchJob(profile,job),company=nested(job,'companies'),colors=Theme.of(c).colorScheme;
    final skills=(job['required_skills'] as List? ?? []).take(4);
    return Card(child:InkWell(borderRadius:BorderRadius.circular(18),onTap:onTap,child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Container(width:46,height:46,decoration:BoxDecoration(color:colors.primaryContainer,borderRadius:BorderRadius.circular(13)),child:Icon(Icons.business_outlined,color:colors.onPrimaryContainer)),
        const SizedBox(width:12),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(str(job,'title'),style:Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),gap(4),
          Wrap(spacing:5,crossAxisAlignment:WrapCrossAlignment.center,children:[Text(str(company,'name','Company')),if(company['verified']==true&&!str(job,'title').startsWith('[DEMO]'))Icon(Icons.verified_outlined,color:colors.primary,size:16)]),
        ])),const Icon(Icons.chevron_right),
      ]),
      gap(10),Wrap(spacing:6,runSpacing:4,children:[Chip(label:Text(readable(str(job,'work_mode')))),Chip(label:Text(readable(str(job,'employment_type')))),Chip(label:Text(readable(str(job,'experience_level')))),if(m.score!=null)Chip(label:Text('${m.score}% profile fit'))]),
      if(str(job,'location').isNotEmpty)Text('Location: '+str(job,'location')),
      if(str(job,'salary').isNotEmpty)Text('Compensation: '+str(job,'salary')),
      if(skills.isNotEmpty)...[gap(8),Text(skills.join(' • '),style:Theme.of(c).textTheme.bodySmall)],
      gap(8),Text('Apply by '+str(job,'deadline').split('T').first,style:Theme.of(c).textTheme.bodySmall),
    ]))));
  }
}
class JobDetail extends StatefulWidget{
  final RowData job,profile;
  const JobDetail({super.key,required this.job,required this.profile});
  @override State<JobDetail> createState()=>_JobDetailState();
}
class _JobDetailState extends State<JobDetail>{
  bool busy=false;
  @override Widget build(BuildContext c){
    final j=widget.job,m=matchJob(widget.profile,j),open=isOpenJob(j),colors=Theme.of(c).colorScheme;
    return Scaffold(appBar:AppBar(title:const Text('Opportunity details')),body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:800),child:AsyncPage<({bool saved,RowData? application})>(load:()=>repo.jobState(str(j,'id')),builder:(c,state,refresh)=>ListView(padding:const EdgeInsets.all(20),children:[
      HeroPanel(heading:str(j,'title'),description:str(nested(j,'companies'),'name','Company')),
      gap(12),
      if(str(j,'title').startsWith('[DEMO]'))panel(const Text('Training vacancy only. Use synthetic resume information; this is not a real employment offer.')),
      Wrap(spacing:8,runSpacing:4,children:[Chip(label:Text(readable(str(j,'employment_type')))),Chip(label:Text(readable(str(j,'work_mode')))),Chip(label:Text(readable(str(j,'experience_level'))))]),
      if(state.application!=null)panel(Row(children:[Icon(Icons.check_circle_outline,color:colors.primary),const SizedBox(width:8),Expanded(child:Text('Application: '+readable(str(state.application!,'status'))))])),
      panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(m.score==null?'Not enough matching data':'${m.score}% profile fit',style:Theme.of(c).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800)),gap(),
        if(m.score!=null)...[LinearProgressIndicator(value:m.score!/100,minHeight:8),gap()],
        Text('Matching skills: ${m.matched.isEmpty?'None yet':m.matched.join(', ')}'),gap(6),
        Text('Skills to develop: ${m.missing.isEmpty?'None listed':m.missing.join(', ')}'),gap(),
        const Text('Advisory rule-based fit, not a hiring probability.',style:TextStyle(fontSize:12)),
      ])),
      panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('Role information',style:Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),gap(),
        Text('Location: ${str(j,'location')}\nSalary: ${str(j,'salary').isEmpty?'Not disclosed':str(j,'salary')}\nDeadline: ${str(j,'deadline').split('T').first}'),
        gap(16),Text('About the role',style:Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),gap(),SelectableText(str(j,'description')),
      ])),
      gap(12),
      FilledButton.icon(onPressed:busy||(!open&&state.application==null)?null:()async{
        if(state.application!=null){await push(c,ApplicationDetail(application:state.application!));}
        else{await push(c,ApplyPage(job:j));}refresh();
      },icon:Icon(state.application!=null?Icons.assignment_outlined:Icons.arrow_forward),label:Text(applicationLabel(alreadyApplied:state.application!=null,open:open))),
      gap(8),
      OutlinedButton.icon(onPressed:busy||(!open&&!state.saved)?null:()async{
        setState(()=>busy=true);
        await action(c,()=>state.saved?repo.unsave(str(j,'id')):repo.save(str(j,'id')),success:state.saved?'Removed from saved jobs.':'Saved to your list.');
        if(mounted){setState(()=>busy=false);refresh();}
      },icon:Icon(state.saved?Icons.bookmark:Icons.bookmark_outline),label:Text(state.saved?'Remove saved job':'Save job')),
      TextButton(onPressed:busy?null:()async{final reason=await prompt(c,'Report listing','Reason');if(reason!=null&&reason.trim().isNotEmpty&&c.mounted)await action(c,()async{await db.from('reports').insert({'job_id':j['id'],'reporter_id':uid,'reason':reason.trim()});},success:'Report submitted.');},child:const Text('Report listing')),
    ])))));
  }
}
Future<String?> prompt(BuildContext c,String heading,String label) async {final t=TextEditingController();try{return await showDialog<String>(context:c,builder:(d)=>AlertDialog(title:Text(heading),content:TextField(controller:t,decoration:InputDecoration(labelText:label),maxLines:3),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(d,t.text),child:const Text('Confirm'))]));}finally{t.dispose();}}
class SavedPage extends StatelessWidget {final RowData profile;const SavedPage({super.key,required this.profile});@override Widget build(BuildContext c)=>AsyncPage<List<RowData>>(load:repo.saved,builder:(c,data,refresh)=>ListView(padding:const EdgeInsets.all(16),children:[title('Saved jobs','Keep track of interesting opportunities.'),if(data.isEmpty)empty('No saved jobs yet.'),...data.map((s){final j=nested(s,'jobs');return Column(children:[if(j.isNotEmpty)JobCard(job:j,profile:profile,onTap:()=>push(c,JobDetail(job:j,profile:profile)))else const ListTile(title:Text('Listing no longer available')),TextButton(onPressed:()async{await action(c,()=>repo.unsave(str(s,'job_id')));refresh();},child:const Text('Remove from saved'))]);})]));}
class ApplyPage extends StatefulWidget{final RowData job;const ApplyPage({super.key,required this.job});@override State<ApplyPage> createState()=>_ApplyPageState();}
class _ApplyPageState extends State<ApplyPage>{final letter=TextEditingController();String? selected;bool busy=false;@override void dispose(){letter.dispose();super.dispose();}@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Apply')),body:AsyncPage<List<RowData>>(load:repo.resumes,builder:(c,resumes,refresh){final valid=selectedResume(resumes,selected);return ListView(padding:const EdgeInsets.all(20),children:[title(str(widget.job,'title'),'Select a resume and send your application.'),const Text('The employer will receive your selected resume and relevant career profile. Submit only if you agree.'),gap(),OutlinedButton.icon(onPressed:busy?null:()async{setState(()=>busy=true);await action(c,repo.uploadResume);if(mounted)setState(()=>busy=false);refresh();},icon:const Icon(Icons.upload_file),label:const Text('Upload PDF resume (max 5 MB)')),gap(),DropdownButtonFormField<String>(key:ValueKey(valid),value:valid,isExpanded:true,decoration:const InputDecoration(labelText:'Resume'),items:resumes.map((r)=>DropdownMenuItem(value:str(r,'id'),child:Text(str(r,'filename'),overflow:TextOverflow.ellipsis))).toList(),onChanged:busy?null:(v)=>setState(()=>selected=v)),gap(),TextField(controller:letter,maxLines:5,maxLength:6000,decoration:const InputDecoration(labelText:'Cover letter (optional)')),FilledButton(onPressed:busy||valid==null?null:()async{setState(()=>busy=true);try{await repo.apply(str(widget.job,'id'),valid,letter.text.trim());if(c.mounted){toast(c,'Application submitted.');Navigator.pop(c);}}catch(e){toast(c,errorText(e));}finally{if(mounted)setState(()=>busy=false);}},child:const Text('Submit application'))]);}));}
class ApplicationsPage extends StatelessWidget{const ApplicationsPage({super.key});@override Widget build(BuildContext c)=>AsyncPage<List<RowData>>(load:repo.applications,builder:(c,data,refresh)=>ListView(padding:const EdgeInsets.all(16),children:[title('My applications','Track every step of your applications.'),if(data.isEmpty)empty('No applications yet.'),...data.map((a)=>Card(child:ListTile(title:Text(str(nested(a,'jobs'),'title','Previous opportunity')),subtitle:Text(readable(str(a,'status'))),trailing:const Icon(Icons.chevron_right),onTap:()async{await push(c,ApplicationDetail(application:a));refresh();})))]));}
class ApplicationDetail extends StatelessWidget{final RowData application;const ApplicationDetail({super.key,required this.application});@override Widget build(BuildContext c)=>ScaffoldPage(title:'Application history',child:AsyncPage<List<RowData>>(load:()=>repo.history(str(application,'id')),builder:(c,history,refresh)=>ListView(padding:const EdgeInsets.all(20),children:[title(str(nested(application,'jobs'),'title','Application'),'Recruitment activity'),...history.map((h)=>ListTile(leading:const Icon(Icons.check_circle_outline),title:Text(readable(str(h,'status'))),subtitle:Text(str(h,'created_at').replaceFirst('T',' ').split('.').first))),if(!['hired','rejected','withdrawn'].contains(history.isEmpty?str(application,'status'):str(history.last,'status')))OutlinedButton(onPressed:()async{final confirm=await showDialog<bool>(context:c,builder:(d)=>AlertDialog(title:const Text('Withdraw application?'),content:const Text('This is final. You cannot apply again to the same listing.'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Withdraw'))]));if(confirm==true&&c.mounted){await action(c,()=>repo.status(str(application,'id'),'withdrawn'),success:'Application withdrawn.');refresh();}},child:const Text('Withdraw application'))])));}
class CareerPage extends StatelessWidget{final RowData profile;const CareerPage({super.key,required this.profile});@override Widget build(BuildContext c)=>AsyncPage<List<RowData>>(load:repo.jobs,builder:(c,data,refresh){final ranked=[...data]..sort((a,b)=>(matchJob(profile,b).score??-1).compareTo(matchJob(profile,a).score??-1));return ListView(padding:const EdgeInsets.all(16),children:[title('Career intelligence','Your next step, made clearer.'),panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Icon(Icons.auto_awesome,color:Color(0xff12665b),size:30),gap(),const Text('Your skill profile',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),gap(),Text(joined(profile['skills']).isEmpty?'Add your skills in Profile.':joined(profile['skills'])),gap(),const Text('Explore real AI-powered career pathways or use the existing explainable job matching.'),gap(),FilledButton.icon(onPressed:()=>push(c,CareerAiPage(profile:profile)),icon:const Icon(Icons.auto_awesome),label:const Text('Open AI career studio'))])),gap(),const Text('Best matching opportunities',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold)),if(ranked.isEmpty)empty('No opportunities yet.'),...ranked.take(10).map((j)=>JobCard(job:j,profile:profile,onTap:()=>push(c,JobDetail(job:j,profile:profile))))]);});}
class ProfilePage extends StatefulWidget{final RowData profile;final VoidCallback onSaved;const ProfilePage({super.key,required this.profile,required this.onSaved});@override State<ProfilePage> createState()=>_ProfilePageState();}
class _ProfilePageState extends State<ProfilePage>{late final Map<String,TextEditingController> fields;late String level,pref;bool busy=false;@override void initState(){super.initState();fields={for(final k in ['name','headline','education','experience','skills','location','portfolio']) k:TextEditingController(text:k=='skills'?joined(widget.profile[k]):str(widget.profile,k))};level=str(widget.profile,'experience_level','entry');pref=str(widget.profile,'work_preference','any');}@override void dispose(){for(final x in fields.values){x.dispose();}super.dispose();}
@override Widget build(BuildContext c)=>ListView(padding:const EdgeInsets.all(16),children:[title('Your profile','Manage your personal and professional information.'),panel(Column(children:[field(fields['name']!,'Full name'),field(fields['headline']!,'Professional headline'),field(fields['location']!,'City / region'),if(widget.profile['role']=='candidate')...[field(fields['education']!,'Education',lines:2),field(fields['experience']!,'Experience',lines:3),field(fields['skills']!,'Skills (comma-separated)',lines:2),selectField('Experience level',level,['entry','junior','mid','senior'],(v)=>setState(()=>level=v)),selectField('Work preference',pref,['any','remote','hybrid','onsite'],(v)=>setState(()=>pref=v)),field(fields['portfolio']!,'Portfolio link')],FilledButton(onPressed:busy?null:()async{if(fields['name']!.text.trim().isEmpty){toast(c,'Enter your name.');return;}setState(()=>busy=true);try{await repo.updateProfile({for(final e in fields.entries)e.key:e.key=='skills'?splitSkills(e.value.text):e.value.text.trim(),'experience_level':level,'work_preference':pref});if(c.mounted){toast(c,'Profile saved.');widget.onSaved();}}catch(e){toast(c,errorText(e));}finally{if(mounted)setState(()=>busy=false);}},child:const Text('Save profile'))])),if(widget.profile['role']=='candidate')OutlinedButton.icon(onPressed:()=>push(c,const ScaffoldPage(title:'My resumes',child:ResumePage())),icon:const Icon(Icons.description_outlined),label:const Text('Manage resumes'))]);}
class ResumePage extends StatelessWidget{const ResumePage({super.key});@override Widget build(BuildContext c)=>AsyncPage<List<RowData>>(load:repo.resumes,builder:(c,data,refresh)=>ListView(padding:const EdgeInsets.all(16),children:[title('Resume library','PDF files are private until shared in an application.'),FilledButton.icon(onPressed:()async{await action(c,repo.uploadResume);refresh();},icon:const Icon(Icons.upload_file),label:const Text('Upload PDF')),if(data.isEmpty)empty('No resumes yet.'),...data.map((r)=>Card(child:ListTile(leading:const Icon(Icons.picture_as_pdf),title:Text(str(r,'filename')),trailing:const Icon(Icons.open_in_new),onTap:()=>action(c,()=>repo.openResume(str(r,'path'))))))]));}
class NotificationsPage extends StatelessWidget{const NotificationsPage({super.key});@override Widget build(BuildContext c)=>AsyncPage<List<RowData>>(load:repo.notifications,builder:(c,data,refresh)=>ListView(padding:const EdgeInsets.all(16),children:[Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Expanded(child:title('Updates','Application and recruitment activity.')),IconButton(onPressed:refresh,icon:const Icon(Icons.refresh))]),if(data.isEmpty)empty('No notifications yet.'),...data.map((n)=>Card(child:ListTile(leading:Icon(n['is_read']==true?Icons.mark_email_read_outlined:Icons.notifications_active_outlined),title:Text(str(n,'message')),subtitle:Text(str(n,'created_at').split('T').first),onTap:()async{await action(c,()=>repo.markRead(str(n,'id')));refresh();})))]));}

class EmployerHome extends StatelessWidget{final RowData profile;const EmployerHome({super.key,required this.profile});@override Widget build(BuildContext c)=>AsyncPage<RowData?>(load:repo.company,builder:(c,company,refresh)=>ListView(padding:const EdgeInsets.all(16),children:[title('Employer workspace','Welcome, ${str(profile,'name')}.'),if(company==null)panel(const Text('Create your company profile to begin recruiting.'))else panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(str(company,'name'),style:const TextStyle(fontSize:23,fontWeight:FontWeight.bold)),gap(),Chip(label:Text(company['verified']==true?'Verified employer':'Pending verification')),Text(str(company,'description')),gap(),Text(company['verified']==true?'You can publish vacancies.':'An administrator must approve your company before you publish jobs.')])),FilledButton(onPressed:()async{await push(c,CompanyEditor(company:company));refresh();},child:Text(company==null?'Create company':'Edit company')),if(company!=null)OutlinedButton(onPressed:()=>push(c,const ScaffoldPage(title:'My jobs',child:EmployerJobs())),child:const Text('Manage jobs'))]));}
class CompanyEditor extends StatefulWidget{final RowData? company;const CompanyEditor({super.key,this.company});@override State<CompanyEditor> createState()=>_CompanyEditorState();}
class _CompanyEditorState extends State<CompanyEditor>{late final Map<String,TextEditingController> fields;final form=GlobalKey<FormState>();bool busy=false;@override void initState(){super.initState();fields={for(final k in ['name','description','location','website'])k:TextEditingController(text:str(widget.company??{},k))};}@override void dispose(){for(final x in fields.values){x.dispose();}super.dispose();}@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Company profile')),body:Form(key:form,child:ListView(padding:const EdgeInsets.all(20),children:[field(fields['name']!,'Company name',required:true),field(fields['description']!,'About the company',lines:5),field(fields['location']!,'Location'),field(fields['website']!,'Website'),FilledButton(onPressed:busy?null:()async{if(!form.currentState!.validate())return;setState(()=>busy=true);try{final data={for(final e in fields.entries)e.key:e.value.text.trim()};if(widget.company==null){await db.from('companies').insert({...data,'owner_id':uid});}else{await db.from('companies').update(data).eq('id',widget.company!['id']).select('id').single();}if(c.mounted)Navigator.pop(c);}catch(e){toast(c,errorText(e));}finally{if(mounted)setState(()=>busy=false);}},child:const Text('Save company'))])));}
class EmployerJobs extends StatefulWidget{
  const EmployerJobs({super.key});
  @override State<EmployerJobs> createState()=>_EmployerJobsState();
}
class _EmployerJobsState extends State<EmployerJobs>{
  bool busy=false;
  Future<({RowData? company,List<RowData> jobs})> load()async{
    final company=await repo.company();
    return (company:company,jobs:company==null?<RowData>[]:await repo.myJobs(str(company,'id')));
  }
  Future<void> publish(BuildContext c,VoidCallback refresh)async{
    if(busy)return;
    setState(()=>busy=true);
    try{
      final confirmed=await showDialog<bool>(context:c,builder:(d)=>AlertDialog(title:const Text('Publish training vacancies?'),content:const Text('Adds up to six clearly labeled simulated opportunities. They will be visible to signed-in candidates. They are not real job offers. Use only synthetic resumes.'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Publish demo jobs'))]));
      if(confirmed!=true||!mounted)return;
      final count=await repo.publishDemoJobs();
      if(mounted){toast(c,count==0?'All six training templates already exist.':'Published '+count.toString()+' training vacancies.');refresh();}
    }catch(e){if(mounted)toast(c,e is StateError?e.message.toString():errorText(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext c)=>AsyncPage<({RowData? company,List<RowData> jobs})>(load:load,builder:(c,data,refresh){
    final company=data.company;
    return ListView(padding:const EdgeInsets.all(16),children:[
      title('Manage vacancies','Draft, publish and close your job listings.'),
      if(company==null)panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Create your employer company profile before adding vacancies.'),gap(),
        FilledButton.icon(onPressed:()async{await push(c,const CompanyEditor());refresh();},icon:const Icon(Icons.business_outlined),label:const Text('Create company')),
      ]))else ...[
        panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(str(company,'name'),style:Theme.of(c).textTheme.titleLarge),
          Chip(label:Text(company['verified']==true?'Approved':'Awaiting administrator approval')),
          Text(company['verified']==true?'You can publish vacancies with a future deadline.':'You may prepare drafts, but publishing requires administrator approval.'),
          gap(),FilledButton.icon(onPressed:busy?null:()async{await push(c,JobEditor(company:company));refresh();},icon:const Icon(Icons.add),label:const Text('Create job')),
        ])),
        if(company['name']==demoCompanyName)panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('University demonstration',style:TextStyle(fontWeight:FontWeight.w800,fontSize:18)),gap(6),
          Text(company['verified']==true?'Publish missing training templates without running SQL. Existing listings will not be overwritten or reopened.':'Ask your administrator to approve this simulation company first.'),gap(),
          FilledButton.tonalIcon(onPressed:busy||!canPublishDemoJobs(company,uid)?null:()=>publish(c,refresh),icon:busy?const SizedBox.square(dimension:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.playlist_add),label:const Text('Publish demo jobs')),
        ])),
        if(data.jobs.isEmpty)empty('No vacancies yet.'),
        ...data.jobs.map((j)=>panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(str(j,'title'),style:const TextStyle(fontSize:19,fontWeight:FontWeight.bold)),
          Chip(label:Text(readable(str(j,'status')))),Text(readable(str(j,'employment_type'))),gap(),
          Wrap(spacing:8,runSpacing:8,children:[
            OutlinedButton(onPressed:busy?null:()async{await push(c,JobEditor(company:company,job:j));refresh();},child:const Text('Edit')),
            FilledButton.tonal(onPressed:busy?null:()=>push(c,ScaffoldPage(title:str(j,'title'),child:ApplicantsPage(job:j))),child:const Text('Applicants')),
          ]),
        ]))),
      ],
    ]);
  });
}
class JobEditor extends StatefulWidget{final RowData company;final RowData? job;const JobEditor({super.key,required this.company,this.job});@override State<JobEditor> createState()=>_JobEditorState();}
class _JobEditorState extends State<JobEditor>{late final Map<String,TextEditingController> fields;late String mode,type,level,status;late DateTime deadline;final form=GlobalKey<FormState>();bool busy=false;@override void initState(){super.initState();final j=widget.job??{};fields={for(final k in ['title','description','location','category','salary','required_skills'])k:TextEditingController(text:k=='required_skills'?joined(j[k]):str(j,k))};mode=str(j,'work_mode','remote');type=str(j,'employment_type','internship');level=str(j,'experience_level','entry');status=str(j,'status','draft');deadline=(DateTime.tryParse(str(j,'deadline'))?.toLocal()??DateTime.now().add(const Duration(days:30)));}@override void dispose(){for(final x in fields.values){x.dispose();}super.dispose();}@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Text(widget.job==null?'Create vacancy':'Edit vacancy')),body:Form(key:form,child:ListView(padding:const EdgeInsets.all(20),children:[field(fields['title']!,'Job title',required:true),field(fields['description']!,'Job description',lines:6,required:true),field(fields['location']!,'Location'),field(fields['category']!,'Category'),field(fields['salary']!,'Salary / stipend (optional)'),field(fields['required_skills']!,'Required skills (comma-separated)',lines:2),selectField('Work mode',mode,['remote','hybrid','onsite'],(v)=>setState(()=>mode=v)),selectField('Employment type',type,['internship','full-time','part-time','contract'],(v)=>setState(()=>type=v)),selectField('Experience level',level,['entry','junior','mid','senior'],(v)=>setState(()=>level=v)),selectField('Status',status,['draft','published','closed'],(v)=>setState(()=>status=v)),OutlinedButton.icon(onPressed:()async{final now=DateTime.now();final min=DateTime(now.year,now.month,now.day);final value=await showDatePicker(context:c,initialDate:deadline.isBefore(min)?min:deadline,firstDate:min,lastDate:now.add(const Duration(days:3650)));if(value!=null&&mounted)setState(()=>deadline=DateTime(value.year,value.month,value.day,23,59,59));},icon:const Icon(Icons.calendar_month),label:Text('Deadline: ${deadline.toIso8601String().split('T').first}')),gap(),FilledButton(onPressed:busy?null:()async{if(!form.currentState!.validate())return;if(status=='published'&&(widget.company['verified']!=true||deadline.isBefore(DateTime.now()))){toast(c,'Publishing requires verification and a future deadline.');return;}setState(()=>busy=true);try{final data={for(final e in fields.entries)e.key:e.key=='required_skills'?splitSkills(e.value.text):e.value.text.trim(),'work_mode':mode,'employment_type':type,'experience_level':level,'status':status,'deadline':deadline.toUtc().toIso8601String()};if(widget.job==null){await db.from('jobs').insert({...data,'company_id':widget.company['id']});}else{await db.from('jobs').update(data).eq('id',widget.job!['id']).select('id').single();}if(c.mounted)Navigator.pop(c);}catch(e){toast(c,errorText(e));}finally{if(mounted)setState(()=>busy=false);}},child:const Text('Save vacancy'))])));}
class ApplicantsPage extends StatelessWidget{final RowData job;const ApplicantsPage({super.key,required this.job});@override Widget build(BuildContext c)=>AsyncPage<List<RowData>>(load:()=>repo.applicants(str(job,'id')),builder:(c,data,refresh)=>ListView(padding:const EdgeInsets.all(16),children:[title('Applicants','Review applications and update their status.'),if(data.isEmpty)empty('No applications yet.'),...data.map((a){final p=nested(a,'profiles'),r=nested(a,'resumes');final status=str(a,'status');const next={'submitted':'review','review':'shortlisted','shortlisted':'interview','interview':'offered','offered':'hired'};return panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(str(p,'name','Candidate'),style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),Text(str(p,'headline')),Chip(label:Text(readable(status))),Text('Skills: ${joined(p['skills'])}\nEducation: ${str(p,'education')}\nExperience: ${str(p,'experience')}'),if(str(a,'cover_letter').isNotEmpty)...[gap(),Text(str(a,'cover_letter'))],gap(),if(r.isNotEmpty)OutlinedButton.icon(onPressed:()=>action(c,()=>repo.openResume(str(r,'path'))),icon:const Icon(Icons.picture_as_pdf),label:const Text('View submitted resume')),if(next.containsKey(status))Wrap(spacing:8,children:[FilledButton(onPressed:()async{await action(c,()=>repo.status(str(a,'id'),next[status]!),success:'Status updated.');refresh();},child:Text('Move to ${next[status]}')),TextButton(onPressed:()async{final confirm=await showDialog<bool>(context:c,builder:(d)=>AlertDialog(title:const Text('Reject application?'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Reject'))]));if(confirm==true&&c.mounted){await action(c,()=>repo.status(str(a,'id'),'rejected'),success:'Status updated.');refresh();}},child:const Text('Reject'))]) ]));})]));}
class AdminPage extends StatelessWidget{const AdminPage({super.key});Future<List<RowData>> load()async=>rows(await db.from('companies').select().order('created_at',ascending:false));@override Widget build(BuildContext c)=>AsyncPage<List<RowData>>(load:load,builder:(c,data,refresh)=>ListView(padding:const EdgeInsets.all(16),children:[title('Employer verification','Review company identity before approving publication.'),if(data.isEmpty)empty('No companies yet.'),...data.map((r)=>panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(str(r,'name'),style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),Text(str(r,'description')),Text('${str(r,'location')} • ${str(r,'website')}'),gap(),Chip(label:Text(r['verified']==true?'Verified':'Pending')),OutlinedButton(onPressed:()async{await action(c,()async{await db.from('companies').update({'verified':r['verified']!=true}).eq('id',r['id']).select('id').single();},success:'Verification updated.');refresh();},child:Text(r['verified']==true?'Revoke verification':'Approve employer'))])))]));}
class AdminJobs extends StatelessWidget{const AdminJobs({super.key});Future<List<RowData>> load()async=>rows(await db.from('jobs').select('*,companies(name)').order('created_at',ascending:false));@override Widget build(BuildContext c)=>AsyncPage<List<RowData>>(load:load,builder:(c,data,refresh)=>ListView(padding:const EdgeInsets.all(16),children:[title('Moderate jobs','Review listings and close inappropriate vacancies.'),if(data.isEmpty)empty('No jobs yet.'),...data.map((j)=>panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(str(j,'title'),style:const TextStyle(fontSize:19,fontWeight:FontWeight.bold)),Text('${str(nested(j,'companies'),'name')} · ${str(j,'status')}'),gap(),Text(str(j,'description')),if(j['moderated']!=true)OutlinedButton(onPressed:()async{await action(c,()async{await db.from('jobs').update({'status':'closed','moderated':true}).eq('id',j['id']).select('id').single();},success:'Listing closed.');refresh();},child:const Text('Close listing'))])))]));}
class ReportsPage extends StatelessWidget{const ReportsPage({super.key});Future<List<RowData>> load()async=>rows(await db.from('reports').select('*,jobs(title)').order('created_at',ascending:false));@override Widget build(BuildContext c)=>AsyncPage<List<RowData>>(load:load,builder:(c,data,refresh)=>ListView(padding:const EdgeInsets.all(16),children:[title('Reported jobs','Investigate reports and mark resolved.'),if(data.isEmpty)empty('No reports.'),...data.map((r)=>panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(str(nested(r,'jobs'),'title','Listing'),style:const TextStyle(fontWeight:FontWeight.bold)),Text(str(r,'reason')),gap(),if(r['resolved']==true)const Chip(label:Text('Resolved'))else OutlinedButton(onPressed:()async{await action(c,()async{await db.from('reports').update({'resolved':true}).eq('id',r['id']).select('id').single();},success:'Report resolved.');refresh();},child:const Text('Mark resolved'))])))]));}
