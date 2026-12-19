import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'dart:async';

// --- YOUR APP IMPORTS ---
import '../models/user_model.dart';
import '../services/authentication_service.dart';
import 'login_screen.dart';
import 'player/player_home_screen.dart'; // The Green Feed
import 'owner/owner_dashboard.dart';
import 'staff/staff_dashboard.dart';
import 'admin/hq_dashboard_screen.dart';
import 'admin/admin_web_dashboard.dart';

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
    try {
      JomBolaUser? user = await AuthService.getCurrentUser();

      if (user == null) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => LoginScreen()),
          );
        }
        return;
      }

      if (mounted) {
        // 🚨 THE ROUTING INTERCEPTOR (mirrors LoginScreen)
        if (user.role == 'admin') {
          if (kIsWeb) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => AdminWebDashboard(user: user),
              ),
            );
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => HQDashboardScreen(user: user),
              ),
            );
          }
        } else if (user.role == 'field_owner') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => OwnerDashboard(user: user)),
          );
        } else if (user.role == 'staff') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => StaffDashboard(user: user)),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => PlayerHomeScreen(user: user)),
          );
        }
      }
    } catch (e) {
      if (mounted) {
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
