import 'package:flutter/material.dart';

import '../../data/broadcast_repository.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';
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
              title: const UiTitle('Global broadcast', size: 19),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Ui.redDim,
                        borderRadius: BorderRadius.circular(Ui.rCtl),
                        border: Border.all(color: Ui.red.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Ui.red, size: 16),
                          const UiGap(w: 8),
                          Expanded(
                            child: Text(
                              'This sends a push notification to every registered device. Use with caution.',
                              style: Ui.body(size: 12, color: Ui.ink),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const UiGap(h: 16),
                    Text(
                      'Notification title',
                      style: Ui.body(size: 12, color: Ui.muted, weight: FontWeight.w500),
                    ),
                    const UiGap(h: 6),
                    UiField(
                      controller: _titleController,
                      hint: 'e.g. Server update',
                      icon: Icons.campaign_outlined,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    const UiGap(h: 14),
                    Text(
                      'Notification message',
                      style: Ui.body(size: 12, color: Ui.muted, weight: FontWeight.w500),
                    ),
                    const UiGap(h: 6),
                    UiField(
                      controller: _messageController,
                      hint: 'Type your announcement here...',
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                UiButton(
                  'Cancel',
                  variant: UiButtonVariant.ghost,
                  height: 40,
                  expand: false,
                  onTap: isSending ? null : () => Navigator.pop(context),
                ),
                UiButton(
                  isSending ? 'Sending...' : 'Send broadcast',
                  height: 40,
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
                                    'Broadcast deployed globally.',
                                    style: Ui.body(
                                      size: 13,
                                      color: Ui.green,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isSending = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Error: $e',
                                    style: Ui.body(
                                      size: 13,
                                      color: Ui.red,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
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
    final adminName = widget.user.email.split('@')[0];
    final adminInitial = adminName.isNotEmpty ? adminName[0].toUpperCase() : 'A';

    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: Row(
          children: [
            // Web sidebar
            Container(
              width: 248,
              decoration: const BoxDecoration(
                color: Ui.surface,
                border: Border(right: BorderSide(color: Ui.hairline)),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              UiLogoMark(size: 28),
                              UiGap(w: 8),
                              UiTitle('JomBola', size: 17),
                            ],
                          ),
                          const UiGap(h: 8),
                          const UiEyebrow('Admin'),
                          const UiGap(h: 16),
                          UiPanel(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 9,
                            ),
                            child: Row(
                              children: [
                                UiAvatar(adminInitial, size: 30),
                                const UiGap(w: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Admin',
                                        style: Ui.body(size: 11, color: Ui.muted),
                                      ),
                                      const UiGap(h: 1),
                                      Text(
                                        adminName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Ui.body(
                                          size: 13,
                                          color: Ui.ink,
                                          weight: FontWeight.w600,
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
                    const Divider(color: Ui.hairline, height: 1),
                    const UiGap(h: 12),

                    // Navigation links
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        children: [
                          _buildNavItem(
                            Icons.admin_panel_settings_outlined,
                            'Overview',
                            0,
                          ),
                          const UiGap(h: 4),
                          _buildNavItem(
                            Icons.account_balance_outlined,
                            'Payouts (ledger)',
                            1,
                          ),
                          const UiGap(h: 4),
                          _buildNavItem(
                            Icons.gavel_outlined,
                            'Tribunal (reviews)',
                            3,
                          ),
                          const UiGap(h: 4),
                          _buildNavItem(
                            Icons.data_exploration_outlined,
                            'Platform analytics',
                            2,
                          ),
                        ],
                      ),
                    ),

                    const UiGap(h: 16),
                    const Divider(color: Ui.hairline, height: 1),
                    const UiGap(h: 16),

                    // Broadcast trigger
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: UiButton(
                        'Send broadcast',
                        height: 44,
                        arrow: true,
                        onTap: _showBroadcastDialog,
                      ),
                    ),

                    const Spacer(),
                    const Divider(color: Ui.hairline, height: 1),

                    // Logout button
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(Ui.rCtl),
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
                              horizontal: 12,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.logout, color: Ui.red, size: 17),
                                const UiGap(w: 10),
                                Text(
                                  'Log out',
                                  style: Ui.body(
                                    size: 13,
                                    color: Ui.red,
                                    weight: FontWeight.w500,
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
      color: isActive ? Ui.surface2 : Colors.transparent,
      borderRadius: BorderRadius.circular(Ui.rCtl),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() => _selectedIndex = index),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: isActive ? Ui.ink : Ui.muted,
              ),
              const UiGap(w: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ui.body(
                    size: 13,
                    color: isActive ? Ui.ink : Ui.muted,
                    weight: isActive ? FontWeight.w600 : FontWeight.w500,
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
            constraints: const BoxConstraints(maxWidth: 420),
            child: const Padding(
              padding: EdgeInsets.all(Ui.pagePad),
              child: UiCard(
                padding: EdgeInsets.all(20),
                child: UiEmptyState(
                  title: 'Platform analytics',
                  message: 'Coming soon. Usage and revenue summaries will appear here.',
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
