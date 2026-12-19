import 'package:flutter/material.dart';

import '../data/profile_repository.dart';
import '../data/supabase_client.dart';
import '../models/user_model.dart';
import '../theme/volt.dart';
import '../widgets/volt.dart';

class ProfileScreen extends StatefulWidget {
  final JomBolaUser user;

  const ProfileScreen({super.key, required this.user});

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameController;
  String _selectedPosition = "ANY";
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.displayName ?? "");
    _selectedPosition = widget.user.preferredPosition ?? "ANY";
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "ENTER A PITCH NAME.",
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
      await ProfileRepository.updateUser(widget.user.uid, {
        'displayName': _nameController.text.trim().toUpperCase(),
        'preferredPosition': _selectedPosition,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "DOSSIER UPDATED.",
              style: Volt.body(
                size: 12.5,
                color: Volt.ink,
                weight: FontWeight.w800,
              ),
            ),
            backgroundColor: Volt.green,
          ),
        );
        Navigator.pop(context);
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
    bool isOwner = widget.user.role == 'field_owner';
    String baseName = (widget.user.displayName?.trim().isNotEmpty == true)
        ? widget.user.displayName!.trim()
        : widget.user.email.split('@')[0];
    String initial = baseName.isNotEmpty ? baseName[0].toUpperCase() : 'P';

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
                        VoltEyebrow('IDENTITY'),
                        VoltGap(h: 4),
                        VoltTitle('YOUR PROFILE', size: 36),
                      ],
                    ),
                  ],
                ),
                const VoltGap(h: 24),

                // --- 1. LOCKED ID CARD ---
                VoltCard(
                  watermark: initial,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          VoltAvatar(
                            initial,
                            size: 50,
                            color: isOwner ? Volt.heat : Volt.volt,
                          ),
                          VoltTag(
                            isOwner ? "FIELD OWNER" : "PLAYER",
                            tone: isOwner
                                ? VoltTagTone.orange
                                : VoltTagTone.volt,
                          ),
                        ],
                      ),
                      const VoltGap(h: 22),
                      const VoltEyebrow(
                        "ACCOUNT EMAIL (LOCKED)",
                        color: Volt.muted,
                      ),
                      const VoltGap(h: 6),
                      Text(
                        widget.user.email,
                        style: Volt.body(
                          size: 14.5,
                          color: Volt.ink.withValues(alpha: 0.8),
                          weight: FontWeight.w600,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Divider(color: Volt.hairline, height: 1),
                      ),
                      const VoltEyebrow("KNOWN AS", color: Volt.muted),
                      const VoltGap(h: 10),
                      VoltField(
                        controller: _nameController,
                        hint: "ENTER NAME",
                        icon: Icons.badge_outlined,
                        textCapitalization: TextCapitalization.characters,
                      ),
                    ],
                  ),
                ),

                const VoltGap(h: 28),

                // --- 2. PREFERRED POSITION ---
                const VoltSectionHeader(
                  "PREFERRED POSITION",
                  trailing: "FUTURE ALERTS",
                ),
                const VoltGap(h: 14),
                Row(
                  children: [
                    Expanded(
                      child: VoltChip(
                        "ATTACKER",
                        height: 46,
                        selected: _selectedPosition == "ATTACKER",
                        onTap: () =>
                            setState(() => _selectedPosition = "ATTACKER"),
                      ),
                    ),
                    const VoltGap(w: 10),
                    Expanded(
                      child: VoltChip(
                        "MIDFIELDER",
                        height: 46,
                        selected: _selectedPosition == "MIDFIELDER",
                        onTap: () =>
                            setState(() => _selectedPosition = "MIDFIELDER"),
                      ),
                    ),
                  ],
                ),
                const VoltGap(h: 10),
                Row(
                  children: [
                    Expanded(
                      child: VoltChip(
                        "DEFENDER",
                        height: 46,
                        selected: _selectedPosition == "DEFENDER",
                        onTap: () =>
                            setState(() => _selectedPosition = "DEFENDER"),
                      ),
                    ),
                    const VoltGap(w: 10),
                    Expanded(
                      child: VoltChip(
                        "GOALKEEPER",
                        height: 46,
                        selected: _selectedPosition == "GOALKEEPER",
                        onTap: () =>
                            setState(() => _selectedPosition = "GOALKEEPER"),
                      ),
                    ),
                  ],
                ),

                const VoltGap(h: 36),

                // --- 3. SAVE BUTTON ---
                VoltButton(
                  "SAVE",
                  arrow: true,
                  height: 58,
                  busy: _isLoading,
                  onTap: _isLoading ? null : _saveProfile,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
