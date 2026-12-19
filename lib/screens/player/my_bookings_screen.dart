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
  int _streamKey = 0;

  String _cap(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  String _teamLabel(String team) {
    if (team.toUpperCase().contains('ORANGE')) return 'Squad Orange';
    if (team.toUpperCase().contains('BLUE')) return 'Squad Blue';
    return _cap(team);
  }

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
            "No GPS link available for this arena.",
            style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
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
              "Could not launch GPS app.",
              style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
            ),
            backgroundColor: Ui.red,
          ),
        );
      }
    }
  }

  Widget _buildSkeletonList() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 4, Ui.pagePad, 24),
      itemCount: 3,
      separatorBuilder: (_, _) => const UiGap(h: 12),
      itemBuilder: (_, _) => const UiPanel(
        padding: EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UiSkeleton(width: 90, height: 10, radius: 4),
            UiGap(h: 10),
            UiSkeleton(width: 180, height: 18, radius: 6),
            UiGap(h: 12),
            UiSkeleton(height: 12, radius: 4),
            UiGap(h: 14),
            UiSkeleton(height: 40, radius: 8),
          ],
        ),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Header ----
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(Ui.pagePad, 10, Ui.pagePad, 0),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      size: 32,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 10),
                    const Expanded(
                      child: UiTitle('My bookings', size: 24),
                    ),
                  ],
                ),
              ),

              // ---- Tab Switcher ----
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(Ui.pagePad, 14, Ui.pagePad, 16),
                child: UiSegmented<String>(
                  options: const ['UPCOMING', 'PAST'],
                  value: _activeTab,
                  labelOf: (v) => v == 'UPCOMING' ? 'Upcoming' : 'Past games',
                  onChanged: (val) => setState(() => _activeTab = val),
                ),
              ),

              // ---- Match List ----
              Expanded(
                child: KeyedSubtree(
                  key: ValueKey(_streamKey),
                  child: StreamBuilder<List<Map<String, dynamic>>>(
                    stream: MatchRepository.watchAll(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: Ui.pagePad),
                          child: Column(
                            children: [
                              UiErrorBanner(
                                message: "Couldn't load bookings",
                                detail: 'Check your connection and try again.',
                                onRetry: () => setState(() => _streamKey++),
                              ),
                            ],
                          ),
                        );
                      }
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildSkeletonList();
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

                      List<Map<String, dynamic>> past =
                          myMatches.where((data) {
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
                            Ui.pagePad, 0, Ui.pagePad, 20),
                        itemCount: displayList.length,
                        itemBuilder: (context, index) {
                          var matchData = displayList[index];
                          String matchId = matchData['id'].toString();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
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

    if (!isPast) {
      btnText = "View ticket";
      btnVariant = UiButtonVariant.primary;
    } else if (hasRatedAlready) {
      btnText = "Squad rated";
      btnVariant = UiButtonVariant.dark;
    } else {
      btnText = "Rate squad";
      btnVariant = UiButtonVariant.ghost;
    }

    final isBlue = myTeam.toUpperCase().contains("BLUE");
    final outcomeLabel = iWon
        ? "Won"
        : isDraw
            ? "Draw"
            : iLost
                ? "Lost"
                : "Pending";
    final outcomeTone = iWon
        ? UiTagTone.volt
        : isDraw
            ? UiTagTone.neutral
            : iLost
                ? UiTagTone.red
                : UiTagTone.orange;

    return UiCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              UiEyebrow(
                '${matchData['date'] ?? "TBA"} · ${matchData['time'] ?? "TBA"}',
              ),
              if (isPast && isMatchEnded)
                Row(
                  children: [
                    UiTag(outcomeLabel, tone: outcomeTone),
                    const UiGap(w: 8),
                    UiNumber("$blueScore - $orangeScore", size: 16),
                  ],
                )
              else
                UiTag(
                  isPast ? 'Ended' : 'Booked',
                  tone: isPast ? UiTagTone.neutral : UiTagTone.volt,
                ),
            ],
          ),
          const UiGap(h: 8),
          UiTitle((matchData['fieldName'] ?? "Arena").toString(), size: 18),
          const UiGap(h: 8),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: Ui.hairline),
                bottom: BorderSide(color: Ui.hairline),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_teamLabel(myTeam)} · ${_cap(myPosition)}',
                  style: Ui.body(
                    size: 12,
                    color: isBlue ? Ui.squadBlueTint : Ui.squadOrangeTint,
                    weight: FontWeight.w500,
                  ),
                ),
                if (!isPast)
                  GestureDetector(
                    onTap: () => _launchGPS(context, matchData['mapLink']),
                    child: Text(
                      'Directions',
                      style: Ui.body(
                        size: 12,
                        color: Ui.squadBlueTint,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const UiGap(h: 12),
          UiButton(
            btnText,
            variant: btnVariant,
            height: 44,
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
                      "You already rated this squad.",
                      style: Ui.body(
                          size: 13, color: Ui.ink, weight: FontWeight.w500),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Ui.pagePad, vertical: 8),
      child: UiEmptyState(
        title: isPast ? "No past games yet" : "No upcoming bookings",
        message: isPast
            ? "Finished matches and squad ratings will appear here."
            : "Browse the feed to join an open match.",
      ),
    );
  }
}
