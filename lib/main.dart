import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_KEY');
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
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff5659da)), scaffoldBackgroundColor: const Color(0xfff6f7fc), inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(), filled: true, fillColor: Colors.white), cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.symmetric(vertical: 6))),
    home: const AuthGate(),
  );
}
