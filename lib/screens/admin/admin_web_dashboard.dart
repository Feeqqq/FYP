import 'package:flutter/material.dart';

import '../../data/broadcast_repository.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';
import '../login_screen.dart';
import 'admin_payout_screen.dart';
import 'admin_player_review_screen.dart';
import 'hq_dashboard_screen.dart';

class AdminWebDashboard extends StatefulWidget {
  final JomBolaUser user;

  const AdminWebDashboard({super.key, required this.user});

  @override
  State<AdminWebDashboard> createState() => _AdminWebDashboardState();
}

class _AdminWebDashboardState extends State<AdminWebDashboard> {
  int _selectedIndex = 0;

  // Broadcast composer controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _showBroadcastDialog() {
    _titleController.clear();
    _messageController.clear();

    showDialog(
      context: context,
      builder: (context) {
        bool isSending = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Volt.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Volt.rCard),
                side: const BorderSide(color: Volt.hairlineStrong),
              ),
              title: const VoltTitle("GLOBAL BROADCAST", size: 26),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VoltPanel(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Volt.red, size: 18),
                          const VoltGap(w: 10),
                          Expanded(
                            child: Text(
                              "This will send a push notification to EVERY registered device. Use with caution.",
                              style: Volt.body(
                                size: 12,
                                color: Volt.heatTint,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const VoltGap(h: 16),
                    const VoltEyebrow("NOTIFICATION TITLE", color: Volt.muted),
                    const VoltGap(h: 8),
                    VoltField(
                      controller: _titleController,
                      hint: "e.g. SERVER UPDATE",
                      icon: Icons.campaign_outlined,
                    ),
                    const VoltGap(h: 14),
                    const VoltEyebrow("NOTIFICATION MESSAGE", color: Volt.muted),
                    const VoltGap(h: 8),
                    VoltField(
                      controller: _messageController,
                      hint: "Type your announcement here...",
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              actions: [
                VoltButton(
                  "CANCEL",
                  variant: VoltButtonVariant.ghost,
                  height: 44,
                  expand: false,
                  onTap: isSending ? null : () => Navigator.pop(context),
                ),
                VoltButton(
                  isSending ? "SENDING..." : "DEPLOY",
                  height: 44,
                  expand: false,
                  busy: isSending,
                  arrow: true,
                  onTap: isSending
                      ? null
                      : () async {
                          if (_titleController.text.isEmpty ||
                              _messageController.text.isEmpty) {
                            return;
                          }

                          setDialogState(() => isSending = true);

                          try {
                            await BroadcastRepository.sendBroadcast(
                              title: _titleController.text,
                              message: _messageController.text,
                              sentBy: widget.user.email,
                            );

                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    "BROADCAST DEPLOYED GLOBALLY.",
                                    style: Volt.body(
                                      size: 12.5,
                                      color: Volt.ink,
                                      weight: FontWeight.w800,
                                    ),
                                  ),
                                  backgroundColor: Volt.green,
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isSending = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    "ERROR: $e",
                                    style: Volt.body(
                                      size: 12.5,
                                      color: Volt.ink,
                                      weight: FontWeight.w800,
                                    ),
                                  ),
                                  backgroundColor: Volt.red,
                                ),
                              );
                            }
                          }
                        },
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminName = widget.user.email.split('@')[0].toUpperCase();
    final adminInitial = adminName.isNotEmpty ? adminName[0] : 'A';

    return Scaffold(
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: Row(
          children: [
            // Web sidebar
            Container(
              width: 264,
              decoration: const BoxDecoration(
                color: Volt.surface,
                border: Border(right: BorderSide(color: Volt.hairline)),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              VoltLogoMark(size: 38),
                              VoltGap(w: 11),
                              VoltTitle("JOMBOLA", size: 28),
                            ],
                          ),
                          const VoltGap(h: 10),
                          const VoltEyebrow("HQ · COMMAND"),
                          const VoltGap(h: 18),
                          VoltPanel(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                VoltAvatar(
                                  adminInitial,
                                  color: Volt.squadBlueTint,
                                  size: 32,
                                ),
                                const VoltGap(w: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const VoltEyebrow("ADMIN", color: Volt.muted),
                                      const VoltGap(h: 2),
                                      Text(
                                        adminName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Volt.body(
                                          size: 12.5,
                                          color: Volt.ink,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(color: Volt.hairline, height: 1),
                    const VoltGap(h: 14),

                    // Navigation links
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        children: [
                          _buildNavItem(
                            Icons.admin_panel_settings_outlined,
                            "HQ Ground Control",
                            0,
                          ),
                          const VoltGap(h: 6),
                          _buildNavItem(
                            Icons.account_balance_outlined,
                            "Financials (Ledger)",
                            1,
                          ),
                          const VoltGap(h: 6),
                          _buildNavItem(
                            Icons.gavel_outlined,
                            "Tribunal (Reviews)",
                            3,
                          ),
                          const VoltGap(h: 6),
                          _buildNavItem(
                            Icons.data_exploration_outlined,
                            "Platform Analytics",
                            2,
                          ),
                        ],
                      ),
                    ),

                    const VoltGap(h: 18),
                    const Divider(color: Volt.hairline, height: 1),
                    const VoltGap(h: 18),

                    // Broadcast trigger
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: VoltButton(
                        "SEND BROADCAST",
                        height: 46,
                        arrow: true,
                        onTap: _showBroadcastDialog,
                      ),
                    ),

                    const Spacer(),
                    const Divider(color: Volt.hairline, height: 1),

                    // Logout button
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(Volt.rPill),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () async {
                            await AuthService.signOut();
                            if (context.mounted) {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(builder: (_) => LoginScreen()),
                                (r) => false,
                              );
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.logout, color: Volt.red, size: 18),
                                const VoltGap(w: 10),
                                Text(
                                  "SYSTEM LOGOUT",
                                  style: Volt.body(
                                    size: 11.5,
                                    color: Volt.red,
                                    weight: FontWeight.w800,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Main desktop content area
            Expanded(
              child: _getDesktopContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String title, int index) {
    final bool isActive = _selectedIndex == index;
    return Material(
      color: isActive ? Volt.voltDim : Colors.transparent,
      shape: StadiumBorder(
        side: BorderSide(
          color: isActive ? Volt.volt : Colors.transparent,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() => _selectedIndex = index),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: isActive ? Volt.volt : Volt.muted,
              ),
              const VoltGap(w: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Volt.body(
                    size: 12.5,
                    color: isActive ? Volt.volt : Volt.muted,
                    weight: isActive ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _getDesktopContent() {
    switch (_selectedIndex) {
      case 0:
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: HQDashboardScreen(user: widget.user),
          ),
        );
      case 1:
        return const AdminPayoutScreen();
      case 2:
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: VoltCard(
                watermark: 'HQ',
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.data_exploration_outlined, size: 46, color: Volt.volt),
                    const VoltGap(h: 14),
                    const VoltTitle("PLATFORM ANALYTICS", size: 28, align: TextAlign.center),
                    const VoltGap(h: 8),
                    const VoltEyebrow("COMING SOON", color: Volt.muted),
                  ],
                ),
              ),
            ),
          ),
        );
      case 3:
        return const AdminPlayerReviewScreen();
      default:
        return const SizedBox();
    }
  }
}
