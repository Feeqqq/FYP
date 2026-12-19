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
            "WE NEED YOUR DETAILS TO UPGRADE YOU.",
            style: Ui.body(
              size: 12.5,
              color: Ui.ink,
              weight: FontWeight.w800,
            ),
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
              "WELCOME TO THE BIG LEAGUES.",
              style: Ui.body(
                size: 12.5,
                color: Ui.ink,
                weight: FontWeight.w800,
              ),
            ),
            backgroundColor: Ui.heat,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Error: ${errorMessage(e)}",
              style: Ui.body(
                size: 12.5,
                color: Ui.ink,
                weight: FontWeight.w800,
              ),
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
                Ui.pagePad, 14, Ui.pagePad, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ---- Header ----
                Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UiEyebrow('PARTNER PROGRAM'),
                        UiGap(h: 4),
                        UiTitle('FIELD OWNER', size: 34),
                      ],
                    ),
                  ],
                ),
                const UiGap(h: 22),

                // ---- Pitch Hero Card ----
                UiCard(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Ui.heatDim,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Ui.heat.withValues(alpha: 0.45),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.business_center_outlined,
                          size: 24,
                          color: Ui.heatTint,
                        ),
                      ),
                      const UiGap(h: 18),
                      const UiTitle(
                        "TURN EMPTY\nSLOTS INTO\nREVENUE.",
                        size: 36,
                      ),
                      const UiGap(h: 10),
                      Text(
                        "Upgrade to a Field Owner account today. List your arenas, manage games, and get paid.",
                        style: Ui.body(size: 13, color: Ui.muted),
                      ),
                    ],
                  ),
                ),

                const UiGap(h: 28),

                // ---- Business Form ----
                const UiSectionHeader("BUSINESS DETAILS"),
                const UiGap(h: 14),
                UiField(
                  controller: _businessNameController,
                  hint: "Arena / Brand Name",
                  icon: Icons.sports_soccer,
                ),
                const UiGap(h: 12),
                UiField(
                  controller: _phoneController,
                  hint: "Contact Number",
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),

                const UiGap(h: 32),

                // ---- Submit ----
                UiButton(
                  "BECOME A PARTNER",
                  arrow: true,
                  height: 58,
                  busy: _isLoading,
                  onTap: _isLoading ? null : _upgradeAccount,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
