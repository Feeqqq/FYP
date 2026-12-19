import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:convert';
import '../../models/user_model.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';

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

    final VoltTagTone teamTone = team == 'SQUAD ORANGE'
        ? VoltTagTone.orange
        : team == 'SQUAD BLUE'
            ? VoltTagTone.blue
            : VoltTagTone.neutral;

    return Scaffold(
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: Column(
            children: [
              // ---- Header ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Volt.pagePad, 12, Volt.pagePad, 4),
                child: Row(
                  children: [
                    VoltIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const VoltGap(w: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          VoltEyebrow('MATCH DAY · ENTRY'),
                          VoltGap(h: 4),
                          VoltTitle('BOARDING PASS', size: 30, maxLines: 1),
                        ],
                      ),
                    ),
                    const VoltGap(w: 8),
                    const VoltTag('VERIFIED', tone: VoltTagTone.volt),
                  ],
                ),
              ),

              // ---- Ticket body ----
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Volt.pagePad),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: VoltCard(
                        padding: EdgeInsets.zero,
                        watermark: watermark,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Volt ticket header
                            Container(
                              padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                              color: Volt.volt,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      VoltEyebrow(
                                        'JOMBOLA · BOARDING PASS',
                                        color: Volt.onVolt,
                                      ),
                                      Icon(
                                        Icons.bolt,
                                        color: Volt.onVolt,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                  const VoltGap(h: 12),
                                  VoltTitle(
                                    fieldName,
                                    size: 32,
                                    color: Volt.onVolt,
                                  ),
                                  const VoltGap(h: 8),
                                  Text(
                                    date.isNotEmpty
                                        ? '${date.toUpperCase()} · ${time.toUpperCase()}'
                                        : time.toUpperCase(),
                                    style: Volt.body(
                                      size: 12,
                                      color: Volt.onVolt,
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
                                    color: Volt.ink,
                                    borderRadius:
                                        BorderRadius.circular(Volt.rInner),
                                  ),
                                  child: QrImageView(
                                    data: securePayload,
                                    version: QrVersions.auto,
                                    size: 220.0,
                                    backgroundColor: Volt.ink,
                                    eyeStyle: const QrEyeStyle(
                                      eyeShape: QrEyeShape.square,
                                      color: Volt.onVolt,
                                    ),
                                    dataModuleStyle: const QrDataModuleStyle(
                                      dataModuleShape:
                                          QrDataModuleShape.square,
                                      color: Volt.onVolt,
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
                                      VoltAvatar(
                                        initial,
                                        size: 40,
                                        color: team == 'SQUAD ORANGE'
                                            ? Volt.squadOrangeTint
                                            : team == 'SQUAD BLUE'
                                                ? Volt.squadBlueTint
                                                : Volt.volt,
                                      ),
                                      const VoltGap(w: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              displayName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Volt.display(
                                                size: 22,
                                                color: Volt.ink,
                                              ),
                                            ),
                                            const VoltGap(h: 2),
                                            Text(
                                              user.email.toUpperCase(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Volt.body(
                                                size: 10.5,
                                                color: Volt.muted,
                                                weight: FontWeight.w700,
                                                letterSpacing: 0.6,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),

                                  const VoltGap(h: 16),
                                  Container(height: 1, color: Volt.hairline),
                                  const VoltGap(h: 16),

                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const VoltEyebrow(
                                              'TEAM',
                                              color: Volt.muted,
                                            ),
                                            const VoltGap(h: 6),
                                            VoltTag(
                                              team ?? 'UNASSIGNED',
                                              tone: teamTone,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const VoltGap(w: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            const VoltEyebrow(
                                              'POSITION',
                                              color: Volt.muted,
                                            ),
                                            const VoltGap(h: 8),
                                            Text(
                                              positionLabel,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Volt.body(
                                                size: 12.5,
                                                color: Volt.ink,
                                                weight: FontWeight.w800,
                                                letterSpacing: 1.0,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),

                                  const VoltGap(h: 20),

                                  Center(
                                    child: Text(
                                      'PRESENT TO JOMBOLA STAFF',
                                      style: Volt.eyebrow(color: Volt.muted),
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
                      color: Volt.hairlineStrong,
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
                color: Volt.canvas,
                shape: BoxShape.circle,
                border: Border.all(color: Volt.hairline),
              ),
            ),
          ),
          Positioned(
            right: -11,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Volt.canvas,
                shape: BoxShape.circle,
                border: Border.all(color: Volt.hairline),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
