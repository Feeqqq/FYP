import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';

class OwnerStatsScreen extends StatelessWidget {
  final JomBolaUser user;

  const OwnerStatsScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Ui.pagePad,
                  14,
                  Ui.pagePad,
                  8,
                ),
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
                          UiEyebrow('ARENA ANALYTICS'),
                          UiGap(h: 4),
                          UiTitle('FINANCIAL OVERVIEW.', size: 27),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: MatchRepository.watchByOwner(user.uid),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(Ui.pagePad),
                          child: const UiTitle(
                            'RADAR INTERFERENCE.',
                            size: 22,
                            color: Ui.red,
                          ),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Ui.volt),
                      );
                    }

                    var matches = snapshot.data ?? [];

                    double totalRevenue = 0.0;
                    int totalPlayersHosted = 0;
                    int totalCapacityOffered = 0;
                    int matchesHosted = matches.length;

                    for (var data in matches) {
                      final financials = data['financials'];
                      final double earned = financials is Map
                          ? ((financials['total_payable_to_owner'] ?? 0) as num)
                              .toDouble()
                          : 0.0;
                      List joinedPlayers = data['joinedPlayers'] ?? [];
                      int slots = data['totalSlots'] ?? 0;

                      totalRevenue += earned;
                      totalPlayersHosted += joinedPlayers.length;
                      totalCapacityOffered += slots;
                    }

                    double fillRate = totalCapacityOffered > 0
                        ? (totalPlayersHosted / totalCapacityOffered) * 100
                        : 0.0;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Ui.pagePad,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            "LIVE TELEMETRY FROM YOUR ARENAS.",
                            style: Ui.eyebrow(color: Ui.muted),
                          ),
                          const UiGap(h: 18),

                          // Ui hero revenue card
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(Ui.rCard),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Ui.volt, Ui.voltDark],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const UiEyebrow(
                                      'GROSS VOLUME (RM)',
                                      color: Ui.onVolt,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Ui.onVolt,
                                        borderRadius:
                                            BorderRadius.circular(Ui.rPill),
                                      ),
                                      child: Text(
                                        'ALL TIME',
                                        style: Ui.body(
                                          size: 9,
                                          color: Ui.volt,
                                          weight: FontWeight.w800,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const UiGap(h: 14),
                                UiNumber(
                                  totalRevenue.toStringAsFixed(2),
                                  size: 56,
                                  color: Ui.onVolt,
                                ),
                                const UiGap(h: 8),
                                Text(
                                  'FROM LEDGER · $matchesHosted MATCHES',
                                  style: Ui.body(
                                    size: 10,
                                    color: Ui.onVolt.withValues(alpha: 0.6),
                                    weight: FontWeight.w700,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const UiGap(h: 24),
                          const UiSectionHeader('PERFORMANCE METRICS'),
                          const UiGap(h: 12),

                          Row(
                            children: [
                              Expanded(
                                child: _buildMetricCard(
                                  "TOTAL MATCHES",
                                  matchesHosted.toString(),
                                  Icons.sports_soccer_outlined,
                                  Ui.ink,
                                ),
                              ),
                              const UiGap(w: 12),
                              Expanded(
                                child: _buildMetricCard(
                                  "PLAYERS DEPLOYED",
                                  totalPlayersHosted.toString(),
                                  Icons.group_outlined,
                                  Ui.volt,
                                ),
                              ),
                            ],
                          ),

                          const UiGap(h: 14),

                          // Fill rate card
                          UiCard(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: Ui.squadBlueDim,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Ui.squadBlue,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.pie_chart_outline,
                                        color: Ui.squadBlueTint,
                                        size: 24,
                                      ),
                                    ),
                                    const UiGap(w: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const UiEyebrow(
                                            'AVERAGE FILL RATE',
                                            color: Ui.muted,
                                          ),
                                          const UiGap(h: 6),
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.baseline,
                                            textBaseline:
                                                TextBaseline.alphabetic,
                                            children: [
                                              UiNumber(
                                                '${fillRate.toStringAsFixed(1)}%',
                                                size: 36,
                                              ),
                                              const UiGap(w: 8),
                                              Flexible(
                                                child: Text(
                                                  '($totalPlayersHosted / $totalCapacityOffered slots)',
                                                  style: Ui.body(
                                                    size: 11,
                                                    color: Ui.muted,
                                                    weight: FontWeight.w700,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const UiGap(h: 16),
                                UiProgress(fillRate / 100),
                              ],
                            ),
                          ),

                          const UiGap(h: 28),
                        ],
                      ),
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

  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color valueColor,
  ) {
    return UiPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Ui.surface2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Ui.hairline),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: Ui.ink, size: 18),
          ),
          const UiGap(h: 16),
          UiNumber(value, size: 38, color: valueColor),
          const UiGap(h: 6),
          Text(
            title.toUpperCase(),
            style: Ui.body(
              size: 9.5,
              color: Ui.muted,
              weight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
