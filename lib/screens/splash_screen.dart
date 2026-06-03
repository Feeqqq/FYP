import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- YOUR APP IMPORTS ---
import '../models/user_model.dart';
import 'login_screen.dart';
import 'player/player_home_screen.dart'; // The Green Feed
// import 'admin/admin_home_screen.dart'; // The Royal Blue God
import 'admin/hq_dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _startSplashTimer();
  }

  void _startSplashTimer() {
    Timer(const Duration(milliseconds: 2500), () async {
      _routeUser();
    });
  }

  // 🔥 THE MASTER ROUTER (Symmetrical to Login Screen)
  Future<void> _routeUser() async {
    User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      if (mounted)
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => LoginScreen()),
        );
    } else {
      try {
        DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .get();

        if (doc.exists && doc.data() != null) {
          // 🛡️ USE THE BULLETPROOF SHIELD!
          // This ensures the role is perfectly sanitized (lowercase, no spaces)
          JomBolaUser user = JomBolaUser.fromMap(
            doc.data() as Map<String, dynamic>,
            doc.id,
          );

          if (mounted) {
            // 🚨 THE ROUTING INTERCEPTOR
            if (user.role == 'admin') {
              // 👑 GOD MODE
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => HQDashboardScreen(user: user),
                ),
              );
            } else {
              // ⚽ PLAYER & OWNER MODE
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => PlayerHomeScreen(user: user)),
              );
            }
          }
        } else {
          if (mounted)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => LoginScreen()),
            );
        }
      } catch (e) {
        if (mounted)
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => LoginScreen()),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF50D37F),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(5, (index) {
            return const Text(
              "'JOMBOLA'",
              style: TextStyle(
                fontSize: 60,
                fontWeight: FontWeight.w900,
                color: Colors.black,
                letterSpacing: -2.5,
                height: 1.0,
              ),
            );
          }),
        ),
      ),
    );
  }
}
