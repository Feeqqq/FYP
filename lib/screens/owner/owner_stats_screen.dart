import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../models/user_model.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';

class OwnerStatsScreen extends StatelessWidget {
  final JomBolaUser user;

  const OwnerStatsScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Volt.pagePad,
                  14,
                  Volt.pagePad,
                  8,
                ),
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
                          VoltEyebrow('ARENA ANALYTICS'),
                          VoltGap(h: 4),
                          VoltTitle('FINANCIAL OVERVIEW.', size: 27),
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
                          padding: const EdgeInsets.all(Volt.pagePad),
                          child: const VoltTitle(
                            'RADAR INTERFERENCE.',
                            size: 22,
                            color: Volt.red,
                          ),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Volt.volt),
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
                        horizontal: Volt.pagePad,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            "LIVE TELEMETRY FROM YOUR ARENAS.",
                            style: Volt.eyebrow(color: Volt.muted),
                          ),
                          const VoltGap(h: 18),

                          // Volt hero revenue card
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(Volt.rCard),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Volt.volt, Volt.voltDark],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const VoltEyebrow(
                                      'GROSS VOLUME (RM)',
                                      color: Volt.onVolt,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Volt.onVolt,
                                        borderRadius:
                                            BorderRadius.circular(Volt.rPill),
                                      ),
                                      child: Text(
                                        'ALL TIME',
                                        style: Volt.body(
                                          size: 9,
                                          color: Volt.volt,
                                          weight: FontWeight.w800,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const VoltGap(h: 14),
                                VoltNumber(
                                  totalRevenue.toStringAsFixed(2),
                                  size: 56,
                                  color: Volt.onVolt,
                                ),
                                const VoltGap(h: 8),
                                Text(
                                  'FROM LEDGER · $matchesHosted MATCHES',
                                  style: Volt.body(
                                    size: 10,
                                    color: Volt.onVolt.withValues(alpha: 0.6),
                                    weight: FontWeight.w700,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const VoltGap(h: 24),
                          const VoltSectionHeader('PERFORMANCE METRICS'),
                          const VoltGap(h: 12),

                          Row(
                            children: [
                              Expanded(
                                child: _buildMetricCard(
                                  "TOTAL MATCHES",
                                  matchesHosted.toString(),
                                  Icons.sports_soccer_outlined,
                                  Volt.ink,
                                ),
                              ),
                              const VoltGap(w: 12),
                              Expanded(
                                child: _buildMetricCard(
                                  "PLAYERS DEPLOYED",
                                  totalPlayersHosted.toString(),
                                  Icons.group_outlined,
                                  Volt.volt,
                                ),
                              ),
                            ],
                          ),

                          const VoltGap(h: 14),

                          // Fill rate card
                          VoltCard(
                            watermark: '${fillRate.round()}%',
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
                                        color: Volt.squadBlueDim,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Volt.squadBlue,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.pie_chart_outline,
                                        color: Volt.squadBlueTint,
                                        size: 24,
                                      ),
                                    ),
                                    const VoltGap(w: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const VoltEyebrow(
                                            'AVERAGE FILL RATE',
                                            color: Volt.muted,
                                          ),
                                          const VoltGap(h: 6),
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.baseline,
                                            textBaseline:
                                                TextBaseline.alphabetic,
                                            children: [
                                              VoltNumber(
                                                '${fillRate.toStringAsFixed(1)}%',
                                                size: 36,
                                              ),
                                              const VoltGap(w: 8),
                                              Flexible(
                                                child: Text(
                                                  '($totalPlayersHosted / $totalCapacityOffered slots)',
                                                  style: Volt.body(
                                                    size: 11,
                                                    color: Volt.muted,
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
                                const VoltGap(h: 16),
                                VoltProgress(fillRate / 100),
                              ],
                            ),
                          ),

                          const VoltGap(h: 28),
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
    return VoltPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Volt.surface2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Volt.hairline),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: Volt.ink, size: 18),
          ),
          const VoltGap(h: 16),
          VoltNumber(value, size: 38, color: valueColor),
          const VoltGap(h: 6),
          Text(
            title.toUpperCase(),
            style: Volt.body(
              size: 9.5,
              color: Volt.muted,
              weight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
