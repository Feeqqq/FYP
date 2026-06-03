import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart'; // Make sure to import it!
import 'package:flutter_dotenv/flutter_dotenv.dart'; // 🔥 1. IMPORT THE VAULT PACKAGE

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 🔥 2. UNLOCK THE VAULT BEFORE THE APP BOOTS
  await dotenv.load(fileName: ".env"); 
  
  // 🔥 THIS IS THE CRITICAL LINE FOR WEB:
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform, 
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
      // CHANGE THIS LINE: Set the home to the SplashScreen!
      home: SplashScreen(), 
    );
  }
}