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

  Future<void> _register() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("FILL OUT EVERYTHING!"),
          backgroundColor: Ui.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Create the account (AuthService creates the default Player profile)
      final newUser = await AuthService.registerPlayer(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (newUser == null) {
        throw Exception("REGISTRATION FAILED.");
      }

      if (mounted) {
        // Drop them straight into the Battle Feed!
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
                            const UiLogoMark(size: 36),
                            const UiGap(w: 10),
                            const UiTitle('JOMBOLA', size: 22),
                          ],
                        ),

                        const UiGap(h: 48),

                        const UiEyebrow('NEW PLAYER'),
                        const UiGap(h: 10),
                        const UiTitle('JOIN THE', size: 56),
                        const UiTitle('SQUAD.', size: 56, color: Ui.volt),
                        const UiGap(h: 14),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 280),
                          child: Text(
                            'Create your player account to jump into open pitches and track your stats.',
                            style: Ui.body(
                              size: 12.5,
                              color: Ui.muted,
                              height: 1.55,
                            ),
                          ),
                        ),

                        const Spacer(),
                        const UiGap(h: 36),

                        UiField(
                          controller: _emailController,
                          hint: 'Email Address',
                          icon: Icons.mail_outline,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const UiGap(h: 12),
                        UiField(
                          controller: _passwordController,
                          hint: 'Password',
                          icon: Icons.lock_outline,
                          obscure: true,
                        ),
                        const UiGap(h: 16),

                        UiButton(
                          'CREATE ACCOUNT',
                          onTap: _register,
                          arrow: true,
                          height: 58,
                          busy: _isLoading,
                        ),
                        const UiGap(h: 20),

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
