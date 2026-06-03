import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';

class StatsScreen extends StatefulWidget {
  final JomBolaUser user;

  const StatsScreen({super.key, required this.user});

  @override
  _StatsScreenState createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  
  // 🔥 THE UNIFIED AGGREGATION ENGINE 🔥
  Future<Map<String, dynamic>> _fetchCareerStats() async {
    int goals = 0;
    int assists = 0;
    int gamesPlayed = 0;
    int yellowCards = 0;
    int redCards = 0;
    int wins = 0;
    int losses = 0;
    int draws = 0;

    // 🔥 NEW: POSITIONAL TRACKING TRACKER
    Map<String, Map<String, int>> posStats = {
      'ATTACKER': {'games': 0, 'wins': 0},
      'MIDFIELDER': {'games': 0, 'wins': 0},
      'DEFENDER': {'games': 0, 'wins': 0},
      'GOALKEEPER': {'games': 0, 'wins': 0},
    };

    // 1. SWEEP THE MATCHES
    QuerySnapshot matchSnap = await FirebaseFirestore.instance.collection('matches').where('isEnded', isEqualTo: true).get();
    
    for (var doc in matchSnap.docs) {
      var data = doc.data() as Map<String, dynamic>;
      List joined = data['joinedPlayers'] ?? [];
      
      var myRecord = joined.firstWhere((p) => p is Map && p['email'] == widget.user.email, orElse: () => null);
      
      if (myRecord != null) {
        gamesPlayed++;
        String myTeam = myRecord['team'];
        String winner = data['winner'] ?? "DRAW";
        
        // 🔥 EXTRACT MY POSITION
        String myPosition = (myRecord['position'] ?? 'UNKNOWN').toString().toUpperCase();

        bool isWin = winner == myTeam;

        // Calculate W/L/D
        if (winner == "DRAW") {
          draws++;
        } else if (isWin) {
          wins++;
        } else {
          losses++;
        }

        // 🔥 LOG POSITIONAL DATA
        if (posStats.containsKey(myPosition)) {
          posStats[myPosition]!['games'] = posStats[myPosition]!['games']! + 1;
          if (isWin) {
            posStats[myPosition]!['wins'] = posStats[myPosition]!['wins']! + 1;
          }
        }

        // Calculate Goals/Assists/Cards
        if (data.containsKey('matchStats') && data['matchStats'][widget.user.email] != null) {
          var myStats = data['matchStats'][widget.user.email];
          goals += (myStats['goals'] ?? 0) as int;
          assists += (myStats['assists'] ?? 0) as int;
          yellowCards += (myStats['yellow'] ?? 0) as int;
          redCards += (myStats['red'] ?? 0) as int;
        }
      }
    }

    double winRate = gamesPlayed == 0 ? 0.0 : (wins / gamesPlayed) * 100;

    // 2. SWEEP THE REVIEWS
    QuerySnapshot reviewSnap = await FirebaseFirestore.instance.collection('reviews').where('targetEmail', isEqualTo: widget.user.email).get();

    double totalStars = 0;
    int reviewCount = reviewSnap.docs.length;

    for (var doc in reviewSnap.docs) {
      var data = doc.data() as Map<String, dynamic>;
      totalStars += (data['stars'] ?? 0) as int;
    }

    double avgRating = reviewCount > 0 ? (totalStars / reviewCount) : 0.0;

    // 3. THE ALGORITHMS
    String playStyle = "ACADEMY PROSPECT";
    if (goals > assists && goals >= 3) playStyle = "LETHAL FINISHER";
    else if (assists > goals && assists >= 3) playStyle = "MIDFIELD MAESTRO";
    else if (yellowCards + redCards >= 2) playStyle = "THE ENFORCER";
    else if (gamesPlayed >= 40) playStyle = "SEASONED VETERAN";

    String tierName = "UNRANKED";
    Color tierColor = Colors.black38;
    if (gamesPlayed > 0) {
      if (avgRating >= 4.5 && gamesPlayed >= 5) { tierName = "ELITE ICON"; tierColor = const Color(0xFFFFD700); }
      else if (avgRating >= 4.0) { tierName = "PROSPECT"; tierColor = const Color(0xFF4169E1); }
      else if (avgRating >= 3.0) { tierName = "SOLID SQUADMATE"; tierColor = const Color(0xFF39B54A); }
      else { tierName = "ROOKIE"; tierColor = Colors.redAccent; }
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
      'tierColor': tierColor,
      'positionStats': posStats, // 🔥 PASSING THE POSITIONAL DATA TO UI
    };
  }

  @override
  Widget build(BuildContext context) {
    String displayName = widget.user.email.split('@')[0].toUpperCase();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("MY STATISTICS", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4.0), child: Container(color: const Color(0xFF39B54A), height: 4.0)),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _fetchCareerStats(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.black));
          }
          if (snapshot.hasError) {
            return Center(child: Text("ERROR LOADING ARCHIVES: ${snapshot.error}", style: const TextStyle(fontWeight: FontWeight.w900)));
          }

          var stats = snapshot.data!;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("THE\nEGO BOARD.", style: TextStyle(fontSize: 50, fontWeight: FontWeight.w900, letterSpacing: -3, height: 0.85, color: Colors.black)),
                const SizedBox(height: 32),

                // --- 1. THE OFFICIAL PLAYER ID CARD ---
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    border: Border.all(color: Colors.black, width: 4),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [BoxShadow(color: Color(0xFF39B54A), offset: Offset(8, 8))], 
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(12)),
                            child: Text(stats['style'], style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFFFFD700), letterSpacing: 1)),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(color: stats['tierColor'], borderRadius: BorderRadius.circular(12)),
                            child: Text(stats['tierName'], style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: stats['tierName'] == 'UNRANKED' ? Colors.white : Colors.black, letterSpacing: 1)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(displayName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 40, letterSpacing: -1, color: Colors.white)),
                      const SizedBox(height: 32),
                      
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF39B54A), 
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.black, width: 3),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.verified, color: Colors.black, size: 24),
                            const SizedBox(width: 12),
                            Text("${stats['games']} MATCHES PLAYED", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black)),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 40),

                // --- 2. REPUTATION & WIN RATE ---
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(stats['rating'].toStringAsFixed(1), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -2, height: 1.0)),
                                const Icon(Icons.star, color: Color(0xFFFFD700), size: 24),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text("${stats['reviewCount']} REVIEWS", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black54, letterSpacing: 1)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]),
                        child: Column(
                          children: [
                            Text("${stats['winRate'].toStringAsFixed(0)}%", style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -2, height: 1.0, color: Color(0xFF4169E1))),
                            const SizedBox(height: 8),
                            const Text("WIN RATE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black54, letterSpacing: 1)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // --- 3. THE OVERALL WIN/LOSS PROGRESS BAR ---
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("${stats['wins']} W", style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF39B54A))),
                          Text("${stats['draws']} D", style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.grey)),
                          Text("${stats['losses']} L", style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.redAccent)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        height: 20,
                        width: double.infinity,
                        decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.black, width: 2)),
                        child: Row(
                          children: [
                            if (stats['games'] > 0 && stats['wins'] > 0)
                              Expanded(flex: stats['wins'], child: Container(decoration: BoxDecoration(color: const Color(0xFF39B54A), borderRadius: BorderRadius.circular(8)))),
                            if (stats['games'] > 0 && stats['draws'] > 0)
                              Expanded(flex: stats['draws'], child: Container(color: Colors.grey)),
                            if (stats['games'] > 0 && stats['losses'] > 0)
                              Expanded(flex: stats['losses'], child: const SizedBox()),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 40),

                // --- 4. NEW: POSITIONAL MASTERY ---
                const Text("POSITIONAL MASTERY", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.black54, letterSpacing: 1)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]),
                  child: Column(
                    children: [
                      _buildPositionalRow("ATTACKER", stats['positionStats']['ATTACKER'], const Color(0xFFFF6B00)),
                      const SizedBox(height: 20),
                      _buildPositionalRow("MIDFIELDER", stats['positionStats']['MIDFIELDER'], const Color(0xFF39B54A)),
                      const SizedBox(height: 20),
                      _buildPositionalRow("DEFENDER", stats['positionStats']['DEFENDER'], const Color(0xFF4169E1)),
                      const SizedBox(height: 20),
                      _buildPositionalRow("GOALKEEPER", stats['positionStats']['GOALKEEPER'], Colors.black87),
                    ],
                  ),
                ),
                const SizedBox(height: 40),

                // --- 5. PITCH PERFORMANCE ---
                const Text("PITCH PERFORMANCE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.black54)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildGridStat("GOALS", stats['goals'].toString(), Icons.sports_soccer, const Color(0xFF39B54A))),
                    const SizedBox(width: 16),
                    Expanded(child: _buildGridStat("ASSISTS", stats['assists'].toString(), Icons.directions_run, const Color(0xFF4169E1))),
                  ],
                ),
                const SizedBox(height: 16),
                _buildDisciplineStat(stats['yellow'], stats['red']),
                
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  // 🔥 NEW WIDGET FOR POSITIONAL STATS
  Widget _buildPositionalRow(String title, Map<String, int> data, Color themeColor) {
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
                Container(width: 12, height: 12, decoration: BoxDecoration(color: themeColor, shape: BoxShape.circle, border: Border.all(color: Colors.black, width: 2))),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.black)),
              ],
            ),
            Text("${winRate.toStringAsFixed(0)}% WIN RATE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: games == 0 ? Colors.black38 : themeColor)),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 12,
          width: double.infinity,
          decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.black, width: 2)),
          child: Row(
            children: [
              if (games > 0 && wins > 0)
                Expanded(flex: wins, child: Container(decoration: BoxDecoration(color: themeColor, borderRadius: BorderRadius.circular(4)))),
              if (games > 0 && (games - wins) > 0)
                Expanded(flex: (games - wins), child: const SizedBox()),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text("$games MATCHES PLAYED", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black38)),
      ],
    );
  }

  Widget _buildGridStat(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 12),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 32, letterSpacing: -1, height: 1.0)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black54, letterSpacing: 1)),
        ],
      ),
    );
  }

  Widget _buildDisciplineStat(int yellow, int red) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.style, color: Colors.black, size: 24),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(yellow.toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Color(0xFFFFD700), height: 1.0)),
              const Text(" YELLOW   ", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54)),
              Text(red.toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Color(0xFFFF3B30), height: 1.0)),
              const Text(" RED", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54)),
            ],
          ),
          const SizedBox(height: 4),
          const Text("DISCIPLINARY RECORD", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black54)),
        ],
      ),
    );
  }
}