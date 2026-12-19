import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../data/supabase_client.dart';
import '../models/user_model.dart';
import '../services/authentication_service.dart';
import '../theme/ui.dart';
import '../widgets/ui.dart';
import 'admin/admin_web_dashboard.dart';
import 'admin/hq_dashboard_screen.dart';
import 'owner/owner_dashboard.dart';
import 'player/player_home_screen.dart';
import 'staff/staff_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLogin = true; // Toggles between Login and Signup
  bool _isLoading = false;
  String? _emailError;
  String? _passwordError;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _authenticate() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _emailError = email.isEmpty ? 'Enter your email address.' : null;
        _passwordError = password.isEmpty ? 'Enter your password.' : null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fill all fields.'),
          backgroundColor: Ui.red,
        ),
      );
      return;
    }

    setState(() {
      _emailError = null;
      _passwordError = null;
      _isLoading = true;
    });

    try {
      JomBolaUser? currentUser;
      if (_isLogin) {
        // LOG IN
        currentUser = await AuthService.login(email, password);
      } else {
        // SIGN UP (Defaults to 'player' role)
        currentUser = await AuthService.registerPlayer(
          email: email,
          password: password,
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
              content: Text('Login failed.'),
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
                        const UiGap(h: 20),

                        // Wordmark
                        const Row(
                          children: [
                            UiLogoMark(size: 28),
                            UiGap(w: 8),
                            UiTitle('JomBola', size: 16),
                          ],
                        ),

                        const UiGap(h: 36),

                        // Lead headline
                        UiTitle(
                          _isLogin ? 'Find a game\ntonight.' : 'Join the\nsquad.',
                          size: 26,
                          maxLines: 2,
                        ),
                        const UiGap(h: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 280),
                          child: Text(
                            _isLogin
                                ? 'Book a futsal pitch, join an open squad, pay in the app.'
                                : 'Create your player account to jump into open pitches.',
                            style: Ui.body(size: 13, color: Ui.muted),
                          ),
                        ),

                        const UiGap(h: 28),

                        // Email field
                        Text(
                          'Email',
                          style: Ui.body(
                            size: 12,
                            color: Ui.muted,
                            weight: FontWeight.w500,
                          ),
                        ),
                        const UiGap(h: 6),
                        UiField(
                          controller: _emailController,
                          hint: 'you@example.com',
                          keyboardType: TextInputType.emailAddress,
                          errorText: _emailError,
                          onChanged: (_) {
                            if (_emailError != null) {
                              setState(() => _emailError = null);
                            }
                          },
                        ),

                        const UiGap(h: 14),

                        // Password field
                        Text(
                          'Password',
                          style: Ui.body(
                            size: 12,
                            color: Ui.muted,
                            weight: FontWeight.w500,
                          ),
                        ),
                        const UiGap(h: 6),
                        UiField(
                          controller: _passwordController,
                          hint: 'Enter your password',
                          obscure: true,
                          errorText: _passwordError,
                          onChanged: (_) {
                            if (_passwordError != null) {
                              setState(() => _passwordError = null);
                            }
                          },
                        ),

                        const UiGap(h: 18),

                        // Primary CTA
                        UiButton(
                          _isLogin ? 'Log in' : 'Create account',
                          onTap: _authenticate,
                          height: 48,
                          busy: _isLoading,
                        ),

                        if (_isLogin) ...[
                          const UiGap(h: 6),
                          Center(
                            child: TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Contact HQ to reset your password.',
                                          ),
                                        ),
                                      );
                                    },
                              style: TextButton.styleFrom(
                                foregroundColor: Ui.muted,
                                textStyle: Ui.body(
                                  size: 13,
                                  color: Ui.muted,
                                  weight: FontWeight.w500,
                                ),
                              ),
                              child: const Text('Forgot password?'),
                            ),
                          ),
                        ],

                        const Spacer(),
                        const UiGap(h: 24),

                        // Footer
                        Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                _isLogin
                                    ? 'New here? '
                                    : 'Already have an account? ',
                                style: Ui.body(size: 11, color: Ui.dim),
                              ),
                              GestureDetector(
                                onTap: _isLoading
                                    ? null
                                    : () => setState(() {
                                          _isLogin = !_isLogin;
                                          _emailError = null;
                                          _passwordError = null;
                                        }),
                                child: Text(
                                  _isLogin
                                      ? 'Create a player account'
                                      : 'Log in',
                                  style: Ui.body(
                                    size: 12,
                                    color: Ui.ink,
                                    weight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const UiGap(h: 10),
                        Text(
                          'Secured by Supabase · Payments by ToyyibPay',
                          style: Ui.body(size: 11, color: Ui.dim),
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
