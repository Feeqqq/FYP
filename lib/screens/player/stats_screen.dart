import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../data/review_repository.dart';
import '../../models/user_model.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';

class StatsScreen extends StatefulWidget {
  final JomBolaUser user;

  const StatsScreen({super.key, required this.user});

  @override
  _StatsScreenState createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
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

    String playStyle = "ACADEMY PROSPECT";
    if (goals > assists && goals >= 3) {
      playStyle = "LETHAL FINISHER";
    } else if (assists > goals && assists >= 3) {
      playStyle = "MIDFIELD MAESTRO";
    } else if (yellowCards + redCards >= 2) {
      playStyle = "THE ENFORCER";
    } else if (gamesPlayed >= 40) {
      playStyle = "SEASONED VETERAN";
    }

    String tierName = "UNRANKED";
    VoltTagTone tierTone = VoltTagTone.neutral;
    if (gamesPlayed > 0) {
      if (avgRating >= 4.5 && gamesPlayed >= 5) {
        tierName = "ELITE ICON";
        tierTone = VoltTagTone.volt;
      } else if (avgRating >= 4.0) {
        tierName = "PROSPECT";
        tierTone = VoltTagTone.blue;
      } else if (avgRating >= 3.0) {
        tierName = "SOLID SQUADMATE";
        tierTone = VoltTagTone.volt;
      } else {
        tierName = "ROOKIE";
        tierTone = VoltTagTone.red;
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

  @override
  Widget build(BuildContext context) {
    String displayName = widget.user.email.split('@')[0].toUpperCase();
    String initial = displayName.isNotEmpty ? displayName[0] : 'P';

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
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        VoltEyebrow('PLAYER · CAREER'),
                        VoltGap(h: 4),
                        VoltTitle('THE EGO BOARD', size: 34),
                      ],
                    ),
                  ],
                ),
              ),

              Expanded(
                child: FutureBuilder<Map<String, dynamic>>(
                  future: _fetchCareerStats(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Volt.volt),
                      );
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(Volt.pagePad),
                          child: Text(
                            "ERROR LOADING ARCHIVES: ${snapshot.error}",
                            textAlign: TextAlign.center,
                            style: Volt.body(
                              color: Volt.red,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      );
                    }

                    var stats = snapshot.data!;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                          Volt.pagePad, 8, Volt.pagePad, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // --- 1. PLAYER ID HERO CARD ---
                          VoltCard(
                            watermark: initial,
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    VoltTag(
                                      stats['style'],
                                      tone: VoltTagTone.neutral,
                                    ),
                                    VoltTag(
                                      stats['tierName'],
                                      tone: stats['tierTone'] as VoltTagTone,
                                    ),
                                  ],
                                ),
                                const VoltGap(h: 22),
                                VoltAvatar(initial,
                                    size: 56, color: Volt.volt),
                                const VoltGap(h: 14),
                                VoltTitle(displayName, size: 38),
                                const VoltGap(h: 20),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 18, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: Volt.voltDim,
                                    borderRadius:
                                        BorderRadius.circular(Volt.rPill),
                                    border: Border.all(color: Volt.volt),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.verified,
                                        color: Volt.volt,
                                        size: 16,
                                      ),
                                      const VoltGap(w: 8),
                                      Text(
                                        "${stats['games']} MATCHES PLAYED",
                                        style: Volt.body(
                                          size: 11,
                                          color: Volt.volt,
                                          weight: FontWeight.w800,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const VoltGap(h: 16),

                          // --- 2. REPUTATION & WIN RATE ---
                          Row(
                            children: [
                              Expanded(
                                child: VoltPanel(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          VoltNumber(
                                            stats['rating'].toStringAsFixed(1),
                                            size: 40,
                                          ),
                                          const VoltGap(w: 4),
                                          const Icon(
                                            Icons.star_rounded,
                                            color: Volt.volt,
                                            size: 26,
                                          ),
                                        ],
                                      ),
                                      const VoltGap(h: 8),
                                      VoltEyebrow(
                                        "${stats['reviewCount']} REVIEWS",
                                        color: Volt.muted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const VoltGap(w: 12),
                              Expanded(
                                child: VoltPanel(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    children: [
                                      VoltNumber(
                                        "${stats['winRate'].toStringAsFixed(0)}%",
                                        size: 40,
                                        color: Volt.volt,
                                      ),
                                      const VoltGap(h: 8),
                                      const VoltEyebrow(
                                        "WIN RATE",
                                        color: Volt.muted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const VoltGap(h: 12),

                          // --- 3. W / D / L BAR ---
                          VoltPanel(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "${stats['wins']} W",
                                      style: Volt.body(
                                        size: 12,
                                        color: Volt.green,
                                        weight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    Text(
                                      "${stats['draws']} D",
                                      style: Volt.body(
                                        size: 12,
                                        color: Volt.muted,
                                        weight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    Text(
                                      "${stats['losses']} L",
                                      style: Volt.body(
                                        size: 12,
                                        color: Volt.red,
                                        weight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ],
                                ),
                                const VoltGap(h: 10),
                                ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(Volt.rPill),
                                  child: SizedBox(
                                    height: 8,
                                    child: stats['games'] == 0
                                        ? Container(color: Volt.hairlineStrong)
                                        : Row(
                                            children: [
                                              if (stats['wins'] > 0)
                                                Expanded(
                                                  flex: stats['wins'],
                                                  child: Container(
                                                      color: Volt.green),
                                                ),
                                              if (stats['draws'] > 0)
                                                Expanded(
                                                  flex: stats['draws'],
                                                  child: Container(
                                                      color: Volt.muted),
                                                ),
                                              if (stats['losses'] > 0)
                                                Expanded(
                                                  flex: stats['losses'],
                                                  child: Container(
                                                      color: Volt.red),
                                                ),
                                            ],
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const VoltGap(h: 26),

                          // --- 4. POSITIONAL MASTERY ---
                          const VoltSectionHeader("POSITIONAL MASTERY"),
                          const VoltGap(h: 12),
                          VoltPanel(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              children: [
                                _buildPositionalRow(
                                  "ATTACKER",
                                  stats['positionStats']['ATTACKER'],
                                  Volt.heat,
                                ),
                                const VoltGap(h: 18),
                                _buildPositionalRow(
                                  "MIDFIELDER",
                                  stats['positionStats']['MIDFIELDER'],
                                  Volt.volt,
                                ),
                                const VoltGap(h: 18),
                                _buildPositionalRow(
                                  "DEFENDER",
                                  stats['positionStats']['DEFENDER'],
                                  Volt.squadBlue,
                                ),
                                const VoltGap(h: 18),
                                _buildPositionalRow(
                                  "GOALKEEPER",
                                  stats['positionStats']['GOALKEEPER'],
                                  Volt.muted,
                                ),
                              ],
                            ),
                          ),
                          const VoltGap(h: 26),

                          // --- 5. PITCH PERFORMANCE ---
                          const VoltSectionHeader("PITCH PERFORMANCE"),
                          const VoltGap(h: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildGridStat(
                                  "GOALS",
                                  stats['goals'].toString(),
                                  Icons.sports_soccer,
                                  Volt.volt,
                                ),
                              ),
                              const VoltGap(w: 12),
                              Expanded(
                                child: _buildGridStat(
                                  "ASSISTS",
                                  stats['assists'].toString(),
                                  Icons.directions_run,
                                  Volt.squadBlueTint,
                                ),
                              ),
                            ],
                          ),
                          const VoltGap(h: 12),
                          _buildDisciplineStat(stats['yellow'], stats['red']),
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

  Widget _buildPositionalRow(
    String title,
    Map<String, int> data,
    Color themeColor,
  ) {
    int games = data['games'] ?? 0;
    int wins = data['wins'] ?? 0;
    double winRate = games == 0 ? 0.0 : (wins / games) * 100;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: themeColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const VoltGap(w: 8),
                VoltTitle(title, size: 17),
              ],
            ),
            Text(
              "${winRate.toStringAsFixed(0)}% WIN RATE",
              style: Volt.body(
                size: 10.5,
                color: games == 0 ? Volt.muted : themeColor,
                weight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const VoltGap(h: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(Volt.rPill),
          child: SizedBox(
            height: 6,
            child: Stack(
              children: [
                Container(color: Volt.hairlineStrong),
                if (games > 0 && wins > 0)
                  FractionallySizedBox(
                    widthFactor: (wins / games).clamp(0.0, 1.0),
                    child: Container(color: themeColor),
                  ),
              ],
            ),
          ),
        ),
        const VoltGap(h: 5),
        Text(
          "$games MATCHES PLAYED",
          style: Volt.body(
            size: 9.5,
            color: Volt.muted,
            weight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }

  Widget _buildGridStat(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return VoltPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: color, size: 18),
          ),
          const VoltGap(h: 14),
          VoltNumber(value, size: 36, color: Volt.ink),
          const VoltGap(h: 4),
          VoltEyebrow(label, color: Volt.muted),
        ],
      ),
    );
  }

  Widget _buildDisciplineStat(int yellow, int red) {
    return VoltPanel(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Volt.surface2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Volt.hairline),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.style, color: Volt.ink, size: 18),
          ),
          const VoltGap(w: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const VoltEyebrow("DISCIPLINARY RECORD", color: Volt.muted),
                const VoltGap(h: 6),
                Row(
                  children: [
                    VoltNumber(yellow.toString(), size: 28, color: Volt.volt),
                    const VoltGap(w: 6),
                    Text(
                      "YELLOW",
                      style: Volt.body(
                        size: 10.5,
                        color: Volt.muted,
                        weight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const VoltGap(w: 18),
                    VoltNumber(red.toString(), size: 28, color: Volt.red),
                    const VoltGap(w: 6),
                    Text(
                      "RED",
                      style: Volt.body(
                        size: 10.5,
                        color: Volt.muted,
                        weight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
