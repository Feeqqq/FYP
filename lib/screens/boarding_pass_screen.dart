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

  String _formatPosition(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Player';
    final upper = trimmed.toUpperCase();
    const shortCodes = {'ATT', 'MID', 'DEF', 'GK', 'ST', 'CB', 'LW', 'RW', 'CM'};
    if (shortCodes.contains(upper)) return upper;
    return trimmed
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty
            ? ''
            : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    // Security payload read by the staff scanner camera.
    String securePayload = jsonEncode({
      'matchId': matchId,
      'email': user.email,
    });

    final String fieldName = (matchData['fieldName'] ?? 'Arena').toString();
    final String time = (matchData['time'] ?? 'TBA').toString();
    final String date = (matchData['date'] ?? '').toString().trim();

    // Read-only lookup of this player's team/position from joinedPlayers.
    String? teamKey;
    String? position;
    final dynamic joinedRaw = matchData['joinedPlayers'];
    if (joinedRaw is List) {
      for (final p in joinedRaw) {
        if (p is Map &&
            p['email']?.toString().toLowerCase() == user.email.toLowerCase()) {
          final t = p['team']?.toString().trim();
          final pos = p['position']?.toString().trim();
          if (t != null && t.isNotEmpty) teamKey = t.toUpperCase();
          if (pos != null && pos.isNotEmpty) position = pos;
          break;
        }
      }
    }

    final String displayName = (user.displayName != null &&
            user.displayName!.trim().isNotEmpty)
        ? user.displayName!.trim()
        : user.email.split('@')[0];
    final String positionLabel = _formatPosition(
      position ?? (user.preferredPosition ?? ''),
    );

    final String teamLabel = teamKey == 'SQUAD ORANGE'
        ? 'Squad Orange'
        : teamKey == 'SQUAD BLUE'
            ? 'Squad Blue'
            : (teamKey == null ? 'Unassigned' : _formatPosition(teamKey));

    final UiTagTone teamTone = teamKey == 'SQUAD ORANGE'
        ? UiTagTone.squadOrange
        : teamKey == 'SQUAD BLUE'
            ? UiTagTone.blue
            : UiTagTone.neutral;

    final String dateTimeLabel = date.isNotEmpty ? '$date · $time' : time;

    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: Column(
            children: [
              // ---- Header ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Ui.pagePad, 12, Ui.pagePad, 8),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 10),
                    const Expanded(
                      child: UiTitle('Boarding pass', size: 15, maxLines: 1),
                    ),
                    const UiGap(w: 8),
                    const UiTag('Verified', tone: UiTagTone.volt),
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
                            // Ticket header
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const UiEyebrow('Boarding pass'),
                                  const UiGap(h: 4),
                                  UiTitle(
                                    displayName,
                                    size: 19,
                                    maxLines: 1,
                                  ),
                                  const UiGap(h: 2),
                                  Text(
                                    user.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Ui.body(size: 12, color: Ui.muted),
                                  ),
                                ],
                              ),
                            ),

                            Container(height: 1, color: Ui.hairline),

                            // Details rows
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              child: Column(
                                children: [
                                  _DetailRow(label: 'Arena', value: fieldName),
                                  Container(height: 1, color: Ui.hairline),
                                  _DetailRow(
                                      label: 'Date', value: dateTimeLabel),
                                  Container(height: 1, color: Ui.hairline),
                                  _DetailRow(
                                      label: 'Position', value: positionLabel),
                                  Container(height: 1, color: Ui.hairline),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 11),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Squad',
                                          style: Ui.body(
                                              size: 13, color: Ui.muted),
                                        ),
                                        UiTag(teamLabel, tone: teamTone),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            Container(height: 1, color: Ui.hairline),

                            // QR payload section
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Ui.ink,
                                      borderRadius:
                                          BorderRadius.circular(Ui.rInner),
                                    ),
                                    child: QrImageView(
                                      data: securePayload,
                                      version: QrVersions.auto,
                                      size: 210.0,
                                      backgroundColor: Ui.ink,
                                      eyeStyle: const QrEyeStyle(
                                        eyeShape: QrEyeShape.square,
                                        color: Ui.canvas,
                                      ),
                                      dataModuleStyle: const QrDataModuleStyle(
                                        dataModuleShape:
                                            QrDataModuleShape.square,
                                        color: Ui.canvas,
                                      ),
                                    ),
                                  ),
                                  const UiGap(h: 12),
                                  Text(
                                    'Present to JomBola staff at check-in',
                                    textAlign: TextAlign.center,
                                    style: Ui.body(size: 12, color: Ui.muted),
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

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Ui.body(size: 13, color: Ui.muted),
          ),
          const UiGap(w: 16),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: Ui.body(
                size: 13,
                color: Ui.ink,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
