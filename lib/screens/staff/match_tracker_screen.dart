import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:convert';
import '../../data/match_repository.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';

class MatchTrackerScreen extends StatefulWidget {
  final String matchId;
  final String matchTitle;

  const MatchTrackerScreen(
      {super.key, required this.matchId, required this.matchTitle});

  @override
  State<MatchTrackerScreen> createState() => _MatchTrackerScreenState();
}

class _MatchTrackerScreenState extends State<MatchTrackerScreen> {
  String _activeTab = "CHECK-IN";
  String _searchQuery = "";

  Map<String, Map<String, int>> _liveStats = {};
  bool _isSavingStats = false;

  Future<void> _toggleCheckIn(String email, bool isCurrentlyCheckedIn) async {
    try {
      await MatchRepository.setCheckIn(
        matchId: widget.matchId,
        email: email,
        checkedIn: !isCurrentlyCheckedIn,
      );
    } catch (e) {
      debugPrint("Check-in Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'CHECK-IN FAILED: $e',
              style: Volt.body(
                  size: 12.5, color: Volt.ink, weight: FontWeight.w800),
            ),
            backgroundColor: Volt.red,
          ),
        );
      }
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

  Future<void> _saveStatsToDatabase(
      int finalBlueScore, int finalOrangeScore) async {
    setState(() => _isSavingStats = true);
    try {
      String winner = "DRAW";
      if (finalBlueScore > finalOrangeScore) winner = "SQUAD BLUE";
      if (finalOrangeScore > finalBlueScore) winner = "SQUAD ORANGE";

      await MatchRepository.finalizeMatch(
        matchId: widget.matchId,
        matchStats: _liveStats,
        blueScore: finalBlueScore,
        orangeScore: finalOrangeScore,
        winner: winner,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "MATCH FINALIZED. RESULTS DEPLOYED.",
              style: Volt.body(
                  size: 12.5, color: Volt.onVolt, weight: FontWeight.w800),
            ),
            backgroundColor: Volt.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Error: $e",
              style: Volt.body(
                  size: 12.5, color: Volt.ink, weight: FontWeight.w800),
            ),
            backgroundColor: Volt.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingStats = false);
    }
  }

  void _openScanner(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScannerCameraScreen(
          matchId: widget.matchId,
          matchTitle: widget.matchTitle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: StreamBuilder<Map<String, dynamic>?>(
            stream: MatchRepository.watchMatch(widget.matchId),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                          Volt.pagePad, 12, Volt.pagePad, 0),
                      child: Row(
                        children: [
                          VoltIconButton(
                            Icons.arrow_back,
                            onTap: () => Navigator.pop(context),
                          ),
                          const VoltGap(w: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                VoltEyebrow('STAFF · MATCH DAY'),
                                VoltGap(h: 4),
                                VoltTitle('GROUND CONTROL', size: 30),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Expanded(
                      child: Center(
                        child: CircularProgressIndicator(color: Volt.volt),
                      ),
                    ),
                  ],
                );
              }

              var match = snapshot.data!;
              List joined = match['joinedPlayers'] ?? [];
              List checkedIn = match['checkedInEmails'] ?? [];
              bool isEnded = match['isEnded'] ?? false;

              final rawStats = match['matchStats'];
              if (_liveStats.isEmpty && rawStats is Map) {
                final dbStats = Map<String, dynamic>.from(rawStats);
                dbStats.forEach((email, stats) {
                  if (stats is Map) {
                    _liveStats[email] = {
                      'goals': (stats['goals'] as num?)?.toInt() ?? 0,
                      'assists': (stats['assists'] as num?)?.toInt() ?? 0,
                      'yellow': (stats['yellow'] as num?)?.toInt() ?? 0,
                      'red': (stats['red'] as num?)?.toInt() ?? 0,
                    };
                  }
                });
              }

              int totalPlayers = joined.length;
              int arrivedPlayers = checkedIn.length;

              List filteredPlayers = joined.where((p) {
                String name = (p is Map ? (p['name'] ?? p['email']) : p.toString())
                    .toUpperCase();
                return name.contains(_searchQuery.toUpperCase());
              }).toList();

              List squadBlue = filteredPlayers
                  .where((p) => p is Map && p['team'] != 'SQUAD ORANGE')
                  .toList();
              List squadOrange = filteredPlayers
                  .where((p) => p is Map && p['team'] == 'SQUAD ORANGE')
                  .toList();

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

              String date = (match['date'] ?? '').toString().trim();
              String time = (match['time'] ?? '').toString().trim();
              String metaLine = [
                widget.matchTitle,
                if (date.isNotEmpty) date,
                if (time.isNotEmpty) time,
              ].join(' · ').toUpperCase();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ---- Header ----
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        Volt.pagePad, 12, Volt.pagePad, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            VoltIconButton(
                              Icons.arrow_back,
                              onTap: () => Navigator.pop(context),
                            ),
                            const VoltGap(w: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  VoltEyebrow('STAFF · MATCH DAY'),
                                  VoltGap(h: 4),
                                  VoltTitle(
                                    'GROUND CONTROL',
                                    size: 30,
                                    maxLines: 1,
                                  ),
                                ],
                              ),
                            ),
                            const VoltGap(w: 8),
                            VoltTag(
                              isEnded ? 'ENDED' : 'LIVE',
                              tone: isEnded
                                  ? VoltTagTone.neutral
                                  : VoltTagTone.live,
                            ),
                          ],
                        ),
                        const VoltGap(h: 10),
                        Text(
                          metaLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Volt.body(
                            size: 10,
                            color: Volt.muted,
                            weight: FontWeight.w800,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ---- Scrollable body ----
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                          Volt.pagePad, 4, Volt.pagePad, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Scoreboard card
                          _buildScoreboardCard(
                            currentBlueScore,
                            currentOrangeScore,
                            arrivedPlayers,
                            totalPlayers,
                            isEnded,
                          ),

                          const VoltGap(h: 14),

                          // Mode actions row
                          Row(
                            children: [
                              Expanded(
                                child: VoltButton(
                                  'SCAN QR',
                                  variant: VoltButtonVariant.dark,
                                  height: 46,
                                  onTap: () => _openScanner(context),
                                ),
                              ),
                              const VoltGap(w: 10),
                              Expanded(
                                child: VoltButton(
                                  _activeTab == "CHECK-IN"
                                      ? 'TRACKER'
                                      : 'CHECK-IN',
                                  variant: VoltButtonVariant.ghost,
                                  height: 46,
                                  onTap: () => setState(() => _activeTab =
                                      _activeTab == "CHECK-IN"
                                          ? "STATS"
                                          : "CHECK-IN"),
                                ),
                              ),
                            ],
                          ),

                          const VoltGap(h: 14),

                          // Tab indicator chips
                          Row(
                            children: [
                              Expanded(
                                child: VoltChip(
                                  'PLAYERS LIST',
                                  selected: _activeTab == "CHECK-IN",
                                  onTap: () =>
                                      setState(() => _activeTab = "CHECK-IN"),
                                ),
                              ),
                              const VoltGap(w: 8),
                              Expanded(
                                child: VoltChip(
                                  'MATCH STATS',
                                  selected: _activeTab == "STATS",
                                  onTap: () =>
                                      setState(() => _activeTab = "STATS"),
                                ),
                              ),
                            ],
                          ),

                          const VoltGap(h: 18),

                          // Content
                          if (joined.isEmpty)
                            _buildEmptyState(
                              "ROSTER EMPTY.",
                              "No players have booked this match yet.",
                            )
                          else if (_activeTab == "CHECK-IN")
                            _buildCheckInView(
                              squadBlue,
                              squadOrange,
                              checkedIn,
                              arrivedPlayers,
                              totalPlayers,
                            )
                          else
                            _buildLiveStatsGrid(
                              squadBlue,
                              squadOrange,
                              checkedIn,
                              isEnded,
                            ),
                        ],
                      ),
                    ),
                  ),

                  // ---- Sticky bottom action ----
                  Container(
                    padding: const EdgeInsets.fromLTRB(
                        Volt.pagePad, 12, Volt.pagePad, 16),
                    decoration: const BoxDecoration(
                      color: Volt.canvas,
                      border: Border(top: BorderSide(color: Volt.hairline)),
                    ),
                    child: _buildSaveStatsButton(
                      isEnded,
                      currentBlueScore,
                      currentOrangeScore,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildScoreboardCard(
    int blueScore,
    int orangeScore,
    int arrivedPlayers,
    int totalPlayers,
    bool isEnded,
  ) {
    return VoltCard(
      watermark: 'VS',
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  children: [
                    const VoltEyebrow('SQUAD BLUE', color: Volt.squadBlueTint),
                    const VoltGap(h: 6),
                    VoltNumber(
                      blueScore.toString(),
                      size: 54,
                      color: Volt.volt,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  isEnded ? 'FINAL\nENDED' : 'LIVE\nJUMBOTRON',
                  textAlign: TextAlign.center,
                  style: Volt.body(
                    size: 9,
                    color: Volt.muted,
                    weight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    const VoltEyebrow('SQUAD ORANGE',
                        color: Volt.squadOrangeTint),
                    const VoltGap(h: 6),
                    VoltNumber(
                      orangeScore.toString(),
                      size: 54,
                      color: Volt.squadOrangeTint,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const VoltGap(h: 14),
          VoltProgress(totalPlayers == 0 ? 0 : arrivedPlayers / totalPlayers),
          const VoltGap(h: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const VoltEyebrow('SQUAD ARRIVED', color: Volt.muted),
              Text(
                "$arrivedPlayers / $totalPlayers IN",
                style: Volt.body(
                  size: 10,
                  color: Volt.ink,
                  weight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // VIEW 1: CHECK-IN
  // ==========================================================================
  Widget _buildCheckInView(
    List squadBlue,
    List squadOrange,
    List checkedIn,
    int arrivedPlayers,
    int totalPlayers,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VoltField(
          hint: 'SEARCH PLAYER...',
          icon: Icons.search,
          onChanged: (val) => setState(() => _searchQuery = val),
        ),
        const VoltGap(h: 18),
        VoltSectionHeader(
          'CHECK-IN',
          trailing: '$arrivedPlayers / $totalPlayers IN',
        ),
        const VoltGap(h: 12),
        if (squadBlue.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: VoltEyebrow('SQUAD BLUE', color: Volt.squadBlueTint),
          ),
          VoltPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (int i = 0; i < squadBlue.length; i++) ...[
                  if (i > 0) Container(height: 1, color: Volt.hairline),
                  _buildCheckInRow(squadBlue[i], checkedIn, isBlue: true),
                ],
              ],
            ),
          ),
          const VoltGap(h: 16),
        ],
        if (squadOrange.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: VoltEyebrow('SQUAD ORANGE', color: Volt.squadOrangeTint),
          ),
          VoltPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (int i = 0; i < squadOrange.length; i++) ...[
                  if (i > 0) Container(height: 1, color: Volt.hairline),
                  _buildCheckInRow(squadOrange[i], checkedIn, isBlue: false),
                ],
              ],
            ),
          ),
        ],
        if (squadBlue.isEmpty && squadOrange.isEmpty)
          _buildEmptyState(
            "NO MATCH.",
            "No players match \"$_searchQuery\".",
          ),
      ],
    );
  }

  Widget _buildCheckInRow(dynamic playerData, List checkedIn,
      {required bool isBlue}) {
    String email =
        playerData is Map ? (playerData['email'] ?? '') : playerData.toString();
    String displayName = (playerData is Map
            ? (playerData['name'] ?? email.split('@')[0])
            : email.split('@')[0])
        .toString()
        .toUpperCase();
    String position = (playerData is Map &&
            playerData['position'] != null &&
            playerData['position'].toString().trim().isNotEmpty)
        ? playerData['position'].toString().toUpperCase()
        : (isBlue ? 'SQUAD BLUE' : 'SQUAD ORANGE');
    String teamLabel = isBlue ? 'SQUAD BLUE' : 'SQUAD ORANGE';
    bool isCheckedIn = checkedIn.contains(email);
    String initial = displayName.isNotEmpty ? displayName[0] : '?';

    return InkWell(
      onTap: () => _toggleCheckIn(email, isCheckedIn),
      borderRadius: BorderRadius.circular(Volt.rInner),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            VoltAvatar(
              initial,
              color: isCheckedIn
                  ? Volt.volt
                  : (isBlue ? Volt.squadBlueTint : Volt.squadOrangeTint),
            ),
            const VoltGap(w: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Volt.body(
                      size: 13.5,
                      color: Volt.ink,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const VoltGap(h: 2),
                  Text(
                    position == teamLabel
                        ? teamLabel
                        : '$position · $teamLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Volt.body(
                      size: 9.5,
                      color: Volt.muted,
                      weight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            const VoltGap(w: 10),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isCheckedIn ? Volt.volt : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isCheckedIn ? Volt.volt : Volt.hairlineStrong,
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                isCheckedIn ? Icons.check : Icons.add,
                size: 16,
                color: isCheckedIn ? Volt.onVolt : Volt.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // VIEW 2: GRID STATS
  // ==========================================================================
  Widget _buildLiveStatsGrid(
    List squadBlue,
    List squadOrange,
    List checkedIn,
    bool isEnded,
  ) {
    List activeBlue = squadBlue
        .where((p) =>
            checkedIn.contains(p is Map ? (p['email'] ?? '') : p.toString()))
        .toList();
    List activeOrange = squadOrange
        .where((p) =>
            checkedIn.contains(p is Map ? (p['email'] ?? '') : p.toString()))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VoltSectionHeader(
          'MATCH STATS',
          trailing: '${activeBlue.length + activeOrange.length} ON PITCH',
        ),
        const VoltGap(h: 12),
        if (activeBlue.isEmpty && activeOrange.isEmpty)
          _buildEmptyState(
            "PITCH IS EMPTY.",
            "Check players in to spawn them onto the grid.",
          )
        else ...[
          if (activeBlue.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 8),
              child: VoltEyebrow('SQUAD BLUE', color: Volt.squadBlueTint),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.84,
              ),
              itemCount: activeBlue.length,
              itemBuilder: (context, index) => _buildGridCard(
                activeBlue[index],
                Volt.squadBlueTint,
                isEnded,
              ),
            ),
            const VoltGap(h: 20),
          ],
          if (activeOrange.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 8),
              child: VoltEyebrow('SQUAD ORANGE', color: Volt.squadOrangeTint),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.84,
              ),
              itemCount: activeOrange.length,
              itemBuilder: (context, index) => _buildGridCard(
                activeOrange[index],
                Volt.squadOrangeTint,
                isEnded,
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildGridCard(dynamic playerData, Color teamColor, bool isEnded) {
    String email =
        playerData is Map ? (playerData['email'] ?? '') : playerData.toString();
    String fullName = (playerData is Map
            ? (playerData['name'] ?? email.split('@')[0])
            : email.split('@')[0])
        .toString()
        .toUpperCase();
    String initials = fullName.length >= 2 ? fullName.substring(0, 2) : fullName;

    int goals = _liveStats[email]?['goals'] ?? 0;
    int assists = _liveStats[email]?['assists'] ?? 0;
    int yellow = _liveStats[email]?['yellow'] ?? 0;
    int red = _liveStats[email]?['red'] ?? 0;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(Volt.rInner),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isEnded
            ? () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      "MATCH ENDED. STATS LOCKED.",
                      style: Volt.body(
                          size: 12.5,
                          color: Volt.ink,
                          weight: FontWeight.w800),
                    ),
                    backgroundColor: Volt.surface2,
                  ),
                )
            : () => _showActionPad(email, fullName, teamColor),
        child: VoltPanel(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              VoltAvatar(initials, size: 42, color: teamColor),
              const VoltGap(h: 8),
              Text(
                fullName,
                maxLines: 1,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: Volt.body(
                  size: 10.5,
                  color: Volt.ink,
                  weight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const VoltGap(h: 6),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                runSpacing: 2,
                children: [
                  if (goals > 0)
                    _buildMiniStat("⚽$goals", Volt.volt),
                  if (assists > 0)
                    _buildMiniStat("👟$assists", Volt.squadBlueTint),
                  if (yellow > 0)
                    _buildMiniStat("🟨$yellow", Volt.volt),
                  if (red > 0)
                    _buildMiniStat("🟥$red", Volt.red),
                  if (goals == 0 && assists == 0 && yellow == 0 && red == 0)
                    Text(
                      "—",
                      style: Volt.body(
                        size: 10,
                        color: Volt.muted,
                        weight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniStat(String text, Color color) {
    return Text(
      text,
      style: Volt.body(size: 10, color: color, weight: FontWeight.w800),
    );
  }

  void _showActionPad(String email, String playerName, Color teamColor) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Volt.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Volt.rCard)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const VoltEyebrow('TAP TO ADD · HOLD TO UNDO',
                    color: Volt.muted),
                const VoltGap(h: 8),
                VoltTitle(playerName, size: 28, color: teamColor),
                const VoltGap(h: 20),
                Row(
                  children: [
                    Expanded(
                      child: _buildActionBtn(
                        "GOAL",
                        "⚽",
                        bg: Volt.volt,
                        fg: Volt.onVolt,
                        border: Volt.volt,
                        email: email,
                        statType: 'goals',
                      ),
                    ),
                    const VoltGap(w: 12),
                    Expanded(
                      child: _buildActionBtn(
                        "ASSIST",
                        "👟",
                        bg: Volt.squadBlueDim,
                        fg: Volt.squadBlueTint,
                        border: Volt.squadBlue,
                        email: email,
                        statType: 'assists',
                      ),
                    ),
                  ],
                ),
                const VoltGap(h: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildActionBtn(
                        "YELLOW",
                        "🟨",
                        bg: Volt.voltDim,
                        fg: Volt.volt,
                        border: Volt.volt,
                        email: email,
                        statType: 'yellow',
                      ),
                    ),
                    const VoltGap(w: 12),
                    Expanded(
                      child: _buildActionBtn(
                        "RED",
                        "🟥",
                        bg: Volt.heatDim,
                        fg: Volt.red,
                        border: Volt.red,
                        email: email,
                        statType: 'red',
                      ),
                    ),
                  ],
                ),
                const VoltGap(h: 18),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Text(
                    "Hold any button to Undo (-1)",
                    style: Volt.body(
                      size: 12,
                      color: Volt.muted,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionBtn(
    String label,
    String icon, {
    required Color bg,
    required Color fg,
    required Color border,
    required String email,
    required String statType,
  }) {
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Volt.rInner),
        side: BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          _updateStat(email, statType, 1);
          Navigator.pop(context);
        },
        onLongPress: () {
          _updateStat(email, statType, -1);
          Navigator.pop(context);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Column(
            children: [
              Text(icon, style: const TextStyle(fontSize: 26)),
              const VoltGap(h: 6),
              Text(
                label,
                style: Volt.body(
                  size: 12,
                  color: fg,
                  weight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSaveStatsButton(bool isEnded, int finalBlue, int finalOrange) {
    if (isEnded) {
      return const VoltButton(
        'MATCH FINALIZED',
        variant: VoltButtonVariant.dark,
        height: 58,
        onTap: null,
      );
    }
    return VoltButton(
      'FINALIZE MATCH',
      arrow: true,
      height: 58,
      busy: _isSavingStats,
      onTap: _isSavingStats
          ? null
          : () => _saveStatsToDatabase(finalBlue, finalOrange),
    );
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return VoltPanel(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.groups_outlined, size: 44, color: Volt.muted),
          const VoltGap(h: 12),
          VoltTitle(title, size: 22, align: TextAlign.center),
          const VoltGap(h: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Volt.body(size: 12.5, color: Volt.muted),
          ),
        ],
      ),
    );
  }
}

class ScannerCameraScreen extends StatefulWidget {
  final String matchId;
  final String matchTitle;

  const ScannerCameraScreen(
      {super.key, required this.matchId, required this.matchTitle});

  @override
  State<ScannerCameraScreen> createState() => _ScannerCameraScreenState();
}

class _ScannerCameraScreenState extends State<ScannerCameraScreen> {
  bool _isProcessing = false;
  MobileScannerController cameraController = MobileScannerController();

  Future<void> _processScan(String? rawData) async {
    if (rawData == null || _isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      Map<String, dynamic> payload = jsonDecode(rawData);
      String scannedMatchId = payload['matchId'];
      String playerEmail = payload['email'];
      if (scannedMatchId != widget.matchId) {
        _showResult(false, "INVALID TICKET.");
        return;
      }
      await MatchRepository.setCheckIn(
        matchId: widget.matchId,
        email: playerEmail,
        checkedIn: true,
      );
      _showResult(true, "${playerEmail.split('@')[0].toUpperCase()} SECURED.");
    } catch (e) {
      _showResult(false, "UNRECOGNIZED FORMAT.");
    }
  }

  void _showResult(bool success, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: Volt.body(
            size: 12.5,
            color: success ? Volt.onVolt : Volt.ink,
            weight: FontWeight.w800,
          ),
        ),
        backgroundColor: success ? Volt.green : Volt.red,
        duration: const Duration(seconds: 2),
      ),
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _isProcessing = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Volt.canvas,
      body: Stack(
        children: [
          MobileScanner(
            controller: cameraController,
            onDetect: (capture) {
              for (final barcode in capture.barcodes) {
                _processScan(barcode.rawValue);
              }
            },
          ),

          // Top overlay controls
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  Volt.pagePad, 12, Volt.pagePad, 0),
              child: VoltPanel(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    VoltIconButton(
                      Icons.close,
                      size: 38,
                      onTap: () => Navigator.pop(context),
                    ),
                    const VoltGap(w: 12),
                    const Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          VoltEyebrow('GROUND CONTROL'),
                          VoltGap(h: 2),
                          VoltTitle('SCANNER ACTIVE', size: 22),
                        ],
                      ),
                    ),
                    VoltIconButton(
                      Icons.flashlight_on,
                      size: 38,
                      onTap: () => cameraController.toggleTorch(),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Scan reticle
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(
                  color: _isProcessing ? Volt.muted : Volt.volt,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(Volt.rCard),
              ),
            ),
          ),

          // Bottom match status card
          Positioned(
            bottom: 32,
            left: Volt.pagePad,
            right: Volt.pagePad,
            child: SafeArea(
              top: false,
              child: VoltCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    VoltTitle(
                      widget.matchTitle,
                      size: 22,
                      align: TextAlign.center,
                    ),
                    const VoltGap(h: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        VoltTag(
                          _isProcessing ? 'PROCESSING' : 'READY',
                          tone: _isProcessing
                              ? VoltTagTone.orange
                              : VoltTagTone.volt,
                        ),
                        const VoltGap(w: 10),
                        Flexible(
                          child: Text(
                            _isProcessing
                                ? "PROCESSING TICKET..."
                                : "ALIGN TICKET IN SIGHTS",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Volt.body(
                              size: 11,
                              color:
                                  _isProcessing ? Volt.heatTint : Volt.muted,
                              weight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }
}
