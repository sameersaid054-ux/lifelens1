import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // ✅ Added for Supabase
import 'package:lifelens1/screens/auth/auth_gate.dart';
import 'package:lifelens1/screens/auth/login_screen.dart';
import 'package:lifelens1/screens/auth/onboarding_screen.dart';
import 'package:lifelens1/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // ✅ Initialize Supabase
  await Supabase.initialize(
    url: 'https://yrcqpmkthxnhlxwputjm.supabase.co', // Your project URL
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlyY3FwbWt0aHhuaGx4d3B1dGptIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTUxMDcwODIsImV4cCI6MjA3MDY4MzA4Mn0.wimykIQ_i5EEfbjjbkfVIkGRF0kdkGEvbSqDa1soRqQ',
  );

  runApp(const LifeLensApp());
}

class LifeLensApp extends StatelessWidget {
  const LifeLensApp({super.key});

  // Check if app is launched for the first time
  Future<bool> _checkFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstLaunch = prefs.getBool('is_first_launch') ?? true;

    if (isFirstLaunch) {
      await prefs.setBool('is_first_launch', false);
    }

    return isFirstLaunch;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LifeLens',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.amber,
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.white,
      ),
      routes: {
        '/home': (context) => const HomeScreen(),
        '/login': (context) => const LoginScreen(),
        // add other named routes here if needed
      },
      home: FutureBuilder<bool>(
        future: _checkFirstLaunch(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SplashScreen();
          }

          final isFirstLaunch = snapshot.data ?? true;

          if (isFirstLaunch) {
            return const OnboardingScreen();
          }

          return const AuthGate();
        },
      ),
    );
  }
}
