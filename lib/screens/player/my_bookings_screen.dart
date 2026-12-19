import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/match_repository.dart';
import '../../models/user_model.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';
import '../boarding_pass_screen.dart';
import 'post_match_rating_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  final JomBolaUser user;

  const MyBookingsScreen({super.key, required this.user});

  @override
  _MyBookingsScreenState createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  String _activeTab = "UPCOMING";

  bool _isPastMatch(String dateStr, String timeStr) {
    try {
      List<String> dParts = dateStr.split('/');
      if (dParts.length != 3) return false;
      int day = int.parse(dParts[0]);
      int month = int.parse(dParts[1]);
      int year = int.parse(dParts[2]);
      if (year < 100) year += 2000;

      int hour = 0;
      int min = 0;

      // Handle both "4:30 AM" and "16:30" formats
      String cleanTime = timeStr.toUpperCase().trim();
      bool isPM = cleanTime.contains('PM');
      bool isAM = cleanTime.contains('AM');
      cleanTime = cleanTime.replaceAll('AM', '').replaceAll('PM', '').trim();

      List<String> tParts = cleanTime.split(':');
      if (tParts.length >= 2) {
        hour = int.tryParse(tParts[0].trim()) ?? 0;
        min = int.tryParse(tParts[1].trim()) ?? 0;

        if (isPM && hour != 12) hour += 12;
        if (isAM && hour == 12) hour = 0;
      }

      DateTime matchDate = DateTime(year, month, day, hour, min);
      return DateTime.now().isAfter(matchDate);
    } catch (e) {
      return false;
    }
  }

  Future<void> _launchGPS(BuildContext context, String? mapLink) async {
    if (mapLink == null || mapLink.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "NO GPS LINK AVAILABLE FOR THIS ARENA.",
            style: Volt.body(
                size: 12.5, color: Volt.ink, weight: FontWeight.w800),
          ),
          backgroundColor: Volt.surface2,
        ),
      );
      return;
    }

    final Uri url = Uri.parse(mapLink);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "COULD NOT LAUNCH GPS APP.",
              style: Volt.body(
                  size: 12.5, color: Volt.ink, weight: FontWeight.w800),
            ),
            backgroundColor: Volt.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    Volt.pagePad, 14, Volt.pagePad, 0),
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
                        VoltEyebrow('PLAYER · SCHEDULE'),
                        VoltGap(h: 4),
                        VoltTitle('MY BOOKINGS', size: 36),
                      ],
                    ),
                  ],
                ),
              ),

              // ---- Tab Switcher ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Volt.pagePad, 18, Volt.pagePad, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: VoltChip(
                        "UPCOMING",
                        height: 40,
                        selected: _activeTab == "UPCOMING",
                        onTap: () => setState(() => _activeTab = "UPCOMING"),
                      ),
                    ),
                    const VoltGap(w: 10),
                    Expanded(
                      child: VoltChip(
                        "PAST GAMES",
                        height: 40,
                        selected: _activeTab == "PAST",
                        onTap: () => setState(() => _activeTab = "PAST"),
                      ),
                    ),
                  ],
                ),
              ),

              // ---- Match List ----
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: MatchRepository.watchAll(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          "COMMUNICATION ERROR.",
                          style: Volt.eyebrow(color: Volt.red),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Volt.volt),
                      );
                    }

                    var allMatches = snapshot.data ?? [];

                    List<Map<String, dynamic>> myMatches =
                        allMatches.where((data) {
                      List joined = data['joinedPlayers'] ?? [];
                      return joined.any((p) => p is Map
                          ? p['email'] == widget.user.email
                          : p == widget.user.email);
                    }).toList();

                    List<Map<String, dynamic>> upcoming =
                        myMatches.where((data) {
                      bool isEnded = data['isEnded'] ?? false;
                      bool isPastTime =
                          _isPastMatch(data['date'] ?? '', data['time'] ?? '');
                      return !isEnded && !isPastTime;
                    }).toList();

                    List<Map<String, dynamic>> past = myMatches.where((data) {
                      bool isEnded = data['isEnded'] ?? false;
                      bool isPastTime =
                          _isPastMatch(data['date'] ?? '', data['time'] ?? '');
                      return isEnded || isPastTime;
                    }).toList();

                    List<Map<String, dynamic>> displayList =
                        _activeTab == "UPCOMING" ? upcoming : past;

                    if (displayList.isEmpty) {
                      return _buildEmptyState(_activeTab);
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                          Volt.pagePad, 4, Volt.pagePad, 24),
                      itemCount: displayList.length,
                      itemBuilder: (context, index) {
                        var matchData = displayList[index];
                        String matchId = matchData['id'].toString();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _buildBookingCard(
                            matchData,
                            matchId,
                            _activeTab == "PAST",
                          ),
                        );
                      },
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

  Widget _buildBookingCard(
    Map<String, dynamic> matchData,
    String matchId,
    bool isPast,
  ) {
    List joined = matchData['joinedPlayers'] ?? [];
    var myData = joined.firstWhere(
      (p) => p is Map && p['email'] == widget.user.email,
      orElse: () => null,
    );

    String myTeam = myData != null ? (myData['team'] ?? "UNKNOWN") : "UNKNOWN";
    String myPosition =
        myData != null ? (myData['position'] ?? "ANY") : "ANY";

    bool isMatchEnded = matchData['isEnded'] ?? false;
    String winner = matchData['winner'] ?? "DRAW";
    int blueScore = matchData['blueScore'] ?? 0;
    int orangeScore = matchData['orangeScore'] ?? 0;

    bool iWon = winner == myTeam;
    bool isDraw = winner == "DRAW" && isMatchEnded;
    bool iLost = !iWon && !isDraw;

    List ratedBy = matchData['ratedByEmails'] ?? [];
    bool hasRatedAlready = ratedBy.contains(widget.user.email);

    String btnText;
    VoltButtonVariant btnVariant;
    bool showArrow;

    if (!isPast) {
      btnText = "VIEW MATCH QR";
      btnVariant = VoltButtonVariant.primary;
      showArrow = true;
    } else if (hasRatedAlready) {
      btnText = "SQUAD RATED";
      btnVariant = VoltButtonVariant.dark;
      showArrow = false;
    } else {
      btnText = "RATE SQUAD";
      btnVariant = VoltButtonVariant.primary;
      showArrow = true;
    }

    final isBlue = myTeam.contains("BLUE");
    final outcomeLabel = iWon
        ? "VICTORY"
        : isDraw
            ? "DRAW"
            : iLost
                ? "DEFEAT"
                : "PENDING";
    final outcomeTone = iWon
        ? VoltTagTone.volt
        : isDraw
            ? VoltTagTone.neutral
            : iLost
                ? VoltTagTone.red
                : VoltTagTone.orange;

    return VoltCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              VoltEyebrow(
                (matchData['date'] ?? "TBA").toString(),
                color: isPast ? Volt.muted : Volt.volt,
              ),
              if (isPast && isMatchEnded)
                Row(
                  children: [
                    VoltTag(outcomeLabel, tone: outcomeTone),
                    const VoltGap(w: 8),
                    VoltNumber("$blueScore - $orangeScore", size: 26),
                  ],
                )
              else
                VoltTag(
                  (matchData['time'] ?? "TBA").toString(),
                  tone: isPast ? VoltTagTone.neutral : VoltTagTone.volt,
                ),
            ],
          ),
          const VoltGap(h: 12),
          VoltTitle((matchData['fieldName'] ?? "ARENA").toString(), size: 26),
          if (!isPast) ...[
            const VoltGap(h: 10),
            GestureDetector(
              onTap: () => _launchGPS(context, matchData['mapLink']),
              child: const VoltTag("GET DIRECTIONS", tone: VoltTagTone.blue),
            ),
          ],
          const VoltGap(h: 14),
          VoltPanel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const VoltEyebrow("YOUR ASSIGNMENT", color: Volt.muted),
                    const VoltGap(h: 4),
                    VoltTitle(
                      myTeam,
                      size: 18,
                      color: isBlue ? Volt.squadBlueTint : Volt.squadOrangeTint,
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const VoltEyebrow("POSITION", color: Volt.muted),
                    const VoltGap(h: 4),
                    VoltTitle(myPosition, size: 18, color: Volt.ink),
                  ],
                ),
              ],
            ),
          ),
          const VoltGap(h: 14),
          VoltButton(
            btnText,
            variant: btnVariant,
            arrow: showArrow,
            height: 48,
            onTap: () {
              if (!isPast) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BoardingPassScreen(
                      matchId: matchId,
                      matchData: matchData,
                      user: widget.user,
                    ),
                  ),
                );
              } else if (hasRatedAlready) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      "YOU ALREADY RATED THIS SQUAD.",
                      style: Volt.body(
                          size: 12.5,
                          color: Volt.ink,
                          weight: FontWeight.w800),
                    ),
                    backgroundColor: Volt.surface2,
                  ),
                );
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PostMatchRatingScreen(
                      matchId: matchId,
                      currentUser: widget.user,
                      joinedPlayers: joined,
                      currentUserTeam: myTeam,
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String tab) {
    bool isPast = tab == "PAST";
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Volt.pagePad),
        child: VoltPanel(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isPast ? Icons.history : Icons.calendar_today_outlined,
                size: 48,
                color: Volt.muted,
              ),
              const VoltGap(h: 14),
              VoltTitle(
                isPast ? "NO ARCHIVES." : "SCHEDULE CLEAR.",
                size: 24,
              ),
              const VoltGap(h: 6),
              Text(
                isPast
                    ? "You haven't finished any games yet."
                    : "Head to the feed to join a squad.",
                textAlign: TextAlign.center,
                style: Volt.body(size: 12.5, color: Volt.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
