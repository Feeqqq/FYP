import 'package:flutter/material.dart';

import '../../data/supabase_client.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';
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
            style: Volt.body(
              size: 12.5,
              color: Volt.ink,
              weight: FontWeight.w800,
            ),
          ),
          backgroundColor: Volt.surface2,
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
              style: Volt.body(
                size: 12.5,
                color: Volt.ink,
                weight: FontWeight.w800,
              ),
            ),
            backgroundColor: Volt.heat,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Error: ${errorMessage(e)}",
              style: Volt.body(
                size: 12.5,
                color: Volt.ink,
                weight: FontWeight.w800,
              ),
            ),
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
                Volt.pagePad, 14, Volt.pagePad, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ---- Header ----
                Row(
                  children: [
                    VoltIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const VoltGap(w: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        VoltEyebrow('PARTNER PROGRAM'),
                        VoltGap(h: 4),
                        VoltTitle('FIELD OWNER', size: 34),
                      ],
                    ),
                  ],
                ),
                const VoltGap(h: 22),

                // ---- Pitch Hero Card ----
                VoltCard(
                  watermark: 'HQ',
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Volt.heatDim,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Volt.heat.withValues(alpha: 0.45),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.business_center_outlined,
                          size: 24,
                          color: Volt.heatTint,
                        ),
                      ),
                      const VoltGap(h: 18),
                      const VoltTitle(
                        "TURN EMPTY\nSLOTS INTO\nREVENUE.",
                        size: 36,
                      ),
                      const VoltGap(h: 10),
                      Text(
                        "Upgrade to a Field Owner account today. List your arenas, manage games, and get paid.",
                        style: Volt.body(size: 13, color: Volt.muted),
                      ),
                    ],
                  ),
                ),

                const VoltGap(h: 28),

                // ---- Business Form ----
                const VoltSectionHeader("BUSINESS DETAILS"),
                const VoltGap(h: 14),
                VoltField(
                  controller: _businessNameController,
                  hint: "Arena / Brand Name",
                  icon: Icons.sports_soccer,
                ),
                const VoltGap(h: 12),
                VoltField(
                  controller: _phoneController,
                  hint: "Contact Number",
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),

                const VoltGap(h: 32),

                // ---- Submit ----
                VoltButton(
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
