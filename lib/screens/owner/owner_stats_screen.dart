import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';

class OwnerStatsScreen extends StatefulWidget {
  final JomBolaUser user;

  const OwnerStatsScreen({super.key, required this.user});

  @override
  State<OwnerStatsScreen> createState() => _OwnerStatsScreenState();
}

class _OwnerStatsScreenState extends State<OwnerStatsScreen> {
  int _streamKey = 0;

  Widget _buildStatRow({
    required String label,
    String? subtitle,
    required String value,
    double valueSize = 18,
    bool showDivider = true,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(bottom: BorderSide(color: Ui.hairline))
            : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Ui.body(size: 13, color: Ui.muted),
                ),
                if (subtitle != null) ...[
                  const UiGap(h: 2),
                  Text(
                    subtitle,
                    style: Ui.body(size: 11, color: Ui.dim),
                  ),
                ],
              ],
            ),
          ),
          UiNumber(value, size: valueSize),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: Ui.pagePad, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiCard(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      UiSkeleton(width: 96, height: 12),
                      UiSkeleton(width: 72, height: 18),
                    ],
                  ),
                ),
                Divider(color: Ui.hairline, height: 1),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      UiSkeleton(width: 110, height: 12),
                      UiSkeleton(width: 36, height: 18),
                    ],
                  ),
                ),
                Divider(color: Ui.hairline, height: 1),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      UiSkeleton(width: 100, height: 12),
                      UiSkeleton(width: 36, height: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
          UiGap(h: 20),
          UiPanel(
            padding: EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiSkeleton(width: 120, height: 12),
                UiGap(h: 12),
                UiSkeleton(height: 6),
              ],
            ),
          ),
        ],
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
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Ui.pagePad,
                  12,
                  Ui.pagePad,
                  12,
                ),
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
                          UiEyebrow('Arena analytics'),
                          UiGap(h: 2),
                          UiTitle('Overview', size: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  key: ValueKey(_streamKey),
                  stream: MatchRepository.watchByOwner(widget.user.uid),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Ui.pagePad,
                          vertical: 8,
                        ),
                        child: Column(
                          children: [
                            UiErrorBanner(
                              message: "Couldn't load analytics",
                              detail: 'Check your connection and try again.',
                              onRetry: () => setState(() => _streamKey++),
                            ),
                          ],
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildLoadingState();
                    }

                    final matches = snapshot.data ?? [];
                    if (matches.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: Ui.pagePad,
                          vertical: 12,
                        ),
                        child: UiEmptyState(
                          title: 'No match data yet',
                          message:
                              'Host your first match to start tracking revenue and fill rate.',
                        ),
                      );
                    }

                    double totalRevenue = 0.0;
                    int totalPlayersHosted = 0;
                    int totalCapacityOffered = 0;
                    final int matchesHosted = matches.length;

                    for (var data in matches) {
                      final financials = data['financials'];
                      final double earned = financials is Map
                          ? ((financials['total_payable_to_owner'] ?? 0) as num)
                              .toDouble()
                          : 0.0;
                      final List joinedPlayers = data['joinedPlayers'] ?? [];
                      final int slots = data['totalSlots'] ?? 0;

                      totalRevenue += earned;
                      totalPlayersHosted += joinedPlayers.length;
                      totalCapacityOffered += slots;
                    }

                    final double fillRate = totalCapacityOffered > 0
                        ? (totalPlayersHosted / totalCapacityOffered) * 100
                        : 0.0;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        Ui.pagePad,
                        4,
                        Ui.pagePad,
                        24,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          UiCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            child: Column(
                              children: [
                                _buildStatRow(
                                  label: 'Gross volume',
                                  subtitle: 'All time · $matchesHosted matches',
                                  value:
                                      'RM ${totalRevenue.toStringAsFixed(2)}',
                                  valueSize: 20,
                                ),
                                _buildStatRow(
                                  label: 'Matches hosted',
                                  value: '$matchesHosted',
                                ),
                                _buildStatRow(
                                  label: 'Players hosted',
                                  value: '$totalPlayersHosted',
                                  showDivider: false,
                                ),
                              ],
                            ),
                          ),
                          const UiGap(h: 24),
                          UiSectionHeader(
                            'Average fill rate',
                            trailing:
                                '$totalPlayersHosted / $totalCapacityOffered slots',
                          ),
                          const UiGap(h: 10),
                          UiPanel(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Fill rate',
                                      style: Ui.body(size: 13, color: Ui.muted),
                                    ),
                                    UiNumber(
                                      '${fillRate.toStringAsFixed(1)}%',
                                      size: 20,
                                    ),
                                  ],
                                ),
                                const UiGap(h: 12),
                                UiProgress(fillRate / 100, accent: true),
                              ],
                            ),
                          ),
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
}
