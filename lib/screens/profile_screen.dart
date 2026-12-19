import 'package:flutter/material.dart';

import '../data/profile_repository.dart';
import '../data/supabase_client.dart';
import '../models/user_model.dart';
import '../theme/ui.dart';
import '../widgets/ui.dart';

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
      await ProfileRepository.updateUser(widget.user.uid, {
        'displayName': _nameController.text.trim().toUpperCase(),
        'preferredPosition': _selectedPosition,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "DOSSIER UPDATED.",
              style: Ui.body(
                size: 12.5,
                color: Ui.ink,
                weight: FontWeight.w800,
              ),
            ),
            backgroundColor: Ui.green,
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
    bool isOwner = widget.user.role == 'field_owner';
    String baseName = (widget.user.displayName?.trim().isNotEmpty == true)
        ? widget.user.displayName!.trim()
        : widget.user.email.split('@')[0];
    String initial = baseName.isNotEmpty ? baseName[0].toUpperCase() : 'P';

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
                        UiEyebrow('IDENTITY'),
                        UiGap(h: 4),
                        UiTitle('YOUR PROFILE', size: 36),
                      ],
                    ),
                  ],
                ),
                const UiGap(h: 24),

                // --- 1. LOCKED ID CARD ---
                UiCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          UiAvatar(
                            initial,
                            size: 50,
                            color: isOwner ? Ui.heat : Ui.volt,
                          ),
                          UiTag(
                            isOwner ? "FIELD OWNER" : "PLAYER",
                            tone: isOwner
                                ? UiTagTone.orange
                                : UiTagTone.volt,
                          ),
                        ],
                      ),
                      const UiGap(h: 22),
                      const UiEyebrow(
                        "ACCOUNT EMAIL (LOCKED)",
                        color: Ui.muted,
                      ),
                      const UiGap(h: 6),
                      Text(
                        widget.user.email,
                        style: Ui.body(
                          size: 14.5,
                          color: Ui.ink.withValues(alpha: 0.8),
                          weight: FontWeight.w600,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Divider(color: Ui.hairline, height: 1),
                      ),
                      const UiEyebrow("KNOWN AS", color: Ui.muted),
                      const UiGap(h: 10),
                      UiField(
                        controller: _nameController,
                        hint: "ENTER NAME",
                        icon: Icons.badge_outlined,
                        textCapitalization: TextCapitalization.characters,
                      ),
                    ],
                  ),
                ),

                const UiGap(h: 28),

                // --- 2. PREFERRED POSITION ---
                const UiSectionHeader(
                  "PREFERRED POSITION",
                  trailing: "FUTURE ALERTS",
                ),
                const UiGap(h: 14),
                Row(
                  children: [
                    Expanded(
                      child: UiChip(
                        "ATTACKER",
                        height: 46,
                        selected: _selectedPosition == "ATTACKER",
                        onTap: () =>
                            setState(() => _selectedPosition = "ATTACKER"),
                      ),
                    ),
                    const UiGap(w: 10),
                    Expanded(
                      child: UiChip(
                        "MIDFIELDER",
                        height: 46,
                        selected: _selectedPosition == "MIDFIELDER",
                        onTap: () =>
                            setState(() => _selectedPosition = "MIDFIELDER"),
                      ),
                    ),
                  ],
                ),
                const UiGap(h: 10),
                Row(
                  children: [
                    Expanded(
                      child: UiChip(
                        "DEFENDER",
                        height: 46,
                        selected: _selectedPosition == "DEFENDER",
                        onTap: () =>
                            setState(() => _selectedPosition = "DEFENDER"),
                      ),
                    ),
                    const UiGap(w: 10),
                    Expanded(
                      child: UiChip(
                        "GOALKEEPER",
                        height: 46,
                        selected: _selectedPosition == "GOALKEEPER",
                        onTap: () =>
                            setState(() => _selectedPosition = "GOALKEEPER"),
                      ),
                    ),
                  ],
                ),

                const UiGap(h: 36),

                // --- 3. SAVE BUTTON ---
                UiButton(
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
