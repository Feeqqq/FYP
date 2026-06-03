import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:convert';

class MatchTrackerScreen extends StatefulWidget {
  final String matchId;
  final String matchTitle;

  const MatchTrackerScreen({super.key, required this.matchId, required this.matchTitle});

  @override
  _MatchTrackerScreenState createState() => _MatchTrackerScreenState();
}

class _MatchTrackerScreenState extends State<MatchTrackerScreen> {
  String _activeTab = "CHECK-IN"; 
  String _searchQuery = ""; 
  
  Map<String, Map<String, int>> _liveStats = {};
  bool _isSavingStats = false;

  Future<void> _toggleCheckIn(String email, bool isCurrentlyCheckedIn) async {
    try {
      if (isCurrentlyCheckedIn) {
        await FirebaseFirestore.instance.collection('matches').doc(widget.matchId).update({
          'checkedInEmails': FieldValue.arrayRemove([email])
        });
      } else {
        await FirebaseFirestore.instance.collection('matches').doc(widget.matchId).update({
          'checkedInEmails': FieldValue.arrayUnion([email])
        });
      }
    } catch (e) {
      debugPrint("Check-in Error: $e");
    }
  }

  void _updateStat(String email, String statType, int change) {
    setState(() {
      if (!_liveStats.containsKey(email)) {
        _liveStats[email] = {'goals': 0, 'assists': 0, 'yellow': 0, 'red': 0};
      }
      int currentVal = _liveStats[email]![statType] ?? 0;
      int newVal = currentVal + change;
      if (newVal < 0) newVal = 0; 
      _liveStats[email]![statType] = newVal;
    });
  }

  // 🔥 THE AUTOMATED FINALIZE LOGIC
  // We pass the calculated scores directly into the save function so the math is perfect!
  Future<void> _saveStatsToDatabase(int finalBlueScore, int finalOrangeScore) async {
    setState(() => _isSavingStats = true);
    try {
      String winner = "DRAW";
      if (finalBlueScore > finalOrangeScore) winner = "SQUAD BLUE";
      if (finalOrangeScore > finalBlueScore) winner = "SQUAD ORANGE";

      await FirebaseFirestore.instance.collection('matches').doc(widget.matchId).set({
        'matchStats': _liveStats,
        'blueScore': finalBlueScore,     // Locks in the automated math
        'orangeScore': finalOrangeScore, // Locks in the automated math
        'winner': winner,
        'isEnded': true, // Locks the match globally
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("MATCH FINALIZED. RESULTS DEPLOYED.", style: TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Color(0xFF39B54A))
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isSavingStats = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("GROUND CONTROL", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4.0), child: Container(color: const Color(0xFFFF6B00), height: 4.0)),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('matches').doc(widget.matchId).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));

          var match = snapshot.data!.data() as Map<String, dynamic>;
          List joined = match['joinedPlayers'] ?? [];
          List checkedIn = match['checkedInEmails'] ?? []; 
          bool isEnded = match['isEnded'] ?? false;
          
          if (_liveStats.isEmpty && match.containsKey('matchStats')) {
            Map<String, dynamic> dbStats = match['matchStats'];
            dbStats.forEach((email, stats) {
              _liveStats[email] = {
                'goals': stats['goals'] ?? 0,
                'assists': stats['assists'] ?? 0,
                'yellow': stats['yellow'] ?? 0,
                'red': stats['red'] ?? 0,
              };
            });
          }
          
          int totalPlayers = joined.length;
          int arrivedPlayers = checkedIn.length;

          List filteredPlayers = joined.where((p) {
            String name = (p is Map ? (p['name'] ?? p['email']) : p.toString()).toUpperCase();
            return name.contains(_searchQuery.toUpperCase());
          }).toList();

          List squadBlue = filteredPlayers.where((p) => p is Map && p['team'] != 'SQUAD ORANGE').toList();
          List squadOrange = filteredPlayers.where((p) => p is Map && p['team'] == 'SQUAD ORANGE').toList();

          // 🔥 THE "SINGLE SOURCE OF TRUTH" MATH ENGINE
          // It instantly loops through the live stats and adds up the goals for each team.
          int currentBlueScore = 0;
          for (var p in squadBlue) {
            String email = p is Map ? (p['email'] ?? '') : p.toString();
            currentBlueScore += _liveStats[email]?['goals'] ?? 0;
          }

          int currentOrangeScore = 0;
          for (var p in squadOrange) {
            String email = p is Map ? (p['email'] ?? '') : p.toString();
            currentOrangeScore += _liveStats[email]?['goals'] ?? 0;
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- THE MISSION HEADER ---
              Container(
                padding: const EdgeInsets.all(20),
                color: Colors.white,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("SQUAD ARRIVED", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black54, fontSize: 12)),
                        Text("$arrivedPlayers / $totalPlayers", style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.black, fontSize: 18)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: totalPlayers == 0 ? 0 : arrivedPlayers / totalPlayers,
                      backgroundColor: Colors.black12,
                      color: const Color(0xFF39B54A), 
                      minHeight: 8,
                    ),
                  ],
                ),
              ),

              // --- THE TACTILE TAB TOGGLE ---
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Container(
                  decoration: BoxDecoration(border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _activeTab = "CHECK-IN"),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _activeTab == "CHECK-IN" ? Colors.black : Colors.transparent, 
                              borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), bottomLeft: Radius.circular(8)),
                            ),
                            alignment: Alignment.center,
                            child: Text("PLAYERS LIST", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: _activeTab == "CHECK-IN" ? Colors.white : Colors.black38)),
                          ),
                        ),
                      ),
                      Container(width: 4, color: Colors.black),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _activeTab = "STATS"),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _activeTab == "STATS" ? Colors.black : Colors.transparent, 
                              borderRadius: const BorderRadius.only(topRight: Radius.circular(8), bottomRight: Radius.circular(8)),
                            ),
                            alignment: Alignment.center,
                            child: Text("MATCH STATS", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: _activeTab == "STATS" ? Colors.white : Colors.black38)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // --- THE CONTENT AREA ---
              Expanded(
                child: joined.isEmpty 
                  ? _buildEmptyState("ROSTER EMPTY.", "No players have booked this match yet.") 
                  : _activeTab == "CHECK-IN"
                      ? _buildCheckInView(squadBlue, squadOrange, checkedIn)
                      // 🔥 Passing the calculated math to the Grid View
                      : _buildLiveStatsGrid(squadBlue, squadOrange, checkedIn, isEnded, currentBlueScore, currentOrangeScore),
              ),

              // --- THE CONTEXTUAL BOTTOM BUTTON ---
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.black, width: 4))),
                // 🔥 Passing the calculated math to the Finalize Button
                child: _activeTab == "CHECK-IN" ? _buildScannerButton(context) : _buildSaveStatsButton(isEnded, currentBlueScore, currentOrangeScore),
              )
            ],
          );
        },
      ),
    );
  }

  // ==========================================================================
  // VIEW 1: CHECK-IN
  // ==========================================================================
  Widget _buildCheckInView(List squadBlue, List squadOrange, List checkedIn) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Container(
            decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 3), borderRadius: BorderRadius.circular(12)),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              style: const TextStyle(fontWeight: FontWeight.w900),
              decoration: const InputDecoration(
                hintText: "SEARCH PLAYER...",
                hintStyle: TextStyle(color: Colors.black26),
                prefixIcon: Icon(Icons.search, color: Colors.black),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 14)
              ),
            ),
          ),
        ),
        
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (squadBlue.isNotEmpty) ...[
                  const Text("SQUAD BLUE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Color(0xFF4169E1), letterSpacing: -1)),
                  const SizedBox(height: 12),
                  ...squadBlue.map((p) => _buildCheckInRow(p, checkedIn)).toList(),
                  const SizedBox(height: 24),
                ],
                if (squadOrange.isNotEmpty) ...[
                  const Text("SQUAD ORANGE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Color(0xFFFF6B00), letterSpacing: -1)),
                  const SizedBox(height: 12),
                  ...squadOrange.map((p) => _buildCheckInRow(p, checkedIn)).toList(),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCheckInRow(dynamic playerData, List checkedIn) {
    String email = playerData is Map ? (playerData['email'] ?? '') : playerData.toString();
    String displayName = (playerData is Map ? (playerData['name'] ?? email.split('@')[0]) : email.split('@')[0]).toString().toUpperCase();
    bool isCheckedIn = checkedIn.contains(email);

    return GestureDetector(
      onTap: () => _toggleCheckIn(email, isCheckedIn),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isCheckedIn ? const Color(0xFF39B54A) : Colors.white, 
          border: Border.all(color: Colors.black, width: 3),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black, offset: Offset(isCheckedIn ? 0 : 4, isCheckedIn ? 0 : 4))], 
        ),
        child: Row(
          children: [
            Container(
              width: 24, height: 24,
              decoration: BoxDecoration(color: isCheckedIn ? Colors.black : Colors.white, border: Border.all(color: Colors.black, width: 2), shape: BoxShape.circle),
              child: isCheckedIn ? const Icon(Icons.check, color: Colors.white, size: 16) : null,
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(displayName, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: isCheckedIn ? Colors.black : Colors.black87))),
            Text(isCheckedIn ? "ARRIVED" : "ADMIT", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: isCheckedIn ? Colors.black : Colors.black38)),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // VIEW 2: SCOREBOARD & GRID STATS
  // ==========================================================================
  Widget _buildLiveStatsGrid(List squadBlue, List squadOrange, List checkedIn, bool isEnded, int blueScore, int orangeScore) {
    List activeBlue = squadBlue.where((p) => checkedIn.contains(p is Map ? (p['email'] ?? '') : p.toString())).toList();
    List activeOrange = squadOrange.where((p) => checkedIn.contains(p is Map ? (p['email'] ?? '') : p.toString())).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔥 THE AUTOMATED JUMBOTRON SCOREBOARD
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24),
            decoration: BoxDecoration(
              color: Colors.black, 
              borderRadius: BorderRadius.circular(16), 
              boxShadow: const [BoxShadow(color: Color(0xFFFFD700), offset: Offset(6, 6))]
            ),
            child: Column(
              children: [
                const Text("LIVE JUMBOTRON", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.white54, letterSpacing: 2)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(blueScore.toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 50, color: Color(0xFF4169E1), height: 1.0)),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Text("-", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 50, color: Colors.white54, height: 1.0)),
                    ),
                    Text(orangeScore.toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 50, color: Color(0xFFFF6B00), height: 1.0)),
                  ],
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("SQUAD BLUE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFF4169E1))),
                    SizedBox(width: 40),
                    Text("SQUAD ORANGE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFFFF6B00))),
                  ],
                )
              ],
            ),
          ),
          const SizedBox(height: 32),

          if (activeBlue.isEmpty && activeOrange.isEmpty) 
            _buildEmptyState("PITCH IS EMPTY.", "Check players in to spawn them onto the grid.")
          else ...[
            if (activeBlue.isNotEmpty) ...[
              const Text("SQUAD BLUE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Color(0xFF4169E1), letterSpacing: -1)),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.85),
                itemCount: activeBlue.length,
                itemBuilder: (context, index) => _buildGridCard(activeBlue[index], const Color(0xFF4169E1), isEnded),
              ),
              const SizedBox(height: 32),
            ],
            if (activeOrange.isNotEmpty) ...[
              const Text("SQUAD ORANGE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Color(0xFFFF6B00), letterSpacing: -1)),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.85),
                itemCount: activeOrange.length,
                itemBuilder: (context, index) => _buildGridCard(activeOrange[index], const Color(0xFFFF6B00), isEnded),
              ),
            ],
          ]
        ],
      ),
    );
  }

  Widget _buildGridCard(dynamic playerData, Color teamColor, bool isEnded) {
    String email = playerData is Map ? (playerData['email'] ?? '') : playerData.toString();
    String fullName = (playerData is Map ? (playerData['name'] ?? email.split('@')[0]) : email.split('@')[0]).toString().toUpperCase();
    String initials = fullName.length >= 2 ? fullName.substring(0, 2) : fullName;

    int goals = _liveStats[email]?['goals'] ?? 0;
    int assists = _liveStats[email]?['assists'] ?? 0;
    int yellow = _liveStats[email]?['yellow'] ?? 0;
    int red = _liveStats[email]?['red'] ?? 0;

    return GestureDetector(
      onTap: isEnded ? () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("MATCH ENDED. STATS LOCKED."), backgroundColor: Colors.black)) : () => _showActionPad(email, fullName, teamColor),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 3), borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(decoration: BoxDecoration(color: teamColor.withOpacity(0.1), borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8))), child: Center(child: Text(initials, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 32, color: teamColor)))),
            ),
            Container(padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4), decoration: const BoxDecoration(color: Colors.black, border: Border(top: BorderSide(color: Colors.black, width: 2))), child: Text(fullName, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.white))),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 4), decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.only(bottomLeft: Radius.circular(8), bottomRight: Radius.circular(8))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (goals > 0) Text("⚽$goals", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                  if (assists > 0) Text("👟$assists", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                  if (yellow > 0) Text("🟨$yellow", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                  if (red > 0) Text("🟥$red", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                  if (goals == 0 && assists == 0 && yellow == 0 && red == 0) const Text("-", style: TextStyle(color: Colors.black26, fontWeight: FontWeight.bold)),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  void _showActionPad(String email, String playerName, Color teamColor) {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: const Color(0xFFF4F4F0), border: Border.all(color: Colors.black, width: 4), borderRadius: const BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(playerName, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: teamColor, letterSpacing: -1)),
              const SizedBox(height: 24),
              Row(children: [Expanded(child: _buildActionBtn("GOAL", "⚽", const Color(0xFF39B54A), email, 'goals')), const SizedBox(width: 12), Expanded(child: _buildActionBtn("ASSIST", "👟", const Color(0xFF4169E1), email, 'assists'))]),
              const SizedBox(height: 12),
              Row(children: [Expanded(child: _buildActionBtn("YELLOW", "🟨", const Color(0xFFFFD700), email, 'yellow')), const SizedBox(width: 12), Expanded(child: _buildActionBtn("RED", "🟥", const Color(0xFFFF3B30), email, 'red'))]),
              const SizedBox(height: 24),
              GestureDetector(onTap: () => Navigator.pop(context), child: const Text("Hold any button to Undo (-1)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54)))
            ],
          ),
        );
      }
    );
  }

  Widget _buildActionBtn(String label, String icon, Color color, String email, String statType) {
    return GestureDetector(
      onTap: () { _updateStat(email, statType, 1); Navigator.pop(context); },
      onLongPress: () { _updateStat(email, statType, -1); Navigator.pop(context); },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20), decoration: BoxDecoration(color: color, border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]),
        child: Column(children: [Text(icon, style: const TextStyle(fontSize: 28)), const SizedBox(height: 4), Text(label, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: color == const Color(0xFFFFD700) ? Colors.black : Colors.white))]),
      ),
    );
  }

  Widget _buildScannerButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ScannerCameraScreen(matchId: widget.matchId, matchTitle: widget.matchTitle))),
      child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 20), decoration: BoxDecoration(color: const Color(0xFFF4F4F0), border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]), child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.qr_code_scanner, color: Colors.black, size: 24), SizedBox(width: 12), Text("LAUNCH QR SCANNER", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black))])),
    );
  }

  // 🔥 BUTTON RECEIVES THE MATH
  Widget _buildSaveStatsButton(bool isEnded, int finalBlue, int finalOrange) {
    if (isEnded) {
      return Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 20), decoration: BoxDecoration(color: Colors.black12, border: Border.all(color: Colors.black38, width: 4), borderRadius: BorderRadius.circular(12)), child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.lock, color: Colors.black38, size: 24), SizedBox(width: 12), Text("MATCH FINALIZED", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black38))]));
    }
    return GestureDetector(
      onTap: _isSavingStats ? null : () => _saveStatsToDatabase(finalBlue, finalOrange),
      child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 20), decoration: BoxDecoration(color: const Color(0xFFFFD700), border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]), child: _isSavingStats ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 3)) : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.sports_score, color: Colors.black, size: 24), SizedBox(width: 12), Text("FINALIZE MATCH", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black))])),
    );
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return Center(child: Padding(padding: const EdgeInsets.all(32.0), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.sports_kabaddi, size: 80, color: Colors.black12), const SizedBox(height: 16), Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Colors.black26, letterSpacing: -1)), const SizedBox(height: 8), Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black26))])));
  }
}

class ScannerCameraScreen extends StatefulWidget {
  final String matchId; final String matchTitle;
  const ScannerCameraScreen({super.key, required this.matchId, required this.matchTitle});
  @override _ScannerCameraScreenState createState() => _ScannerCameraScreenState();
}
class _ScannerCameraScreenState extends State<ScannerCameraScreen> {
  bool _isProcessing = false; MobileScannerController cameraController = MobileScannerController();
  Future<void> _processScan(String? rawData) async {
    if (rawData == null || _isProcessing) return; setState(() => _isProcessing = true);
    try { Map<String, dynamic> payload = jsonDecode(rawData); String scannedMatchId = payload['matchId']; String playerEmail = payload['email']; if (scannedMatchId != widget.matchId) { _showResult(false, "INVALID TICKET."); return; } await FirebaseFirestore.instance.collection('matches').doc(widget.matchId).update({'checkedInEmails': FieldValue.arrayUnion([playerEmail])}); _showResult(true, "${playerEmail.split('@')[0].toUpperCase()} SECURED."); } catch (e) { _showResult(false, "UNRECOGNIZED FORMAT."); }
  }
  void _showResult(bool success, String message) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message, style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white)), backgroundColor: success ? const Color(0xFF39B54A) : Colors.redAccent, duration: const Duration(seconds: 2))); Future.delayed(const Duration(seconds: 2), () { if (mounted) setState(() => _isProcessing = false); }); }
  @override Widget build(BuildContext context) { return Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, iconTheme: const IconThemeData(color: Colors.white), title: const Text("SCANNER ACTIVE", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)), actions: [IconButton(icon: const Icon(Icons.flashlight_on), onPressed: () => cameraController.toggleTorch())]), body: Stack(children: [MobileScanner(controller: cameraController, onDetect: (capture) { for (final barcode in capture.barcodes) { _processScan(barcode.rawValue); } }), Center(child: Container(width: 250, height: 250, decoration: BoxDecoration(border: Border.all(color: _isProcessing ? Colors.grey : const Color(0xFF39B54A), width: 4), borderRadius: BorderRadius.circular(24)))), Positioned(bottom: 40, left: 24, right: 24, child: Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: Column(children: [Text(widget.matchTitle.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black)), const SizedBox(height: 8), Text(_isProcessing ? "PROCESSING TICKET..." : "ALIGN TICKET IN SIGHTS", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: _isProcessing ? const Color(0xFFFF6B00) : Colors.black54))])))])); }
  @override void dispose() { cameraController.dispose(); super.dispose(); }
}