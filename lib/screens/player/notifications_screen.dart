import 'package:flutter/material.dart';

import '../../data/notification_repository.dart';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';

class NotificationsScreen extends StatefulWidget {
  final JomBolaUser user;

  const NotificationsScreen({super.key, required this.user});

  @override
  _NotificationsScreenState createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  Future<void> _markAsRead(String docId) async {
    await NotificationRepository.markRead(docId);
  }

  Future<void> _markAllAsRead() async {
    await NotificationRepository.markAllRead(widget.user.uid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Header ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Ui.pagePad, 14, Ui.pagePad, 12),
                child: Row(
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
                          UiEyebrow('INCOMING · ALERTS'),
                          UiGap(h: 4),
                          UiTitle('RADAR', size: 36),
                        ],
                      ),
                    ),
                    Tooltip(
                      message: "Mark all as read",
                      child: UiIconButton(
                        Icons.done_all,
                        onTap: _markAllAsRead,
                      ),
                    ),
                  ],
                ),
              ),

              // ---- Notifications Feed ----
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream:
                      NotificationRepository.watchNotifications(widget.user.uid),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          "COMMUNICATION OFFLINE.",
                          style: Ui.eyebrow(color: Ui.red),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Ui.volt),
                      );
                    }

                    var notifications = snapshot.data ?? [];

                    if (notifications.isEmpty) {
                      return _buildEmptyState();
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                          Ui.pagePad, 6, Ui.pagePad, 24),
                      itemCount: notifications.length,
                      itemBuilder: (context, index) {
                        var data = notifications[index];
                        String docId = data['id'].toString();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildNotificationCard(data, docId),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> data, String docId) {
    bool isRead = data['isRead'] ?? false;
    String type = (data['type'] ?? 'SYSTEM').toString().toUpperCase();
    String title = (data['title'] ?? 'Incoming Transmission').toString();
    String message = (data['message'] ?? '').toString();

    Color accentColor = Ui.volt;
    Color bgTint = Ui.voltDim;
    IconData icon = Icons.notifications_none;
    UiTagTone tagTone = UiTagTone.neutral;

    if (type == 'MATCH') {
      accentColor = Ui.volt;
      bgTint = Ui.voltDim;
      icon = Icons.sports_soccer;
      tagTone = UiTagTone.volt;
    } else if (type == 'PAYMENT') {
      accentColor = Ui.squadBlueTint;
      bgTint = Ui.squadBlueDim;
      icon = Icons.receipt_long;
      tagTone = UiTagTone.blue;
    } else if (type == 'ALERT') {
      accentColor = Ui.red;
      bgTint = Ui.red.withValues(alpha: 0.14);
      icon = Icons.warning_amber_rounded;
      tagTone = UiTagTone.red;
    } else if (type == 'SYSTEM') {
      accentColor = Ui.heatTint;
      bgTint = Ui.heatDim;
      icon = Icons.memory;
      tagTone = UiTagTone.orange;
    }

    final inner = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isRead ? Ui.surface2 : bgTint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isRead
                  ? Ui.hairline
                  : accentColor.withValues(alpha: 0.45),
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            color: isRead ? Ui.muted : accentColor,
            size: 20,
          ),
        ),
        const UiGap(w: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  UiTag(type, tone: isRead ? UiTagTone.neutral : tagTone),
                  if (!isRead)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Ui.volt,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              const UiGap(h: 8),
              UiTitle(
                title,
                size: 19,
                color: isRead ? Ui.muted : Ui.ink,
              ),
              if (message.isNotEmpty) ...[
                const UiGap(h: 4),
                Text(
                  message,
                  style: Ui.body(
                    size: 12.5,
                    color: isRead ? Ui.muted.withValues(alpha: 0.75) : Ui.muted,
                    weight: isRead ? FontWeight.w500 : FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    if (isRead) {
      return Opacity(
        opacity: 0.72,
        child: UiPanel(padding: const EdgeInsets.all(14), child: inner),
      );
    }

    return UiCard(
      padding: const EdgeInsets.all(16),
      onTap: () => _markAsRead(docId),
      child: inner,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Ui.pagePad),
        child: UiPanel(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.radar, size: 48, color: Ui.muted),
              const UiGap(h: 14),
              const UiTitle("RADAR CLEAR.", size: 24),
              const UiGap(h: 6),
              Text(
                "No new incoming transmissions.",
                textAlign: TextAlign.center,
                style: Ui.body(size: 12.5, color: Ui.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
