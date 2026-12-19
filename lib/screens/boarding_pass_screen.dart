import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:convert';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';

class BoardingPassScreen extends StatelessWidget {
  final String matchId;
  final Map<String, dynamic> matchData;
  final JomBolaUser user;

  const BoardingPassScreen({
    super.key,
    required this.matchId,
    required this.matchData,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    // Security payload read by the staff scanner camera.
    String securePayload = jsonEncode({
      'matchId': matchId,
      'email': user.email,
    });

    final String fieldName = (matchData['fieldName'] ?? 'ARENA').toString();
    final String time = (matchData['time'] ?? 'TBA').toString();
    final String date = (matchData['date'] ?? '').toString().trim();
    final String? formatRaw = matchData['format']?.toString().trim();
    final String? watermark =
        (formatRaw != null && formatRaw.isNotEmpty)
            ? formatRaw.toUpperCase()
            : null;

    // Read-only lookup of this player's team/position from joinedPlayers.
    String? team;
    String? position;
    final dynamic joinedRaw = matchData['joinedPlayers'];
    if (joinedRaw is List) {
      for (final p in joinedRaw) {
        if (p is Map &&
            p['email']?.toString().toLowerCase() == user.email.toLowerCase()) {
          final t = p['team']?.toString().trim();
          final pos = p['position']?.toString().trim();
          if (t != null && t.isNotEmpty) team = t.toUpperCase();
          if (pos != null && pos.isNotEmpty) position = pos.toUpperCase();
          break;
        }
      }
    }

    final String displayName = (user.displayName != null &&
            user.displayName!.trim().isNotEmpty)
        ? user.displayName!.trim().toUpperCase()
        : user.email.split('@')[0].toUpperCase();
    final String positionLabel = position ??
        ((user.preferredPosition != null &&
                user.preferredPosition!.trim().isNotEmpty)
            ? user.preferredPosition!.trim().toUpperCase()
            : 'PLAYER');
    final String initial = displayName.isNotEmpty ? displayName[0] : '?';

    final UiTagTone teamTone = team == 'SQUAD ORANGE'
        ? UiTagTone.orange
        : team == 'SQUAD BLUE'
            ? UiTagTone.blue
            : UiTagTone.neutral;

    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: Column(
            children: [
              // ---- Header ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Ui.pagePad, 12, Ui.pagePad, 4),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiEyebrow('MATCH DAY · ENTRY'),
                          UiGap(h: 4),
                          UiTitle('BOARDING PASS', size: 30, maxLines: 1),
                        ],
                      ),
                    ),
                    const UiGap(w: 8),
                    const UiTag('VERIFIED', tone: UiTagTone.volt),
                  ],
                ),
              ),

              // ---- Ticket body ----
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Ui.pagePad),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: UiCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Ui ticket header
                            Container(
                              padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                              color: Ui.volt,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      UiEyebrow(
                                        'JOMBOLA · BOARDING PASS',
                                        color: Ui.onVolt,
                                      ),
                                      Icon(
                                        Icons.bolt,
                                        color: Ui.onVolt,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                  const UiGap(h: 12),
                                  UiTitle(
                                    fieldName,
                                    size: 32,
                                    color: Ui.onVolt,
                                  ),
                                  const UiGap(h: 8),
                                  Text(
                                    date.isNotEmpty
                                        ? '${date.toUpperCase()} · ${time.toUpperCase()}'
                                        : time.toUpperCase(),
                                    style: Ui.body(
                                      size: 12,
                                      color: Ui.onVolt,
                                      weight: FontWeight.w800,
                                      letterSpacing: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // QR payload section
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 28),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Ui.ink,
                                    borderRadius:
                                        BorderRadius.circular(Ui.rInner),
                                  ),
                                  child: QrImageView(
                                    data: securePayload,
                                    version: QrVersions.auto,
                                    size: 220.0,
                                    backgroundColor: Ui.ink,
                                    eyeStyle: const QrEyeStyle(
                                      eyeShape: QrEyeShape.square,
                                      color: Ui.onVolt,
                                    ),
                                    dataModuleStyle: const QrDataModuleStyle(
                                      dataModuleShape:
                                          QrDataModuleShape.square,
                                      color: Ui.onVolt,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // Ticket perforation divider
                            const _TicketPerforation(),

                            // Player / team / position details
                            Padding(
                              padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      UiAvatar(
                                        initial,
                                        size: 40,
                                        color: team == 'SQUAD ORANGE'
                                            ? Ui.squadOrangeTint
                                            : team == 'SQUAD BLUE'
                                                ? Ui.squadBlueTint
                                                : Ui.volt,
                                      ),
                                      const UiGap(w: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              displayName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Ui.display(
                                                size: 22,
                                                color: Ui.ink,
                                              ),
                                            ),
                                            const UiGap(h: 2),
                                            Text(
                                              user.email.toUpperCase(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Ui.body(
                                                size: 10.5,
                                                color: Ui.muted,
                                                weight: FontWeight.w700,
                                                letterSpacing: 0.6,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),

                                  const UiGap(h: 16),
                                  Container(height: 1, color: Ui.hairline),
                                  const UiGap(h: 16),

                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const UiEyebrow(
                                              'TEAM',
                                              color: Ui.muted,
                                            ),
                                            const UiGap(h: 6),
                                            UiTag(
                                              team ?? 'UNASSIGNED',
                                              tone: teamTone,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const UiGap(w: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            const UiEyebrow(
                                              'POSITION',
                                              color: Ui.muted,
                                            ),
                                            const UiGap(h: 8),
                                            Text(
                                              positionLabel,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Ui.body(
                                                size: 12.5,
                                                color: Ui.ink,
                                                weight: FontWeight.w800,
                                                letterSpacing: 1.0,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),

                                  const UiGap(h: 20),

                                  Center(
                                    child: Text(
                                      'PRESENT TO JOMBOLA STAFF',
                                      style: Ui.eyebrow(color: Ui.muted),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketPerforation extends StatelessWidget {
  const _TicketPerforation();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const dashWidth = 6.0;
                const dashGap = 5.0;
                final count =
                    (constraints.maxWidth / (dashWidth + dashGap)).floor();
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    count,
                    (_) => Container(
                      width: dashWidth,
                      height: 1.5,
                      color: Ui.hairlineStrong,
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            left: -11,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Ui.canvas,
                shape: BoxShape.circle,
                border: Border.all(color: Ui.hairline),
              ),
            ),
          ),
          Positioned(
            right: -11,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Ui.canvas,
                shape: BoxShape.circle,
                border: Border.all(color: Ui.hairline),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
