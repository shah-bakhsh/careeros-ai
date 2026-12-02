import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens.dart';
import 'design.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL',defaultValue:'https://czalvfdfwkdundjdqvme.supabase.co');
  const key = String.fromEnvironment('SUPABASE_KEY',defaultValue:'sb_publishable_KR2OEFSlm6CHyxGMNCF0iQ_OU0fjjQL');
  if (url.isEmpty || key.isEmpty) {
    runApp(const MaterialApp(home: Scaffold(body: Center(child: Padding(padding: EdgeInsets.all(24), child: Text('CareerOS setup required. Run with SUPABASE_URL and SUPABASE_KEY as described in README.md.'))))));
    return;
  }
  try {
    await Supabase.initialize(url: url, anonKey: key);
    runApp(const CareerApp());
  } catch (_) {
    runApp(const MaterialApp(home: Scaffold(body: Center(child: Text('Unable to initialize Supabase. Check project configuration.')))));
  }
}

class CareerApp extends StatelessWidget {
  const CareerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CareerOS AI', debugShowCheckedModeBanner: false,
    theme: careerTheme(Brightness.light),
    darkTheme: careerTheme(Brightness.dark),
    themeMode: ThemeMode.system,
    home: const AuthGate(),
  );
}
