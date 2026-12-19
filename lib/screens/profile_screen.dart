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
  static const _positions = [
    'ATTACKER',
    'MIDFIELDER',
    'DEFENDER',
    'GOALKEEPER',
  ];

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

  String _posShortLabel(String pos) {
    switch (pos) {
      case 'ATTACKER':
        return 'ATT';
      case 'MIDFIELDER':
        return 'MID';
      case 'DEFENDER':
        return 'DEF';
      case 'GOALKEEPER':
        return 'GK';
      default:
        return pos;
    }
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Enter a display name.",
            style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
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
              "Profile updated.",
              style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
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
    bool isOwner = widget.user.role == 'field_owner';
    String baseName = (widget.user.displayName?.trim().isNotEmpty == true)
        ? widget.user.displayName!.trim()
        : widget.user.email.split('@')[0];
    String initial = baseName.isNotEmpty ? baseName[0].toUpperCase() : 'P';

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
                      child: UiTitle('Profile', size: 24),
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
                      // --- Account Card ---
                      UiCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                UiAvatar(initial, size: 40),
                                const UiGap(w: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        baseName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Ui.body(
                                          size: 15,
                                          color: Ui.ink,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                      const UiGap(h: 2),
                                      Text(
                                        widget.user.email,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Ui.body(
                                          size: 12,
                                          color: Ui.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                UiTag(
                                  isOwner ? "Field owner" : "Player",
                                  tone: isOwner
                                      ? UiTagTone.orange
                                      : UiTagTone.volt,
                                ),
                              ],
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 14),
                              child: Divider(color: Ui.hairline, height: 1),
                            ),
                            Text(
                              "Display name",
                              style: Ui.body(
                                size: 12,
                                color: Ui.muted,
                                weight: FontWeight.w500,
                              ),
                            ),
                            const UiGap(h: 6),
                            UiField(
                              controller: _nameController,
                              hint: "Enter name",
                              icon: Icons.badge_outlined,
                              textCapitalization: TextCapitalization.words,
                            ),
                          ],
                        ),
                      ),

                      const UiGap(h: 22),

                      // --- Preferred Position ---
                      const UiSectionHeader(
                        "Preferred position",
                        trailing: "Future alerts",
                      ),
                      const UiGap(h: 10),
                      UiSegmented<String>(
                        options: _positions,
                        value: _selectedPosition,
                        labelOf: _posShortLabel,
                        onChanged: (val) =>
                            setState(() => _selectedPosition = val),
                      ),
                      if (_selectedPosition == 'ANY') ...[
                        const UiGap(h: 6),
                        Text(
                          "Currently set to any position.",
                          style: Ui.body(size: 11, color: Ui.dim),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // --- Sticky Save Bar ---
              Container(
                padding:
                    const EdgeInsets.fromLTRB(Ui.pagePad, 12, Ui.pagePad, 16),
                decoration: const BoxDecoration(
                  color: Ui.canvas,
                  border: Border(top: BorderSide(color: Ui.hairline)),
                ),
                child: UiButton(
                  "Save",
                  height: 48,
                  busy: _isLoading,
                  onTap: _isLoading ? null : _saveProfile,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
