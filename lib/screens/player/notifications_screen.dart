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
  int _streamKey = 0;

  String _cap(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  Future<void> _markAsRead(String docId) async {
    await NotificationRepository.markRead(docId);
  }

  Future<void> _markAllAsRead() async {
    await NotificationRepository.markAllRead(widget.user.uid);
  }

  Widget _buildSkeletonList() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: Ui.pagePad),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Ui.hairline)),
      ),
      child: Column(
        children: List.generate(4, (index) {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Ui.hairline)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiSkeleton(width: 32, height: 32, radius: 8),
                UiGap(w: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiSkeleton(width: 60, height: 10, radius: 4),
                      UiGap(h: 7),
                      UiSkeleton(width: 180, height: 12, radius: 4),
                      UiGap(h: 6),
                      UiSkeleton(width: 130, height: 10, radius: 4),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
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
                padding:
                    const EdgeInsets.fromLTRB(Ui.pagePad, 10, Ui.pagePad, 12),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      size: 32,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 10),
                    const Expanded(
                      child: UiTitle('Notifications', size: 24),
                    ),
                    Tooltip(
                      message: "Mark all as read",
                      child: UiIconButton(
                        Icons.done_all,
                        size: 32,
                        onTap: _markAllAsRead,
                      ),
                    ),
                  ],
                ),
              ),

              // ---- Notifications Feed ----
              Expanded(
                child: KeyedSubtree(
                  key: ValueKey(_streamKey),
                  child: StreamBuilder<List<Map<String, dynamic>>>(
                    stream: NotificationRepository.watchNotifications(
                        widget.user.uid),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: Ui.pagePad),
                          child: Column(
                            children: [
                              UiErrorBanner(
                                message: "Couldn't load notifications",
                                detail: 'Check your connection and try again.',
                                onRetry: () => setState(() => _streamKey++),
                              ),
                            ],
                          ),
                        );
                      }
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildSkeletonList();
                      }

                      var notifications = snapshot.data ?? [];

                      if (notifications.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: Ui.pagePad, vertical: 8),
                          child: UiEmptyState(
                            title: "All caught up",
                            message:
                                "Match updates, payments, and alerts will show up here.",
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: Ui.pagePad),
                        itemCount: notifications.length,
                        itemBuilder: (context, index) {
                          var data = notifications[index];
                          String docId = data['id'].toString();
                          return _buildNotificationRow(
                            data,
                            docId,
                            showTopBorder: index == 0,
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationRow(
    Map<String, dynamic> data,
    String docId, {
    bool showTopBorder = false,
  }) {
    bool isRead = data['isRead'] ?? false;
    String type = (data['type'] ?? 'SYSTEM').toString().toUpperCase();
    String title = (data['title'] ?? 'Update').toString();
    String message = (data['message'] ?? '').toString();

    Color accentColor = Ui.volt;
    IconData icon = Icons.notifications_none;
    UiTagTone tagTone = UiTagTone.neutral;

    if (type == 'MATCH') {
      accentColor = Ui.green;
      icon = Icons.sports_soccer;
      tagTone = UiTagTone.volt;
    } else if (type == 'PAYMENT') {
      accentColor = Ui.squadBlueTint;
      icon = Icons.receipt_long;
      tagTone = UiTagTone.blue;
    } else if (type == 'ALERT') {
      accentColor = Ui.red;
      icon = Icons.warning_amber_rounded;
      tagTone = UiTagTone.red;
    } else if (type == 'SYSTEM') {
      accentColor = Ui.heatTint;
      icon = Icons.info_outline;
      tagTone = UiTagTone.orange;
    }

    return InkWell(
      onTap: isRead ? null : () => _markAsRead(docId),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          border: Border(
            top: showTopBorder
                ? const BorderSide(color: Ui.hairline)
                : BorderSide.none,
            bottom: const BorderSide(color: Ui.hairline),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Ui.surface2,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Ui.hairline),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                color: isRead ? Ui.dim : accentColor,
                size: 16,
              ),
            ),
            const UiGap(w: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      UiTag(
                        _cap(type),
                        tone: isRead ? UiTagTone.neutral : tagTone,
                      ),
                      if (!isRead)
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Ui.volt,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const UiGap(h: 6),
                  Text(
                    title,
                    style: Ui.body(
                      size: 14,
                      color: isRead ? Ui.muted : Ui.ink,
                      weight: isRead ? FontWeight.w500 : FontWeight.w600,
                    ),
                  ),
                  if (message.isNotEmpty) ...[
                    const UiGap(h: 2),
                    Text(
                      message,
                      style: Ui.body(
                        size: 12,
                        color: isRead ? Ui.dim : Ui.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
