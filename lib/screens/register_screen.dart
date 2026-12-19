import 'package:flutter/material.dart';

import '../data/supabase_client.dart';
import '../services/authentication_service.dart';
import '../theme/ui.dart';
import '../widgets/ui.dart';
import 'player/player_home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _emailError = email.isEmpty ? 'Enter your email address.' : null;
        _passwordError = password.isEmpty ? 'Enter a password.' : null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fill out all fields.'),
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
      // 1. Create the account (AuthService creates the default Player profile)
      final newUser = await AuthService.registerPlayer(
        email: email,
        password: password,
      );

      if (newUser == null) {
        throw Exception('Registration failed.');
      }

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => PlayerHomeScreen(user: newUser)),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage(e)),
            backgroundColor: Ui.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 32,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header row
                        Row(
                          children: [
                            UiIconButton(
                              Icons.arrow_back,
                              onTap: () => Navigator.pop(context),
                            ),
                            const UiGap(w: 12),
                            const UiLogoMark(size: 28),
                            const UiGap(w: 8),
                            const UiTitle('JomBola', size: 16),
                          ],
                        ),

                        const UiGap(h: 36),

                        const UiEyebrow('New player'),
                        const UiGap(h: 6),
                        const UiTitle('Join the squad.', size: 26),
                        const UiGap(h: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 280),
                          child: Text(
                            'Create your player account to jump into open pitches and track your stats.',
                            style: Ui.body(size: 13, color: Ui.muted),
                          ),
                        ),

                        const UiGap(h: 28),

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
                          hint: 'Choose a password',
                          obscure: true,
                          errorText: _passwordError,
                          onChanged: (_) {
                            if (_passwordError != null) {
                              setState(() => _passwordError = null);
                            }
                          },
                        ),

                        const UiGap(h: 18),

                        UiButton(
                          'Create account',
                          onTap: _register,
                          height: 48,
                          busy: _isLoading,
                        ),

                        const Spacer(),
                        const UiGap(h: 24),

                        Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Already have an account? ',
                                style: Ui.body(size: 11, color: Ui.dim),
                              ),
                              GestureDetector(
                                onTap: _isLoading
                                    ? null
                                    : () => Navigator.pop(context),
                                child: Text(
                                  'Log in',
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
