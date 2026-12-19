import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

// --- APP IMPORTS ---
import '../models/user_model.dart';
import '../services/authentication_service.dart';
import '../theme/volt.dart';
import '../widgets/volt.dart';
import 'login_screen.dart';
import 'player/player_home_screen.dart';
import 'owner/owner_dashboard.dart';
import 'staff/staff_dashboard.dart';
import 'admin/hq_dashboard_screen.dart';
import 'admin/admin_web_dashboard.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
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

  // MASTER ROUTER (Symmetrical to Login Screen)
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
        // ROUTING INTERCEPTOR (mirrors LoginScreen)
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
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const VoltLogoMark(size: 64),
                const VoltGap(h: 20),
                const VoltTitle('JOMBOLA', size: 40),
                const VoltGap(h: 8),
                const VoltEyebrow('OWN THE PITCH', color: Volt.muted),
                const VoltGap(h: 36),
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Volt.volt,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
