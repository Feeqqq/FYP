import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../data/supabase_client.dart';
import '../models/user_model.dart';
import '../services/authentication_service.dart';
import '../theme/volt.dart';
import '../widgets/volt.dart';
import 'player/player_home_screen.dart';
import 'owner/owner_dashboard.dart';
import 'admin/hq_dashboard_screen.dart';
import 'admin/admin_web_dashboard.dart';
import 'staff/staff_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLogin = true; // Toggles between Login and Signup
  bool _isLoading = false;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  Future<void> _authenticate() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("FILL ALL FIELDS."),
          backgroundColor: Volt.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      JomBolaUser? currentUser;
      if (_isLogin) {
        // LOG IN
        currentUser = await AuthService.login(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      } else {
        // SIGN UP (Defaults to 'player' role)
        currentUser = await AuthService.registerPlayer(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      }

      if (currentUser != null) {
        if (mounted) {
          // ==========================================
          // ADMIN CROSS-PLATFORM ROUTER
          // ==========================================
          if (currentUser.role == 'admin') {
            if (kIsWeb) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => AdminWebDashboard(user: currentUser!),
                ),
              );
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => HQDashboardScreen(user: currentUser!),
                ),
              );
            }
          } else if (currentUser.role == 'field_owner') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => OwnerDashboard(user: currentUser!),
              ),
            );
          } else if (currentUser.role == 'staff') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => StaffDashboard(user: currentUser!),
              ),
            );
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => PlayerHomeScreen(user: currentUser!),
              ),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("LOGIN FAILED."),
              backgroundColor: Volt.red,
            ),
          );
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage(e)),
            backgroundColor: Volt.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: Volt.pagePad,
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 40,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Brand header
                        const VoltGap(h: 8),
                        const Row(
                          children: [
                            VoltLogoMark(size: 42),
                            VoltGap(w: 11),
                            VoltTitle('JOMBOLA', size: 25),
                          ],
                        ),

                        const VoltGap(h: 52),

                        // Hero display headline
                        VoltTitle(
                          _isLogin ? 'FIND YOUR\nGAME.' : 'JOIN THE\nSQUAD.',
                          size: 56,
                          maxLines: 2,
                        ),
                        const VoltTitle(
                          'OWN THE PITCH.',
                          size: 56,
                          color: Volt.volt,
                          maxLines: 2,
                        ),
                        const VoltGap(h: 16),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 290),
                          child: Text(
                            _isLogin
                                ? 'Book futsal pitches around you, jump into open squads, pay in seconds.'
                                : 'Enter the arena and create your player account in seconds.',
                            style: Volt.body(
                              size: 12.5,
                              color: Volt.muted,
                              height: 1.55,
                            ),
                          ),
                        ),

                        const Spacer(),
                        const VoltGap(h: 36),

                        // Inputs
                        VoltField(
                          controller: _emailController,
                          hint: 'EMAIL',
                          icon: Icons.mail_outline,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const VoltGap(h: 12),
                        VoltField(
                          controller: _passwordController,
                          hint: 'PASSWORD',
                          icon: Icons.lock_outline,
                          obscure: true,
                        ),
                        const VoltGap(h: 14),

                        // Primary CTA
                        VoltButton(
                          _isLogin ? 'LOG IN' : 'CREATE ACCOUNT',
                          onTap: _authenticate,
                          arrow: true,
                          height: 58,
                          busy: _isLoading,
                        ),
                        const VoltGap(h: 10),

                        // Toggle Login / Create account
                        VoltButton(
                          _isLogin ? 'CREATE ACCOUNT' : 'LOG IN',
                          onTap: _isLoading
                              ? null
                              : () => setState(() => _isLogin = !_isLogin),
                          variant: VoltButtonVariant.ghost,
                        ),
                        const VoltGap(h: 20),

                        // Footer
                        Text.rich(
                          TextSpan(
                            style: Volt.eyebrow(color: Volt.muted).copyWith(
                              fontSize: 9.5,
                              letterSpacing: 1.6,
                              fontWeight: FontWeight.w700,
                            ),
                            children: const [
                              TextSpan(text: 'SECURED BY '),
                              TextSpan(
                                text: 'SUPABASE',
                                style: TextStyle(color: Volt.ink),
                              ),
                              TextSpan(text: ' · PAYMENTS BY '),
                              TextSpan(
                                text: 'TOYYIBPAY',
                                style: TextStyle(color: Volt.ink),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const VoltGap(h: 4),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
