import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';
import 'post_match_rating_screen.dart';
import '../boarding_pass_screen.dart';
import 'package:url_launcher/url_launcher.dart';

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

        // Convert to 24-hour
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
        const SnackBar(
            content: Text("NO GPS LINK AVAILABLE FOR THIS ARENA."),
            backgroundColor: Colors.black),
      );
      return;
    }

    final Uri url = Uri.parse(mapLink);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("COULD NOT LAUNCH GPS APP."),
            backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text(
          "MY BOOKINGS",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: -1,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4.0),
          child: Container(color: const Color(0xFF39B54A), height: 4.0),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              border:
                  Border(bottom: BorderSide(color: Colors.black, width: 4)),
            ),
            child: const Text(
              "YOUR\nBATTLES.",
              style: TextStyle(
                fontSize: 50,
                fontWeight: FontWeight.w900,
                letterSpacing: -3,
                height: 0.85,
                color: Colors.black,
              ),
            ),
          ),

          // Tab Switcher
          Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black, width: 4),
                borderRadius: BorderRadius.circular(12),
                color: Colors.white,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _activeTab = "UPCOMING"),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: _activeTab == "UPCOMING"
                              ? Colors.black
                              : Colors.transparent,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(8),
                            bottomLeft: Radius.circular(8),
                          ),
                          border: Border(
                            right: BorderSide(
                              color: Colors.black,
                              width: _activeTab == "UPCOMING" ? 4 : 2,
                            ),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          "UPCOMING",
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: _activeTab == "UPCOMING"
                                ? Colors.white
                                : Colors.black38,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _activeTab = "PAST"),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: _activeTab == "PAST"
                              ? Colors.black
                              : Colors.transparent,
                          borderRadius: const BorderRadius.only(
                            topRight: Radius.circular(8),
                            bottomRight: Radius.circular(8),
                          ),
                          border: Border(
                            left: BorderSide(
                              color: Colors.black,
                              width: _activeTab == "PAST" ? 4 : 2,
                            ),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          "PAST GAMES",
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: _activeTab == "PAST"
                                ? Colors.white
                                : Colors.black38,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Match List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('matches')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text("COMMUNICATION ERROR."));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.black),
                  );
                }

                var allMatches = snapshot.data?.docs ?? [];

                List<DocumentSnapshot> myMatches = allMatches.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  List joined = data['joinedPlayers'] ?? [];
                  return joined.any((p) =>
                      p is Map
                          ? p['email'] == widget.user.email
                          : p == widget.user.email);
                }).toList();



// 🔥 THE NEW UPGRADED FILTER LOGIC
                List<DocumentSnapshot> upcoming = myMatches.where((m) {
                  var data = m.data() as Map<String, dynamic>;
                  bool isEnded = data['isEnded'] ?? false;
                  bool isPastTime = _isPastMatch(data['date'] ?? '', data['time'] ?? '');
                  
                  // It is upcoming ONLY if staff hasn't ended it AND the clock hasn't passed it
                  return !isEnded && !isPastTime; 
                }).toList();

                List<DocumentSnapshot> past = myMatches.where((m) {
                  var data = m.data() as Map<String, dynamic>;
                  bool isEnded = data['isEnded'] ?? false;
                  bool isPastTime = _isPastMatch(data['date'] ?? '', data['time'] ?? '');
                  
                  // If staff ended it early, OR the clock ran out naturally, it's history.
                  return isEnded || isPastTime; 
                }).toList();

                List<DocumentSnapshot> displayList = _activeTab == "UPCOMING" ? upcoming : past;

                if (displayList.isEmpty) return _buildEmptyState(_activeTab);

                return ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  itemCount: displayList.length,
                  itemBuilder: (context, index) {
                    var matchData =
                        displayList[index].data() as Map<String, dynamic>;
                    String matchId = displayList[index].id;
                    return _buildBookingCard(
                        matchData, matchId, _activeTab == "PAST");
                  },
                );
              },
            ),
          ),
        ],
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

    Color cardAccent = isPast ? Colors.black45 : const Color(0xFF39B54A);
    List ratedBy = matchData['ratedByEmails'] ?? [];
    bool hasRatedAlready = ratedBy.contains(widget.user.email);

    Color btnColor;
    Color txtColor;
    String btnText;
    IconData btnIcon;

    if (!isPast) {
      btnColor = Colors.black;
      txtColor = Colors.white;
      btnText = "VIEW MATCH QR";
      btnIcon = Icons.qr_code;
    } else if (hasRatedAlready) {
      btnColor = const Color(0xFFE0E0E0);
      txtColor = Colors.black38;
      btnText = "SQUAD RATED";
      btnIcon = Icons.check_circle;
    } else {
      btnColor = const Color(0xFFFFD700);
      txtColor = Colors.black;
      btnText = "RATE SQUAD";
      btnIcon = Icons.star;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black, width: 4),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black, offset: Offset(6, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // VICTORY / STALEMATE / DEFEAT ribbon
          if (isPast && isMatchEnded)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: iWon
                    ? const Color(0xFF39B54A)
                    : isDraw
                        ? Colors.grey
                        : iLost
                            ? Colors.redAccent
                            : Colors.black26,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
                border: const Border(
                  bottom: BorderSide(color: Colors.black, width: 3),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                iWon
                    ? "VICTORY"
                    : isDraw
                        ? "DRAW"
                        : iLost
                            ? "DEFEAT"
                            : "PENDING",
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  fontSize: 12,
                  letterSpacing: 2,
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      matchData['date'] ?? "TBA",
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: cardAccent,
                        fontSize: 14,
                      ),
                    ),
                    // Score if ended, time badge if upcoming
                    isMatchEnded
                        ? Text(
                            "$blueScore - $orangeScore",
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 24,
                              letterSpacing: -1,
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              matchData['time'] ?? "TBA",
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                  ],
                ),
                const SizedBox(height: 12),

                Text(
                  (matchData['fieldName'] ?? "ARENA").toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 24,
                    letterSpacing: -1,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 12),

                // GPS Pill (upcoming only)
                if (!isPast)
                  GestureDetector(
                    onTap: () =>
                        _launchGPS(context, matchData['mapLink']),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.black, width: 2),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0xFF4169E1),
                              offset: Offset(2, 2))
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.near_me, color: Colors.black, size: 14),
                          SizedBox(width: 6),
                          Text(
                            "GET DIRECTIONS",
                            style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w900,
                                fontSize: 10,
                                letterSpacing: 0.5),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 16),

                // Assignment box
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F4F0),
                    border: Border.all(color: Colors.black, width: 2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "YOUR ASSIGNMENT",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                              color: Colors.black54,
                            ),
                          ),
                          Text(
                            myTeam,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: myTeam.contains("BLUE")
                                  ? const Color(0xFF4169E1)
                                  : const Color(0xFFFF6B00),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            "POSITION",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                              color: Colors.black54,
                            ),
                          ),
                          Text(
                            myPosition,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // CTA Button
          GestureDetector(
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
                  const SnackBar(
                    content: Text("YOU ALREADY RATED THIS SQUAD."),
                    backgroundColor: Colors.black,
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
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: btnColor,
                border: const Border(
                  top: BorderSide(color: Colors.black, width: 4),
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(btnIcon, color: txtColor, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    btnText,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      color: txtColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String tab) {
    bool isPast = tab == "PAST";
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isPast ? Icons.history : Icons.calendar_today,
            size: 80,
            color: Colors.black12,
          ),
          const SizedBox(height: 16),
          Text(
            isPast ? "NO ARCHIVES." : "SCHEDULE CLEAR.",
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 24,
              color: Colors.black26,
              letterSpacing: -1,
            ),
          ),
          Text(
            isPast
                ? "You haven't finished any games yet."
                : "Head to the feed to join a squad.",
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.black26,
            ),
          ),
        ],
      ),
    );
  }
}