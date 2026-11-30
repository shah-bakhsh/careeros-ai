import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data.dart';
import 'design.dart';

class CareerAiPage extends StatefulWidget {
  final RowData profile;
  const CareerAiPage({super.key,required this.profile});
  @override State<CareerAiPage> createState()=>_CareerAiPageState();
}

class _CareerAiPageState extends State<CareerAiPage>{
  final goal=TextEditingController();
  late final TextEditingController skills;
  bool busy=false,coach=false,consent=false;
  String? error;
  Map<String,dynamic>? result;
  @override void initState(){super.initState();skills=TextEditingController(text:joined(widget.profile['skills']));}
  @override void dispose(){goal.dispose();skills.dispose();super.dispose();}
  Future<void> run()async{
    if(busy)return;
    if(goal.text.trim().length<5){setState(()=>error='Describe your career goal first.');return;}
    if(coach&&!consent){setState(()=>error='Please confirm that you want to use the external AI provider.');return;}
    setState((){busy=true;error=null;result=null;});
    try{
      final response=await db.functions.invoke('career-ai',body:{'goal':goal.text.trim(),'skills':skills.text.trim(),'mode':coach?'coach':'semantic','consent':coach&&consent}).timeout(const Duration(seconds:60));
      final data=response.data;
      if(data is! Map)throw Exception('Unexpected response');
      if(mounted)setState(()=>result=Map<String,dynamic>.from(data));
    }on FunctionException catch(e){
      final details=e.details;
      if(mounted)setState(()=>error=details is Map&&details['error'] is String?details['error'] as String:'AI unavailable. Please check your connection or sign in again.');
    }catch(_){
      if(mounted)setState(()=>error='AI request failed or timed out. Try again in a moment.');
    }finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return Scaffold(appBar:AppBar(title:const Text('AI career studio')),body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:760),child:ListView(padding:const EdgeInsets.all(20),children:[
      const HeroPanel(heading:'Find your next direction.',description:'Real semantic AI compares the meaning of your career goals and skills with career pathways. Get a practical starting point, even before jobs are published.'),
      const SizedBox(height:20),
      Card(child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text('Your career goals',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold)),
        const SizedBox(height:12),
        TextField(controller:goal,maxLength:600,minLines:2,maxLines:4,enabled:!busy,decoration:const InputDecoration(labelText:'What do you want to achieve?',hintText:'I want to build mobile apps and work with cloud AI.')),
        const SizedBox(height:8),
        TextField(controller:skills,maxLength:600,minLines:1,maxLines:3,enabled:!busy,decoration:const InputDecoration(labelText:'Relevant skills',hintText:'Dart, Flutter, SQL')),
        Text('Enter only relevant professional skills. Do not include personal identifiers, passwords or private resume details.',style:Theme.of(context).textTheme.bodySmall),
        const SizedBox(height:14),
        SegmentedButton<bool>(segments:const [ButtonSegment(value:false,label:Text('AI matching'),icon:Icon(Icons.auto_awesome)),ButtonSegment(value:true,label:Text('AI coach'),icon:Icon(Icons.chat_outlined))],selected:{coach},onSelectionChanged:busy?null:(v)=>setState((){coach=v.first;consent=false;result=null;error=null;})),
        const SizedBox(height:12),
        if(coach)CheckboxListTile(contentPadding:EdgeInsets.zero,value:consent,onChanged:busy?null:(v)=>setState(()=>consent=v??false),title:const Text('Allow my goal and skills to be sent to the configured external AI provider.'),subtitle:const Text('Requires a server-side Gemini API key.'))else const Text('Semantic matching uses Supabase’s built-in gte-small model. No external AI provider key is needed.'),
        const SizedBox(height:16),
        FilledButton.icon(onPressed:busy?null:run,icon:busy?const SizedBox.square(dimension:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.auto_awesome),label:Text(busy?'Analyzing…':coach?'Generate career plan':'Find matching career paths')),
        const SizedBox(height:8),const Text('Up to 10 AI requests per UTC day.',textAlign:TextAlign.center),
      ]))),
      if(error!=null)Card(child:Padding(padding:const EdgeInsets.all(16),child:Text(error!,style:TextStyle(color:colors.error)))),
      if(result!=null)...[
        const SizedBox(height:20),
        Text(result!['mode']=='semantic'?'Your recommended pathways':'Your AI career plan',style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.bold)),
        const SizedBox(height:6),
        Text('Model: '+(result!['model']??'').toString()),
        if(result!['mode']=='semantic')...[
          for(final item in (result!['matches'] as List? ?? [])) if(item is Map)
            Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(item['title'].toString(),style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold)),
              const SizedBox(height:10),const Text('Core skills',style:TextStyle(fontWeight:FontWeight.w700)),const SizedBox(height:6),
              Wrap(spacing:6,runSpacing:4,children:[for(final skill in (item['skills'] as List? ?? []))Chip(label:Text(skill.toString()))]),
              const SizedBox(height:12),const Text('Suggested next steps',style:TextStyle(fontWeight:FontWeight.w700)),
              for(final step in (item['steps'] as List? ?? []))Padding(padding:const EdgeInsets.only(top:8),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[const Icon(Icons.check_circle_outline,size:18),const SizedBox(width:8),Expanded(child:Text(step.toString()))])),
            ]))),
          Text((result!['disclaimer']??'').toString(),style:Theme.of(context).textTheme.bodySmall),
        ]else Card(child:Padding(padding:const EdgeInsets.all(20),child:SelectableText((result!['answer']??'').toString()))),
      ],
    ]))));
  }
}
