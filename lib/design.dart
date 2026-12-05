import 'package:flutter/material.dart';

const brand = Color(0xff12665b);
const ink = Color(0xff142d2b);
const brandAccent = Color(0xfff6c86a);
const productName = 'RochPath';
const productTagline = 'Find your path. Build your future.';
ThemeData careerTheme(Brightness brightness) {
  final colors=ColorScheme.fromSeed(seedColor:brand,brightness:brightness);
  final dark=brightness==Brightness.dark;
  final base=ThemeData(useMaterial3:true,colorScheme:colors,brightness:brightness);
  final border=OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide(color:colors.outlineVariant));
  return base.copyWith(
    scaffoldBackgroundColor:dark?const Color(0xff101e1d):const Color(0xfff4f7f3),
    appBarTheme:AppBarTheme(backgroundColor:dark?const Color(0xff101e1d):Colors.white,foregroundColor:colors.onSurface,elevation:0,centerTitle:false),
    cardTheme:CardThemeData(color:dark?const Color(0xff1b302e):Colors.white,elevation:0,margin:const EdgeInsets.symmetric(vertical:7),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18),side:BorderSide(color:colors.outlineVariant.withValues(alpha:.55)))),
    inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:dark?const Color(0xff1b302e):Colors.white,border:border,enabledBorder:border,focusedBorder:border.copyWith(borderSide:BorderSide(color:colors.primary,width:2)),contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16)),
    filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(minimumSize:const Size(48,48),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)))),
    outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(minimumSize:const Size(48,48),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)))),
    navigationBarTheme:NavigationBarThemeData(height:76,backgroundColor:colors.surface,indicatorColor:colors.primaryContainer),
    snackBarTheme:const SnackBarThemeData(behavior:SnackBarBehavior.floating),
    textTheme:base.textTheme.apply(bodyColor:colors.onSurface,displayColor:colors.onSurface),
  );
}

class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key,this.size=42});
  @override Widget build(BuildContext context)=>Container(width:size,height:size,decoration:BoxDecoration(color:brand,borderRadius:BorderRadius.circular(size*.28)),child:CustomPaint(painter:const _RochPathMark()));
}
/// Original scalable mark: a rising path towards a golden sunrise.
class _RochPathMark extends CustomPainter {
  const _RochPathMark();
  @override void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final path = Path()..moveTo(23,75)..lineTo(23,58)..lineTo(43,38)..lineTo(55,50)..lineTo(72,33)..lineTo(72,50)..lineTo(55,67)..lineTo(43,55)..close();
    canvas.drawPath(path, Paint()..color=Colors.white);
    canvas.drawCircle(const Offset(72,23), 9, Paint()..color=brandAccent);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _RochPathMark oldDelegate)=>false;
}
class HeroPanel extends StatelessWidget {
  final String heading,description;
  final Widget? action;
  const HeroPanel({super.key,required this.heading,required this.description,this.action});
  @override Widget build(BuildContext context)=>Container(
    width:double.infinity,padding:const EdgeInsets.all(24),
    decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xff103e3c),Color(0xff12665b)],begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(22)),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('ROCHPATH  /  CAREER WORKSPACE',style:TextStyle(color:Color(0xffb4e7d4),fontSize:11,fontWeight:FontWeight.w700,letterSpacing:1.4)),
      const SizedBox(height:16),Text(heading,style:const TextStyle(color:Colors.white,fontSize:28,fontWeight:FontWeight.w800,height:1.2)),
      const SizedBox(height:8),Text(description,style:const TextStyle(color:Color(0xffe0f5eb),height:1.5)),
      if(action!=null)...[const SizedBox(height:20),action!],
    ]));
}
class MetricTile extends StatelessWidget {
  final IconData icon;final String label,value;final VoidCallback? onTap;
  const MetricTile({super.key,required this.icon,required this.label,required this.value,this.onTap});
  @override Widget build(BuildContext context)=>Card(child:InkWell(borderRadius:BorderRadius.circular(18),onTap:onTap,child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Icon(icon,color:Theme.of(context).colorScheme.primary),const SizedBox(height:12),
    Text(value,style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w800)),
    Text(label,style:Theme.of(context).textTheme.bodyMedium),
  ]))));
}
