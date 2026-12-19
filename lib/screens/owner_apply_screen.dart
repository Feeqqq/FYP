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

  Future<void> _submitApplication() async {
    if (_businessNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("WE NEED A BUSINESS NAME!"),
          backgroundColor: Ui.red,
        ),
      );
      return;
    }

    final user = await AuthService.getCurrentUser();
    if (user == null) return;

    setState(() => _isSubmitting = true);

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
              "APPLICATION SENT TO HQ!",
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
            content: Text("Error: ${errorMessage(e)}"),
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: Ui.pagePad,
              vertical: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiEyebrow('PARTNER WITH US'),
                          UiGap(h: 4),
                          UiTitle('OWNER APPLY', size: 27),
                        ],
                      ),
                    ),
                  ],
                ),

                const UiGap(h: 24),

                // Hero card
                UiCard(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Ui.voltDim,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Ui.hairlineStrong),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.handshake_outlined,
                          size: 26,
                          color: Ui.volt,
                        ),
                      ),
                      const UiGap(h: 20),
                      const UiTitle('BECOME AN', size: 42),
                      const UiTitle(
                        'ARENA BOSS.',
                        size: 42,
                        color: Ui.volt,
                      ),
                      const UiGap(h: 14),
                      Text(
                        'Upgrade your account to host matches, manage fields, and collect revenue directly through JomBola.',
                        style: Ui.body(
                          size: 13,
                          color: Ui.muted,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const UiGap(h: 28),
                const UiSectionHeader('BUSINESS DETAILS'),
                const UiGap(h: 12),

                UiField(
                  controller: _businessNameController,
                  hint: 'Registered Business Name',
                  icon: Icons.business_outlined,
                  textCapitalization: TextCapitalization.characters,
                ),

                const UiGap(h: 24),

                UiButton(
                  'SUBMIT APPLICATION',
                  onTap: _submitApplication,
                  arrow: true,
                  height: 58,
                  busy: _isSubmitting,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
