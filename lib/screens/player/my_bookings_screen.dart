import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/match_repository.dart';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';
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
            style: Ui.body(
                size: 12.5, color: Ui.ink, weight: FontWeight.w800),
          ),
          backgroundColor: Ui.surface2,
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
              style: Ui.body(
                  size: 12.5, color: Ui.ink, weight: FontWeight.w800),
            ),
            backgroundColor: Ui.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Header ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Ui.pagePad, 14, Ui.pagePad, 0),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UiEyebrow('PLAYER · SCHEDULE'),
                        UiGap(h: 4),
                        UiTitle('MY BOOKINGS', size: 36),
                      ],
                    ),
                  ],
                ),
              ),

              // ---- Tab Switcher ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Ui.pagePad, 18, Ui.pagePad, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: UiChip(
                        "UPCOMING",
                        height: 40,
                        selected: _activeTab == "UPCOMING",
                        onTap: () => setState(() => _activeTab = "UPCOMING"),
                      ),
                    ),
                    const UiGap(w: 10),
                    Expanded(
                      child: UiChip(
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
                          style: Ui.eyebrow(color: Ui.red),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Ui.volt),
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
                          Ui.pagePad, 4, Ui.pagePad, 24),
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
    UiButtonVariant btnVariant;
    bool showArrow;

    if (!isPast) {
      btnText = "VIEW MATCH QR";
      btnVariant = UiButtonVariant.primary;
      showArrow = true;
    } else if (hasRatedAlready) {
      btnText = "SQUAD RATED";
      btnVariant = UiButtonVariant.dark;
      showArrow = false;
    } else {
      btnText = "RATE SQUAD";
      btnVariant = UiButtonVariant.primary;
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
        ? UiTagTone.volt
        : isDraw
            ? UiTagTone.neutral
            : iLost
                ? UiTagTone.red
                : UiTagTone.orange;

    return UiCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              UiEyebrow(
                (matchData['date'] ?? "TBA").toString(),
                color: isPast ? Ui.muted : Ui.volt,
              ),
              if (isPast && isMatchEnded)
                Row(
                  children: [
                    UiTag(outcomeLabel, tone: outcomeTone),
                    const UiGap(w: 8),
                    UiNumber("$blueScore - $orangeScore", size: 26),
                  ],
                )
              else
                UiTag(
                  (matchData['time'] ?? "TBA").toString(),
                  tone: isPast ? UiTagTone.neutral : UiTagTone.volt,
                ),
            ],
          ),
          const UiGap(h: 12),
          UiTitle((matchData['fieldName'] ?? "ARENA").toString(), size: 26),
          if (!isPast) ...[
            const UiGap(h: 10),
            GestureDetector(
              onTap: () => _launchGPS(context, matchData['mapLink']),
              child: const UiTag("GET DIRECTIONS", tone: UiTagTone.blue),
            ),
          ],
          const UiGap(h: 14),
          UiPanel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const UiEyebrow("YOUR ASSIGNMENT", color: Ui.muted),
                    const UiGap(h: 4),
                    UiTitle(
                      myTeam,
                      size: 18,
                      color: isBlue ? Ui.squadBlueTint : Ui.squadOrangeTint,
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const UiEyebrow("POSITION", color: Ui.muted),
                    const UiGap(h: 4),
                    UiTitle(myPosition, size: 18, color: Ui.ink),
                  ],
                ),
              ],
            ),
          ),
          const UiGap(h: 14),
          UiButton(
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
                      style: Ui.body(
                          size: 12.5,
                          color: Ui.ink,
                          weight: FontWeight.w800),
                    ),
                    backgroundColor: Ui.surface2,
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
        padding: const EdgeInsets.all(Ui.pagePad),
        child: UiPanel(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isPast ? Icons.history : Icons.calendar_today_outlined,
                size: 48,
                color: Ui.muted,
              ),
              const UiGap(h: 14),
              UiTitle(
                isPast ? "NO ARCHIVES." : "SCHEDULE CLEAR.",
                size: 24,
              ),
              const UiGap(h: 6),
              Text(
                isPast
                    ? "You haven't finished any games yet."
                    : "Head to the feed to join a squad.",
                textAlign: TextAlign.center,
                style: Ui.body(size: 12.5, color: Ui.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
