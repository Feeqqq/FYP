import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/splash_screen.dart';
import 'theme/volt.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load the public config (SUPABASE_URL + SUPABASE_ANON_KEY only — never
  // put secret keys in .env: it is bundled into the app as an asset).
  await dotenv.load(fileName: ".env");

  final supabaseUrl = dotenv.env['SUPABASE_URL'] ?? '';
  final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'] ?? '';

  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    runApp(const _MissingConfigApp());
    return;
  }

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseAnonKey,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JomBola',
      debugShowCheckedModeBanner: false,
      theme: Volt.theme(),
      home: SplashScreen(),
    );
  }
}

/// Shown instead of a white screen when `.env` has not been filled in yet.
class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              "SUPABASE CONFIG MISSING.\n\nAdd SUPABASE_URL and SUPABASE_ANON_KEY "
              "to .env (see .env.example) and restart the app.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, height: 1.5),
            ),
          ),
        ),
      ),
    );
  }
}
