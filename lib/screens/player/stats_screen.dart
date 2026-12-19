import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../data/review_repository.dart';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';

class StatsScreen extends StatefulWidget {
  final JomBolaUser user;

  const StatsScreen({super.key, required this.user});

  @override
  _StatsScreenState createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late Future<Map<String, dynamic>> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = _fetchCareerStats();
  }

  void _reload() {
    setState(() {
      _statsFuture = _fetchCareerStats();
    });
  }

  Future<Map<String, dynamic>> _fetchCareerStats() async {
    int goals = 0;
    int assists = 0;
    int gamesPlayed = 0;
    int yellowCards = 0;
    int redCards = 0;
    int wins = 0;
    int losses = 0;
    int draws = 0;

    Map<String, Map<String, int>> posStats = {
      'ATTACKER': {'games': 0, 'wins': 0},
      'MIDFIELDER': {'games': 0, 'wins': 0},
      'DEFENDER': {'games': 0, 'wins': 0},
      'GOALKEEPER': {'games': 0, 'wins': 0},
    };

    List<Map<String, dynamic>> endedMatches =
        await MatchRepository.getEndedMatches();

    for (var data in endedMatches) {
      List joined = data['joinedPlayers'] ?? [];

      var myRecord = joined.firstWhere(
        (p) => p is Map && p['email'] == widget.user.email,
        orElse: () => null,
      );

      if (myRecord != null) {
        gamesPlayed++;
        String myTeam = myRecord['team'];
        String winner = data['winner'] ?? "DRAW";
        String myPosition =
            (myRecord['position'] ?? 'UNKNOWN').toString().toUpperCase();

        bool isWin = winner == myTeam;

        if (winner == "DRAW") {
          draws++;
        } else if (isWin) {
          wins++;
        } else {
          losses++;
        }

        if (posStats.containsKey(myPosition)) {
          posStats[myPosition]!['games'] = posStats[myPosition]!['games']! + 1;
          if (isWin) {
            posStats[myPosition]!['wins'] = posStats[myPosition]!['wins']! + 1;
          }
        }

        final matchStats = data['matchStats'];
        if (matchStats is Map && matchStats[widget.user.email] is Map) {
          final myStats = matchStats[widget.user.email] as Map;
          goals += (myStats['goals'] as num?)?.toInt() ?? 0;
          assists += (myStats['assists'] as num?)?.toInt() ?? 0;
          yellowCards += (myStats['yellow'] as num?)?.toInt() ?? 0;
          redCards += (myStats['red'] as num?)?.toInt() ?? 0;
        }
      }
    }

    double winRate = gamesPlayed == 0 ? 0.0 : (wins / gamesPlayed) * 100;

    List<Map<String, dynamic>> memberReviews =
        await ReviewRepository.getMemberReviews(widget.user.email);

    double totalStars = 0;
    int reviewCount = memberReviews.length;

    for (var data in memberReviews) {
      totalStars += (data['stars'] ?? 0) as int;
    }

    double avgRating = reviewCount > 0 ? (totalStars / reviewCount) : 0.0;

    String playStyle = "Academy prospect";
    if (goals > assists && goals >= 3) {
      playStyle = "Lethal finisher";
    } else if (assists > goals && assists >= 3) {
      playStyle = "Midfield maestro";
    } else if (yellowCards + redCards >= 2) {
      playStyle = "The enforcer";
    } else if (gamesPlayed >= 40) {
      playStyle = "Seasoned veteran";
    }

    String tierName = "Unranked";
    UiTagTone tierTone = UiTagTone.neutral;
    if (gamesPlayed > 0) {
      if (avgRating >= 4.5 && gamesPlayed >= 5) {
        tierName = "Elite icon";
        tierTone = UiTagTone.volt;
      } else if (avgRating >= 4.0) {
        tierName = "Prospect";
        tierTone = UiTagTone.blue;
      } else if (avgRating >= 3.0) {
        tierName = "Solid squadmate";
        tierTone = UiTagTone.volt;
      } else {
        tierName = "Rookie";
        tierTone = UiTagTone.red;
      }
    }

    return {
      'goals': goals,
      'assists': assists,
      'games': gamesPlayed,
      'yellow': yellowCards,
      'red': redCards,
      'wins': wins,
      'losses': losses,
      'draws': draws,
      'winRate': winRate,
      'rating': avgRating,
      'reviewCount': reviewCount,
      'style': playStyle,
      'tierName': tierName,
      'tierTone': tierTone,
      'positionStats': posStats,
    };
  }

  Widget _buildSkeleton() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 8, Ui.pagePad, 24),
      children: const [
        UiPanel(
          padding: EdgeInsets.all(14),
          child: Row(
            children: [
              UiSkeleton(width: 40, height: 40, radius: 20),
              UiGap(w: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiSkeleton(width: 120, height: 14, radius: 4),
                    UiGap(h: 8),
                    UiSkeleton(width: 160, height: 10, radius: 4),
                  ],
                ),
              ),
            ],
          ),
        ),
        UiGap(h: 12),
        Row(
          children: [
            Expanded(child: UiSkeleton(height: 68, radius: 10)),
            UiGap(w: 10),
            Expanded(child: UiSkeleton(height: 68, radius: 10)),
          ],
        ),
        UiGap(h: 20),
        UiSkeleton(width: 120, height: 14, radius: 4),
        UiGap(h: 12),
        UiSkeleton(height: 160, radius: 10),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    String displayName =
        widget.user.displayName?.trim().isNotEmpty == true
            ? widget.user.displayName!.trim()
            : widget.user.email.split('@')[0];
    String initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'P';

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
                      child: UiTitle('Stats', size: 24),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: FutureBuilder<Map<String, dynamic>>(
                  future: _statsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildSkeleton();
                    }
                    if (snapshot.hasError) {
                      return Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: Ui.pagePad),
                        child: Column(
                          children: [
                            UiErrorBanner(
                              message: "Couldn't load stats",
                              detail: 'Check your connection and try again.',
                              onRetry: _reload,
                            ),
                          ],
                        ),
                      );
                    }

                    var stats = snapshot.data!;
                    final int games = stats['games'] as int;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                          Ui.pagePad, 4, Ui.pagePad, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // --- Player Summary ---
                          UiPanel(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                UiAvatar(initial, size: 40),
                                const UiGap(w: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      UiTitle(displayName, size: 17),
                                      const UiGap(h: 4),
                                      Text(
                                        '$games matches played',
                                        style: Ui.body(
                                          size: 12,
                                          color: Ui.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                UiTag(
                                  stats['tierName'],
                                  tone: stats['tierTone'] as UiTagTone,
                                ),
                              ],
                            ),
                          ),
                          const UiGap(h: 10),

                          // --- 2-col Key Metrics ---
                          Row(
                            children: [
                              Expanded(
                                child: UiPanel(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const UiEyebrow('Rating'),
                                      const UiGap(h: 4),
                                      Row(
                                        children: [
                                          UiNumber(
                                            stats['rating'].toStringAsFixed(1),
                                            size: 20,
                                          ),
                                          const UiGap(w: 4),
                                          const Icon(
                                            Icons.star_rounded,
                                            color: Ui.volt,
                                            size: 16,
                                          ),
                                        ],
                                      ),
                                      const UiGap(h: 2),
                                      Text(
                                        '${stats['reviewCount']} reviews',
                                        style: Ui.body(
                                          size: 11,
                                          color: Ui.dim,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const UiGap(w: 10),
                              Expanded(
                                child: UiPanel(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const UiEyebrow('Win rate'),
                                      const UiGap(h: 4),
                                      UiNumber(
                                        "${stats['winRate'].toStringAsFixed(0)}%",
                                        size: 20,
                                      ),
                                      const UiGap(h: 2),
                                      Text(
                                        stats['style'],
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Ui.body(
                                          size: 11,
                                          color: Ui.dim,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const UiGap(h: 10),

                          // --- W / D / L Bar ---
                          UiPanel(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "${stats['wins']} W",
                                      style: Ui.body(
                                        size: 12,
                                        color: Ui.green,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      "${stats['draws']} D",
                                      style: Ui.body(
                                        size: 12,
                                        color: Ui.muted,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      "${stats['losses']} L",
                                      style: Ui.body(
                                        size: 12,
                                        color: Ui.red,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const UiGap(h: 8),
                                ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(Ui.rPill),
                                  child: SizedBox(
                                    height: 6,
                                    child: games == 0
                                        ? const ColoredBox(color: Ui.surface2)
                                        : Row(
                                            children: [
                                              if (stats['wins'] > 0)
                                                Expanded(
                                                  flex: stats['wins'],
                                                  child: const ColoredBox(
                                                      color: Ui.green),
                                                ),
                                              if (stats['draws'] > 0)
                                                Expanded(
                                                  flex: stats['draws'],
                                                  child: const ColoredBox(
                                                      color: Ui.muted),
                                                ),
                                              if (stats['losses'] > 0)
                                                Expanded(
                                                  flex: stats['losses'],
                                                  child: const ColoredBox(
                                                      color: Ui.red),
                                                ),
                                            ],
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // --- Pitch Performance ---
                          const UiGap(h: 22),
                          const UiSectionHeader('Performance'),
                          const UiGap(h: 8),
                          Container(
                            decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(color: Ui.hairline),
                              ),
                            ),
                            child: Column(
                              children: [
                                _buildStatRow('Goals', '${stats['goals']}'),
                                _buildStatRow('Assists', '${stats['assists']}'),
                                _buildStatRow(
                                  'Yellow cards',
                                  '${stats['yellow']}',
                                  valueColor: (stats['yellow'] as int) > 0
                                      ? Ui.heatTint
                                      : Ui.ink,
                                ),
                                _buildStatRow(
                                  'Red cards',
                                  '${stats['red']}',
                                  valueColor: (stats['red'] as int) > 0
                                      ? Ui.red
                                      : Ui.ink,
                                ),
                              ],
                            ),
                          ),

                          // --- Positional Breakdown ---
                          const UiGap(h: 22),
                          const UiSectionHeader('Positions'),
                          const UiGap(h: 8),
                          UiPanel(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
                                _buildPositionalRow(
                                  "Attacker",
                                  stats['positionStats']['ATTACKER'],
                                ),
                                const UiGap(h: 14),
                                _buildPositionalRow(
                                  "Midfielder",
                                  stats['positionStats']['MIDFIELDER'],
                                ),
                                const UiGap(h: 14),
                                _buildPositionalRow(
                                  "Defender",
                                  stats['positionStats']['DEFENDER'],
                                ),
                                const UiGap(h: 14),
                                _buildPositionalRow(
                                  "Goalkeeper",
                                  stats['positionStats']['GOALKEEPER'],
                                ),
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

  Widget _buildStatRow(String label, String value, {Color valueColor = Ui.ink}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ui.hairline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Ui.body(size: 13, color: Ui.muted)),
          UiNumber(value, size: 16, color: valueColor),
        ],
      ),
    );
  }

  Widget _buildPositionalRow(String title, Map<String, int> data) {
    int games = data['games'] ?? 0;
    int wins = data['wins'] ?? 0;
    double winRate = games == 0 ? 0.0 : (wins / games) * 100;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
            ),
            Text(
              games == 0
                  ? '0 matches'
                  : '${winRate.toStringAsFixed(0)}% win · $games played',
              style: Ui.body(size: 11, color: Ui.muted),
            ),
          ],
        ),
        const UiGap(h: 6),
        UiProgress(games > 0 ? wins / games : 0),
      ],
    );
  }
}
