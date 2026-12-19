import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../data/supabase_client.dart';
import '../models/user_model.dart';
import '../services/authentication_service.dart';
import '../theme/ui.dart';
import '../widgets/ui.dart';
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
          backgroundColor: Ui.red,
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
              backgroundColor: Ui.red,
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
            backgroundColor: Ui.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: Ui.pagePad,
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
                        const UiGap(h: 8),
                        const Row(
                          children: [
                            UiLogoMark(size: 42),
                            UiGap(w: 11),
                            UiTitle('JOMBOLA', size: 25),
                          ],
                        ),

                        const UiGap(h: 52),

                        // Hero display headline
                        UiTitle(
                          _isLogin ? 'FIND YOUR\nGAME.' : 'JOIN THE\nSQUAD.',
                          size: 56,
                          maxLines: 2,
                        ),
                        const UiTitle(
                          'OWN THE PITCH.',
                          size: 56,
                          color: Ui.volt,
                          maxLines: 2,
                        ),
                        const UiGap(h: 16),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 290),
                          child: Text(
                            _isLogin
                                ? 'Book futsal pitches around you, jump into open squads, pay in seconds.'
                                : 'Enter the arena and create your player account in seconds.',
                            style: Ui.body(
                              size: 12.5,
                              color: Ui.muted,
                              height: 1.55,
                            ),
                          ),
                        ),

                        const Spacer(),
                        const UiGap(h: 36),

                        // Inputs
                        UiField(
                          controller: _emailController,
                          hint: 'EMAIL',
                          icon: Icons.mail_outline,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const UiGap(h: 12),
                        UiField(
                          controller: _passwordController,
                          hint: 'PASSWORD',
                          icon: Icons.lock_outline,
                          obscure: true,
                        ),
                        const UiGap(h: 14),

                        // Primary CTA
                        UiButton(
                          _isLogin ? 'LOG IN' : 'CREATE ACCOUNT',
                          onTap: _authenticate,
                          arrow: true,
                          height: 58,
                          busy: _isLoading,
                        ),
                        const UiGap(h: 10),

                        // Toggle Login / Create account
                        UiButton(
                          _isLogin ? 'CREATE ACCOUNT' : 'LOG IN',
                          onTap: _isLoading
                              ? null
                              : () => setState(() => _isLogin = !_isLogin),
                          variant: UiButtonVariant.ghost,
                        ),
                        const UiGap(h: 20),

                        // Footer
                        Text.rich(
                          TextSpan(
                            style: Ui.eyebrow(color: Ui.muted).copyWith(
                              fontSize: 9.5,
                              letterSpacing: 1.6,
                              fontWeight: FontWeight.w700,
                            ),
                            children: const [
                              TextSpan(text: 'SECURED BY '),
                              TextSpan(
                                text: 'SUPABASE',
                                style: TextStyle(color: Ui.ink),
                              ),
                              TextSpan(text: ' · PAYMENTS BY '),
                              TextSpan(
                                text: 'TOYYIBPAY',
                                style: TextStyle(color: Ui.ink),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const UiGap(h: 4),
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
