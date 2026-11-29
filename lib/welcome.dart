import 'package:flutter/material.dart';
import 'design.dart';

/// Public product introduction. No account or network request is needed.
class WelcomePage extends StatelessWidget {
  final VoidCallback onSignIn,onCandidate,onEmployer;
  const WelcomePage({super.key,required this.onSignIn,required this.onCandidate,required this.onEmployer});

  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    final colors=theme.colorScheme;
    final dark=theme.brightness==Brightness.dark;
    return Scaffold(
      backgroundColor:dark?const Color(0xff111827):const Color(0xfffafbff),
      body:SafeArea(child:LayoutBuilder(builder:(context,viewport){
        final wide=viewport.maxWidth>=900;
        final compact=viewport.maxWidth<480;
        return SingleChildScrollView(child:Center(child:ConstrainedBox(
          constraints:const BoxConstraints(maxWidth:1240),
          child:Padding(padding:EdgeInsets.symmetric(horizontal:wide?48:20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Padding(padding:const EdgeInsets.symmetric(vertical:18),child:Row(children:[
              const BrandMark(size:38),const SizedBox(width:10),
              Expanded(child:Text('CareerOS AI',style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w900,letterSpacing:-.6))),
              TextButton(onPressed:onSignIn,child:const Text('Sign in')),
              if(!compact)...[const SizedBox(width:8),FilledButton(onPressed:onCandidate,child:const Text('Get started'))],
            ])),
            const Divider(height:1),
            const SizedBox(height:40),
            if(wide)Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
              Expanded(flex:11,child:_HeroCopy(onCandidate:onCandidate,onEmployer:onEmployer,wide:true)),
              const SizedBox(width:44),
              const Expanded(flex:9,child:_WorkspacePreview()),
            ])else Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              _HeroCopy(onCandidate:onCandidate,onEmployer:onEmployer,wide:false),
              const SizedBox(height:30),const _WorkspacePreview(),
            ]),
            const SizedBox(height:54),
            Text('Built around your career',style:theme.textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800,letterSpacing:-.6)),
            const SizedBox(height:8),
            Text('Find the right opportunities, prepare your profile and manage your next move.',style:theme.textTheme.bodyLarge?.copyWith(color:colors.onSurfaceVariant)),
            const SizedBox(height:18),
            LayoutBuilder(builder:(context,box){
              final columns=box.maxWidth>=880?3:box.maxWidth>=540?2:1;
              final width=(box.maxWidth-(columns-1)*14)/columns;
              return Wrap(spacing:14,runSpacing:14,children:[
                SizedBox(width:width,child:const _Feature(icon:Icons.search_rounded,title:'Discover opportunities',description:'Explore jobs and internships from verified employers. Filter by location, work mode and skills.')),
                SizedBox(width:width,child:const _Feature(icon:Icons.auto_awesome_outlined,title:'Understand your skills',description:'See explainable skill matches and identify areas to develop before applying.')),
                SizedBox(width:width,child:const _Feature(icon:Icons.assignment_turned_in_outlined,title:'Track every application',description:'Manage your resume, save jobs and follow recruitment updates in one place.')),
              ]);
            }),
            const SizedBox(height:42),
            Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:colors.primaryContainer,borderRadius:BorderRadius.circular(24)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('Hiring talent?',style:theme.textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800,color:colors.onPrimaryContainer)),
              const SizedBox(height:8),
              Text('Create a company profile, submit it for verification, publish vacancies and manage applicants.',style:TextStyle(color:colors.onPrimaryContainer,height:1.5)),
              const SizedBox(height:18),FilledButton.icon(onPressed:onEmployer,icon:const Icon(Icons.business_outlined),label:const Text('Join as an employer')),
            ])),
            const SizedBox(height:34),
            Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,spacing:12,runSpacing:10,children:[
              Row(mainAxisSize:MainAxisSize.min,children:[const BrandMark(size:28),const SizedBox(width:8),Text('CareerOS AI',style:theme.textTheme.titleSmall?.copyWith(fontWeight:FontWeight.w800))]),
              Text('Discover. Develop. Connect. Succeed.',style:theme.textTheme.bodySmall),
              TextButton(onPressed:onSignIn,child:const Text('Already have an account? Sign in')),
            ]),
            const SizedBox(height:18),
          ])),
        )));
      })),
    );
  }
}

class _HeroCopy extends StatelessWidget{
  final VoidCallback onCandidate,onEmployer;
  final bool wide;
  const _HeroCopy({required this.onCandidate,required this.onEmployer,required this.wide});
  @override Widget build(BuildContext context){
    final theme=Theme.of(context),colors=theme.colorScheme;
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),decoration:BoxDecoration(color:colors.primaryContainer,borderRadius:BorderRadius.circular(32)),child:Row(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.auto_awesome_outlined,size:17,color:colors.onPrimaryContainer),const SizedBox(width:7),Flexible(child:Text('YOUR INTELLIGENT CAREER WORKSPACE',style:TextStyle(fontSize:10.5,fontWeight:FontWeight.w800,letterSpacing:.8,color:colors.onPrimaryContainer)))])),
      const SizedBox(height:22),
      Text.rich(TextSpan(children:[const TextSpan(text:'Your future.\nYour next move.\n'),TextSpan(text:'Your CareerOS.',style:TextStyle(color:colors.primary))]),style:TextStyle(fontSize:wide?52:38,height:1.08,letterSpacing:-1.6,fontWeight:FontWeight.w900,color:colors.onSurface)),
      const SizedBox(height:20),
      Text('A smarter way to discover jobs, build your skills and connect with employers. Designed for students, graduates and ambitious professionals.',style:theme.textTheme.bodyLarge?.copyWith(fontSize:17,height:1.6,color:colors.onSurfaceVariant)),
      const SizedBox(height:26),
      Wrap(spacing:12,runSpacing:12,children:[
        FilledButton.icon(key:const Key('welcome-candidate'),onPressed:onCandidate,icon:const Icon(Icons.arrow_forward_rounded),label:const Text('Create an account')),
        OutlinedButton.icon(onPressed:onEmployer,icon:const Icon(Icons.business_center_outlined),label:const Text('For employers')),
      ]),
      const SizedBox(height:18),
      Wrap(spacing:18,runSpacing:8,children:const [
        _TrustLabel(icon:Icons.verified_user_outlined,text:'Verified employers'),
        _TrustLabel(icon:Icons.lock_outline,text:'Private resumes'),
      ]),
    ]);
  }
}
class _TrustLabel extends StatelessWidget{
  final IconData icon;final String text;
  const _TrustLabel({required this.icon,required this.text});
  @override Widget build(BuildContext context)=>Row(mainAxisSize:MainAxisSize.min,children:[Icon(icon,size:17,color:Theme.of(context).colorScheme.primary),const SizedBox(width:6),Text(text,style:Theme.of(context).textTheme.bodySmall)]);
}

class _WorkspacePreview extends StatelessWidget{
  const _WorkspacePreview();
  @override Widget build(BuildContext context){
    return Container(
      padding:const EdgeInsets.all(22),
      decoration:BoxDecoration(borderRadius:BorderRadius.circular(28),gradient:const LinearGradient(colors:[Color(0xff202b54),Color(0xff5054c7)],begin:Alignment.topLeft,end:Alignment.bottomRight)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[const Icon(Icons.dashboard_customize_outlined,color:Colors.white,size:21),const SizedBox(width:8),const Expanded(child:Text('Your career workspace',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:17))),Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:6),decoration:BoxDecoration(color:Colors.white.withValues(alpha:.15),borderRadius:BorderRadius.circular(20)),child:const Text('PREVIEW',style:TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.w700))) ]),
        const SizedBox(height:20),
        const _PreviewTile(icon:Icons.person_outline,title:'Build your profile',subtitle:'Skills, experience and resume',tag:'01'),
        const SizedBox(height:10),
        const _PreviewTile(icon:Icons.work_outline,title:'Find your next role',subtitle:'Explore relevant opportunities',tag:'02'),
        const SizedBox(height:10),
        const _PreviewTile(icon:Icons.insights_outlined,title:'Follow your progress',subtitle:'Application updates in one place',tag:'03'),
        const SizedBox(height:18),
        const Text('Illustrative product preview',textAlign:TextAlign.center,style:TextStyle(fontSize:12,color:Color(0xffe0e4ff))),
      ]),
    );
  }
}
class _PreviewTile extends StatelessWidget{
  final IconData icon;final String title,subtitle,tag;
  const _PreviewTile({required this.icon,required this.title,required this.subtitle,required this.tag});
  @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xfff7f8ff),borderRadius:BorderRadius.circular(16)),child:Row(children:[
    Container(width:42,height:42,decoration:BoxDecoration(color:const Color(0xffe5e7ff),borderRadius:BorderRadius.circular(12)),child:Icon(icon,color:const Color(0xff5054c7))),
    const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:Color(0xff17243b),fontWeight:FontWeight.w800)),const SizedBox(height:4),Text(subtitle,style:const TextStyle(color:Color(0xff4b5872),fontSize:12))])),
    const SizedBox(width:8),Text(tag,style:const TextStyle(color:Color(0xff5054c7),fontWeight:FontWeight.bold)),
  ]));
}

class _Feature extends StatelessWidget{
  final IconData icon;final String title,description;
  const _Feature({required this.icon,required this.title,required this.description});
  @override Widget build(BuildContext context){
    final theme=Theme.of(context),colors=theme.colorScheme;
    return Card(margin:EdgeInsets.zero,child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Container(width:46,height:46,decoration:BoxDecoration(color:colors.primaryContainer,borderRadius:BorderRadius.circular(13)),child:Icon(icon,color:colors.onPrimaryContainer)),
      const SizedBox(height:16),Text(title,style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),
      const SizedBox(height:8),Text(description,style:theme.textTheme.bodyMedium?.copyWith(height:1.5,color:colors.onSurfaceVariant)),
    ])));
  }
}
