import 'package:flutter/material.dart';

import '../../data/supabase_client.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';
import '../owner/owner_dashboard.dart';

class UpgradeToOwnerScreen extends StatefulWidget {
  final JomBolaUser user;

  const UpgradeToOwnerScreen({super.key, required this.user});

  @override
  _UpgradeToOwnerScreenState createState() => _UpgradeToOwnerScreenState();
}

class _UpgradeToOwnerScreenState extends State<UpgradeToOwnerScreen> {
  final _businessNameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _businessNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _upgradeAccount() async {
    if (_businessNameController.text.isEmpty || _phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Enter your business name and contact number to upgrade.",
            style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
          ),
          backgroundColor: Ui.surface2,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await AuthService.updateProfile(widget.user.uid, {
        'role': 'field_owner',
        'businessName': _businessNameController.text.trim(),
        'contactNumber': _phoneController.text.trim(),
      });

      JomBolaUser upgradedUser = JomBolaUser(
        uid: widget.user.uid,
        email: widget.user.email,
        role: 'field_owner',
        businessName: _businessNameController.text.trim(),
      );

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => OwnerDashboard(user: upgradedUser)),
          (route) => false,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Welcome to JomBola Partners.",
              style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
            ),
            backgroundColor: Ui.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Error: ${errorMessage(e)}",
              style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
            ),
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
          child: Column(
            children: [
              // ---- Header ----
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(Ui.pagePad, 10, Ui.pagePad, 0),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      size: 32,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 10),
                    const Expanded(
                      child: UiTitle('Become a partner', size: 24),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                      Ui.pagePad, 16, Ui.pagePad, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ---- Intro Card ----
                      UiPanel(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const UiTitle(
                              "Turn empty slots into revenue",
                              size: 19,
                            ),
                            const UiGap(h: 6),
                            Text(
                              "Upgrade to a field owner account to list your venues, publish open matches, and accept bookings.",
                              style: Ui.body(size: 13, color: Ui.muted),
                            ),
                          ],
                        ),
                      ),

                      const UiGap(h: 24),

                      // ---- Business Form ----
                      const UiSectionHeader("Business details"),
                      const UiGap(h: 12),
                      Text(
                        "Arena or brand name",
                        style: Ui.body(
                          size: 12,
                          color: Ui.muted,
                          weight: FontWeight.w500,
                        ),
                      ),
                      const UiGap(h: 6),
                      UiField(
                        controller: _businessNameController,
                        hint: "e.g. JomBola Arena KL",
                        icon: Icons.sports_soccer,
                      ),
                      const UiGap(h: 14),
                      Text(
                        "Contact number",
                        style: Ui.body(
                          size: 12,
                          color: Ui.muted,
                          weight: FontWeight.w500,
                        ),
                      ),
                      const UiGap(h: 6),
                      UiField(
                        controller: _phoneController,
                        hint: "e.g. 012-345 6789",
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                      ),
                    ],
                  ),
                ),
              ),

              // ---- Bottom CTA ----
              Container(
                padding:
                    const EdgeInsets.fromLTRB(Ui.pagePad, 12, Ui.pagePad, 16),
                decoration: const BoxDecoration(
                  color: Ui.canvas,
                  border: Border(top: BorderSide(color: Ui.hairline)),
                ),
                child: UiButton(
                  "Become a partner",
                  height: 48,
                  busy: _isLoading,
                  onTap: _isLoading ? null : _upgradeAccount,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
