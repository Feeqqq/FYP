import 'package:flutter/material.dart';

import '../data/profile_repository.dart';
import '../data/supabase_client.dart';
import '../services/authentication_service.dart';
import '../theme/ui.dart';
import '../widgets/ui.dart';

class OwnerApplyScreen extends StatefulWidget {
  const OwnerApplyScreen({super.key});

  @override
  State<OwnerApplyScreen> createState() => _OwnerApplyScreenState();
}

class _OwnerApplyScreenState extends State<OwnerApplyScreen> {
  final _businessNameController = TextEditingController();
  bool _isSubmitting = false;
  String? _businessNameError;

  @override
  void dispose() {
    _businessNameController.dispose();
    super.dispose();
  }

  Future<void> _submitApplication() async {
    if (_businessNameController.text.trim().isEmpty) {
      setState(() => _businessNameError = 'Enter your business name.');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a business name.'),
          backgroundColor: Ui.red,
        ),
      );
      return;
    }

    final user = await AuthService.getCurrentUser();
    if (user == null) return;

    setState(() {
      _businessNameError = null;
      _isSubmitting = true;
    });

    try {
      // Upgrade their account!
      await ProfileRepository.updateUser(user.uid, {
        'role': 'field_owner',
        'businessName': _businessNameController.text.trim().toUpperCase(),
        'isApproved': false, // Admin must approve them
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Application sent to HQ.',
              style: TextStyle(color: Ui.onVolt),
            ),
            backgroundColor: Ui.volt,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${errorMessage(e)}'),
            backgroundColor: Ui.red,
          ),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Ui.pagePad,
                  12,
                  Ui.pagePad,
                  12,
                ),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiEyebrow('Partner with us'),
                          UiGap(h: 2),
                          UiTitle('Owner apply', size: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    Ui.pagePad,
                    8,
                    Ui.pagePad,
                    24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      UiCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const UiTitle('Become an arena owner', size: 19),
                            const UiGap(h: 6),
                            Text(
                              'Upgrade your account to host matches, manage fields, and collect revenue directly through JomBola.',
                              style: Ui.body(size: 13, color: Ui.muted),
                            ),
                          ],
                        ),
                      ),

                      const UiGap(h: 24),
                      const UiSectionHeader('Business details'),
                      const UiGap(h: 12),

                      Text(
                        'Registered business name',
                        style: Ui.body(
                          size: 12,
                          color: Ui.muted,
                          weight: FontWeight.w500,
                        ),
                      ),
                      const UiGap(h: 6),
                      UiField(
                        controller: _businessNameController,
                        hint: 'e.g. Arena KL Sdn Bhd',
                        textCapitalization: TextCapitalization.characters,
                        errorText: _businessNameError,
                        onChanged: (_) {
                          if (_businessNameError != null) {
                            setState(() => _businessNameError = null);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom CTA bar
              Container(
                padding: const EdgeInsets.fromLTRB(
                  Ui.pagePad,
                  12,
                  Ui.pagePad,
                  16,
                ),
                decoration: const BoxDecoration(
                  color: Ui.canvas,
                  border: Border(top: BorderSide(color: Ui.hairline)),
                ),
                child: UiButton(
                  'Submit application',
                  height: 48,
                  busy: _isSubmitting,
                  onTap: _submitApplication,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
