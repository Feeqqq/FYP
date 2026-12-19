import 'package:flutter/material.dart';

import '../../data/notification_repository.dart';
import '../../models/user_model.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';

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
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Header ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Volt.pagePad, 14, Volt.pagePad, 12),
                child: Row(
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
                          VoltEyebrow('INCOMING · ALERTS'),
                          VoltGap(h: 4),
                          VoltTitle('RADAR', size: 36),
                        ],
                      ),
                    ),
                    Tooltip(
                      message: "Mark all as read",
                      child: VoltIconButton(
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
                          style: Volt.eyebrow(color: Volt.red),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Volt.volt),
                      );
                    }

                    var notifications = snapshot.data ?? [];

                    if (notifications.isEmpty) {
                      return _buildEmptyState();
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                          Volt.pagePad, 6, Volt.pagePad, 24),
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

    Color accentColor = Volt.volt;
    Color bgTint = Volt.voltDim;
    IconData icon = Icons.notifications_none;
    VoltTagTone tagTone = VoltTagTone.neutral;

    if (type == 'MATCH') {
      accentColor = Volt.volt;
      bgTint = Volt.voltDim;
      icon = Icons.sports_soccer;
      tagTone = VoltTagTone.volt;
    } else if (type == 'PAYMENT') {
      accentColor = Volt.squadBlueTint;
      bgTint = Volt.squadBlueDim;
      icon = Icons.receipt_long;
      tagTone = VoltTagTone.blue;
    } else if (type == 'ALERT') {
      accentColor = Volt.red;
      bgTint = Volt.red.withValues(alpha: 0.14);
      icon = Icons.warning_amber_rounded;
      tagTone = VoltTagTone.red;
    } else if (type == 'SYSTEM') {
      accentColor = Volt.heatTint;
      bgTint = Volt.heatDim;
      icon = Icons.memory;
      tagTone = VoltTagTone.orange;
    }

    final inner = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isRead ? Volt.surface2 : bgTint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isRead
                  ? Volt.hairline
                  : accentColor.withValues(alpha: 0.45),
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            color: isRead ? Volt.muted : accentColor,
            size: 20,
          ),
        ),
        const VoltGap(w: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  VoltTag(type, tone: isRead ? VoltTagTone.neutral : tagTone),
                  if (!isRead)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Volt.volt,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              const VoltGap(h: 8),
              VoltTitle(
                title,
                size: 19,
                color: isRead ? Volt.muted : Volt.ink,
              ),
              if (message.isNotEmpty) ...[
                const VoltGap(h: 4),
                Text(
                  message,
                  style: Volt.body(
                    size: 12.5,
                    color: isRead ? Volt.muted.withValues(alpha: 0.75) : Volt.muted,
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
        child: VoltPanel(padding: const EdgeInsets.all(14), child: inner),
      );
    }

    return VoltCard(
      padding: const EdgeInsets.all(16),
      onTap: () => _markAsRead(docId),
      child: inner,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Volt.pagePad),
        child: VoltPanel(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.radar, size: 48, color: Volt.muted),
              const VoltGap(h: 14),
              const VoltTitle("RADAR CLEAR.", size: 24),
              const VoltGap(h: 6),
              Text(
                "No new incoming transmissions.",
                textAlign: TextAlign.center,
                style: Volt.body(size: 12.5, color: Volt.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
