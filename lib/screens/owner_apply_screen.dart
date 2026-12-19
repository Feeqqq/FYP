import 'package:flutter/material.dart';

import '../data/profile_repository.dart';
import '../data/supabase_client.dart';
import '../services/authentication_service.dart';
import '../theme/volt.dart';
import '../widgets/volt.dart';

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
          backgroundColor: Volt.red,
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
              style: TextStyle(color: Volt.onVolt),
            ),
            backgroundColor: Volt.volt,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: ${errorMessage(e)}"),
            backgroundColor: Volt.red,
          ),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: Volt.pagePad,
              vertical: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    VoltIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const VoltGap(w: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          VoltEyebrow('PARTNER WITH US'),
                          VoltGap(h: 4),
                          VoltTitle('OWNER APPLY', size: 27),
                        ],
                      ),
                    ),
                  ],
                ),

                const VoltGap(h: 24),

                // Hero card
                VoltCard(
                  watermark: 'HQ',
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Volt.voltDim,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Volt.hairlineStrong),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.handshake_outlined,
                          size: 26,
                          color: Volt.volt,
                        ),
                      ),
                      const VoltGap(h: 20),
                      const VoltTitle('BECOME AN', size: 42),
                      const VoltTitle(
                        'ARENA BOSS.',
                        size: 42,
                        color: Volt.volt,
                      ),
                      const VoltGap(h: 14),
                      Text(
                        'Upgrade your account to host matches, manage fields, and collect revenue directly through JomBola.',
                        style: Volt.body(
                          size: 13,
                          color: Volt.muted,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const VoltGap(h: 28),
                const VoltSectionHeader('BUSINESS DETAILS'),
                const VoltGap(h: 12),

                VoltField(
                  controller: _businessNameController,
                  hint: 'Registered Business Name',
                  icon: Icons.business_outlined,
                  textCapitalization: TextCapitalization.characters,
                ),

                const VoltGap(h: 24),

                VoltButton(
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
