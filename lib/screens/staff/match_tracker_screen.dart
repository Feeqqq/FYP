import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:convert';
import '../../data/match_repository.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';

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
  final TextEditingController _searchController = TextEditingController();

  final Map<String, Map<String, int>> _liveStats = {};
  bool _isSavingStats = false;
  late Stream<Map<String, dynamic>?> _matchStream;

  @override
  void initState() {
    super.initState();
    _matchStream = MatchRepository.watchMatch(widget.matchId);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _retryLoad() {
    setState(() {
      _matchStream = MatchRepository.watchMatch(widget.matchId);
    });
  }

  String _formatPosition(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final upper = trimmed.toUpperCase();
    const shortCodes = {'ATT', 'MID', 'DEF', 'GK', 'ST', 'CB', 'LW', 'RW', 'CM'};
    if (shortCodes.contains(upper)) return upper;
    return trimmed
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty
            ? ''
            : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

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
              'Check-in failed: $e',
              style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
            ),
            backgroundColor: Ui.red,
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
              'Match finalized. Results deployed.',
              style:
                  Ui.body(size: 13, color: Ui.onVolt, weight: FontWeight.w600),
            ),
            backgroundColor: Ui.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: $e',
              style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
            ),
            backgroundColor: Ui.red,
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

  Widget _buildSimpleHeader({Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 12, Ui.pagePad, 8),
      child: Row(
        children: [
          UiIconButton(
            Icons.arrow_back,
            onTap: () => Navigator.pop(context),
          ),
          const UiGap(w: 10),
          const Expanded(
            child: UiTitle('Ground control', size: 15, maxLines: 1),
          ),
          if (trailing != null) ...[
            const UiGap(w: 8),
            trailing,
          ],
        ],
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSimpleHeader(),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Ui.pagePad, 8, Ui.pagePad, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const UiSkeleton(width: 210, height: 12),
                const UiGap(h: 16),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: const BoxDecoration(
                    border: Border.symmetric(
                      horizontal: BorderSide(color: Ui.hairline),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiSkeleton(width: 72, height: 10),
                          UiGap(h: 8),
                          UiSkeleton(width: 36, height: 40, radius: 8),
                        ],
                      ),
                      UiSkeleton(width: 56, height: 28, radius: 6),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          UiSkeleton(width: 82, height: 10),
                          UiGap(h: 8),
                          UiSkeleton(width: 36, height: 40, radius: 8),
                        ],
                      ),
                    ],
                  ),
                ),
                const UiGap(h: 14),
                const Row(
                  children: [
                    Expanded(child: UiSkeleton(height: 40, radius: 10)),
                    UiGap(w: 10),
                    Expanded(child: UiSkeleton(height: 40, radius: 10)),
                  ],
                ),
                const UiGap(h: 20),
                const UiSkeleton(height: 48, radius: 10),
                const UiGap(h: 16),
                for (int i = 0; i < 3; i++) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      children: [
                        UiSkeleton(width: 28, height: 28, radius: 99),
                        UiGap(w: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              UiSkeleton(width: 120, height: 12),
                              UiGap(h: 6),
                              UiSkeleton(width: 150, height: 10),
                            ],
                          ),
                        ),
                        UiSkeleton(width: 26, height: 26, radius: 99),
                      ],
                    ),
                  ),
                  if (i < 2) Container(height: 1, color: Ui.hairline),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: StreamBuilder<Map<String, dynamic>?>(
            stream: _matchStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSimpleHeader(),
                    Padding(
                      padding: const EdgeInsets.all(Ui.pagePad),
                      child: UiErrorBanner(
                        message: "Couldn't load match",
                        detail: 'Check your connection and try again.',
                        onRetry: _retryLoad,
                      ),
                    ),
                  ],
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return _buildLoadingSkeleton();
              }
              if (!snapshot.hasData || snapshot.data == null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSimpleHeader(),
                    Padding(
                      padding: const EdgeInsets.all(Ui.pagePad),
                      child: UiEmptyState(
                        title: 'Match not found',
                        message: 'This match may have been removed.',
                        actionLabel: 'Go back',
                        onAction: () => Navigator.pop(context),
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
                    .toString()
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
              ].join(' · ');

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ---- Header ----
                  _buildSimpleHeader(
                    trailing: UiTag(
                      isEnded ? 'Ended' : 'Live',
                      tone: isEnded ? UiTagTone.neutral : UiTagTone.live,
                    ),
                  ),

                  // ---- Scrollable body ----
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                          Ui.pagePad, 0, Ui.pagePad, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            metaLine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Ui.body(size: 12, color: Ui.muted),
                          ),

                          const UiGap(h: 14),

                          // Scoreboard band (flat top/bottom hairlines)
                          _buildScoreboardBand(
                            currentBlueScore,
                            currentOrangeScore,
                            arrivedPlayers,
                            totalPlayers,
                            isEnded,
                          ),

                          const UiGap(h: 14),

                          // Mode actions row
                          Row(
                            children: [
                              Expanded(
                                child: UiButton(
                                  'Scan QR',
                                  variant: UiButtonVariant.ghost,
                                  height: 40,
                                  onTap: () => _openScanner(context),
                                ),
                              ),
                              const UiGap(w: 10),
                              Expanded(
                                child: UiButton(
                                  _activeTab == "CHECK-IN"
                                      ? 'Open tracker'
                                      : 'Check-in',
                                  variant: UiButtonVariant.ghost,
                                  height: 40,
                                  onTap: () => setState(() => _activeTab =
                                      _activeTab == "CHECK-IN"
                                          ? "STATS"
                                          : "CHECK-IN"),
                                ),
                              ),
                            ],
                          ),

                          const UiGap(h: 20),

                          // Content
                          if (joined.isEmpty)
                            const UiEmptyState(
                              title: 'No players yet',
                              message:
                                  'No players have booked this match yet.',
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
                        Ui.pagePad, 12, Ui.pagePad, 16),
                    decoration: const BoxDecoration(
                      color: Ui.canvas,
                      border: Border(top: BorderSide(color: Ui.hairline)),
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

  Widget _buildScoreboardBand(
    int blueScore,
    int orangeScore,
    int arrivedPlayers,
    int totalPlayers,
    bool isEnded,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: const BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: Ui.hairline),
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Squad Blue',
                      style: Ui.body(
                        size: 11,
                        color: Ui.squadBlueTint,
                        weight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const UiGap(h: 4),
                    UiNumber(
                      blueScore.toString(),
                      size: 44,
                      color: Ui.ink,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: [
                    Text(
                      isEnded ? 'Final' : 'Live',
                      style: Ui.body(
                        size: 13,
                        color: Ui.ink,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const UiGap(h: 2),
                    Text(
                      '$arrivedPlayers of $totalPlayers in',
                      style: Ui.body(size: 11, color: Ui.muted),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Squad Orange',
                      style: Ui.body(
                        size: 11,
                        color: Ui.squadOrangeTint,
                        weight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const UiGap(h: 4),
                    UiNumber(
                      orangeScore.toString(),
                      size: 44,
                      color: Ui.ink,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const UiGap(h: 12),
          UiProgress(totalPlayers == 0 ? 0 : arrivedPlayers / totalPlayers),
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
        UiField(
          controller: _searchController,
          hint: 'Search player',
          icon: Icons.search,
          onChanged: (val) => setState(() => _searchQuery = val),
        ),
        const UiGap(h: 16),
        UiSectionHeader(
          'Check-in',
          trailing: '$arrivedPlayers of $totalPlayers in',
        ),
        const UiGap(h: 8),
        if (squadBlue.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 4),
            child: Text(
              'Squad Blue',
              style: Ui.body(
                size: 12,
                color: Ui.squadBlueTint,
                weight: FontWeight.w600,
              ),
            ),
          ),
          for (int i = 0; i < squadBlue.length; i++) ...[
            _buildCheckInRow(squadBlue[i], checkedIn, isBlue: true),
            Container(height: 1, color: Ui.hairline),
          ],
          const UiGap(h: 16),
        ],
        if (squadOrange.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 4),
            child: Text(
              'Squad Orange',
              style: Ui.body(
                size: 12,
                color: Ui.squadOrangeTint,
                weight: FontWeight.w600,
              ),
            ),
          ),
          for (int i = 0; i < squadOrange.length; i++) ...[
            _buildCheckInRow(squadOrange[i], checkedIn, isBlue: false),
            if (i < squadOrange.length - 1)
              Container(height: 1, color: Ui.hairline),
          ],
        ],
        if (squadBlue.isEmpty && squadOrange.isEmpty)
          UiEmptyState(
            title: 'No matching players',
            message: 'No players match "$_searchQuery".',
            actionLabel: 'Clear search',
            onAction: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
            },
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
        .trim();
    String teamLabel = isBlue ? 'Squad Blue' : 'Squad Orange';
    String rawPosition = (playerData is Map &&
            playerData['position'] != null &&
            playerData['position'].toString().trim().isNotEmpty)
        ? playerData['position'].toString()
        : '';
    String position = _formatPosition(rawPosition);
    bool isCheckedIn = checkedIn.contains(email);
    String initial = displayName.isNotEmpty ? displayName[0] : '?';

    return InkWell(
      onTap: () => _toggleCheckIn(email, isCheckedIn),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            UiAvatar(initial, size: 28),
            const UiGap(w: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ui.body(
                      size: 13,
                      color: Ui.ink,
                      weight: FontWeight.w500,
                    ),
                  ),
                  const UiGap(h: 1),
                  Text(
                    position.isEmpty ? teamLabel : '$position · $teamLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ui.body(size: 11, color: Ui.muted),
                  ),
                ],
              ),
            ),
            const UiGap(w: 10),
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: isCheckedIn ? Ui.green : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isCheckedIn ? Ui.green : Ui.hairlineStrong,
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: isCheckedIn
                  ? const Icon(
                      Icons.check,
                      size: 15,
                      color: Ui.onVolt,
                    )
                  : null,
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
        UiSectionHeader(
          'Match stats',
          trailing: '${activeBlue.length + activeOrange.length} on pitch',
        ),
        const UiGap(h: 12),
        if (activeBlue.isEmpty && activeOrange.isEmpty)
          const UiEmptyState(
            title: 'No players checked in',
            message: 'Check players in to record their match stats.',
          )
        else ...[
          if (activeBlue.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Squad Blue',
                style: Ui.body(
                  size: 12,
                  color: Ui.squadBlueTint,
                  weight: FontWeight.w600,
                ),
              ),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.9,
              ),
              itemCount: activeBlue.length,
              itemBuilder: (context, index) => _buildGridCard(
                activeBlue[index],
                isBlue: true,
                isEnded: isEnded,
              ),
            ),
            const UiGap(h: 20),
          ],
          if (activeOrange.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Squad Orange',
                style: Ui.body(
                  size: 12,
                  color: Ui.squadOrangeTint,
                  weight: FontWeight.w600,
                ),
              ),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.9,
              ),
              itemCount: activeOrange.length,
              itemBuilder: (context, index) => _buildGridCard(
                activeOrange[index],
                isBlue: false,
                isEnded: isEnded,
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildGridCard(
    dynamic playerData, {
    required bool isBlue,
    required bool isEnded,
  }) {
    String email =
        playerData is Map ? (playerData['email'] ?? '') : playerData.toString();
    String fullName = (playerData is Map
            ? (playerData['name'] ?? email.split('@')[0])
            : email.split('@')[0])
        .toString()
        .trim();
    String initials =
        fullName.length >= 2 ? fullName.substring(0, 2) : fullName;
    Color teamAccent = isBlue ? Ui.squadBlueTint : Ui.squadOrangeTint;
    Color avatarBg = isBlue ? Ui.squadBlueDim : Ui.heatDim;

    int goals = _liveStats[email]?['goals'] ?? 0;
    int assists = _liveStats[email]?['assists'] ?? 0;
    int yellow = _liveStats[email]?['yellow'] ?? 0;
    int red = _liveStats[email]?['red'] ?? 0;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(Ui.rInner),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isEnded
            ? () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Match ended. Stats locked.',
                      style: Ui.body(
                          size: 13, color: Ui.ink, weight: FontWeight.w500),
                    ),
                    backgroundColor: Ui.surface2,
                  ),
                )
            : () => _showActionPad(email, fullName, teamAccent),
        child: UiPanel(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              UiAvatar(initials, size: 36, color: avatarBg),
              const UiGap(h: 8),
              Text(
                fullName,
                maxLines: 1,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: Ui.body(
                  size: 12,
                  color: Ui.ink,
                  weight: FontWeight.w500,
                ),
              ),
              const UiGap(h: 4),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                runSpacing: 2,
                children: [
                  if (goals > 0) _buildMiniStat('⚽$goals', Ui.ink),
                  if (assists > 0) _buildMiniStat('👟$assists', Ui.squadBlueTint),
                  if (yellow > 0) _buildMiniStat('🟨$yellow', Ui.heatTint),
                  if (red > 0) _buildMiniStat('🟥$red', Ui.red),
                  if (goals == 0 && assists == 0 && yellow == 0 && red == 0)
                    Text(
                      '—',
                      style: Ui.body(size: 11, color: Ui.dim),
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
      style: Ui.body(size: 11, color: color, weight: FontWeight.w600),
    );
  }

  void _showActionPad(String email, String playerName, Color teamColor) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Ui.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Ui.rCard)),
        side: BorderSide(color: Ui.hairline),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Ui.pagePad, 4, Ui.pagePad, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const UiEyebrow('Tap to add · hold to undo'),
                const UiGap(h: 6),
                UiTitle(playerName, size: 19, color: teamColor),
                const UiGap(h: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildActionBtn(
                        'Goal',
                        '⚽',
                        bg: Ui.voltDim,
                        fg: Ui.heatTint,
                        border: Ui.volt,
                        email: email,
                        statType: 'goals',
                      ),
                    ),
                    const UiGap(w: 10),
                    Expanded(
                      child: _buildActionBtn(
                        'Assist',
                        '👟',
                        bg: Ui.squadBlueDim,
                        fg: Ui.squadBlueTint,
                        border: Ui.squadBlue,
                        email: email,
                        statType: 'assists',
                      ),
                    ),
                  ],
                ),
                const UiGap(h: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildActionBtn(
                        'Yellow',
                        '🟨',
                        bg: Ui.surface2,
                        fg: Ui.ink,
                        border: Ui.hairlineStrong,
                        email: email,
                        statType: 'yellow',
                      ),
                    ),
                    const UiGap(w: 10),
                    Expanded(
                      child: _buildActionBtn(
                        'Red',
                        '🟥',
                        bg: Ui.redDim,
                        fg: Ui.red,
                        border: Ui.red,
                        email: email,
                        statType: 'red',
                      ),
                    ),
                  ],
                ),
                const UiGap(h: 14),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Hold any button to undo (-1)',
                    style: Ui.body(size: 12, color: Ui.muted),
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
        borderRadius: BorderRadius.circular(Ui.rInner),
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
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Text(icon, style: const TextStyle(fontSize: 22)),
              const UiGap(h: 6),
              Text(
                label,
                style: Ui.body(size: 13, color: fg, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSaveStatsButton(bool isEnded, int finalBlue, int finalOrange) {
    if (isEnded) {
      return const UiButton(
        'Match finalized',
        variant: UiButtonVariant.dark,
        height: 48,
        onTap: null,
      );
    }
    return UiButton(
      'Finalize match',
      height: 48,
      busy: _isSavingStats,
      onTap: _isSavingStats
          ? null
          : () => _saveStatsToDatabase(finalBlue, finalOrange),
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
  String? _lastResultMessage;
  bool? _lastResultSuccess;
  MobileScannerController cameraController = MobileScannerController();

  Future<void> _processScan(String? rawData) async {
    if (rawData == null || _isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      Map<String, dynamic> payload = jsonDecode(rawData);
      String scannedMatchId = payload['matchId'];
      String playerEmail = payload['email'];
      if (scannedMatchId != widget.matchId) {
        _showResult(false, 'Invalid ticket.');
        return;
      }
      await MatchRepository.setCheckIn(
        matchId: widget.matchId,
        email: playerEmail,
        checkedIn: true,
      );
      _showResult(true, '${playerEmail.split('@')[0]} checked in.');
    } catch (e) {
      _showResult(false, 'Unrecognized format.');
    }
  }

  void _showResult(bool success, String message) {
    setState(() {
      _lastResultSuccess = success;
      _lastResultMessage = message;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: Ui.body(
            size: 13,
            color: success ? Ui.onVolt : Ui.ink,
            weight: FontWeight.w600,
          ),
        ),
        backgroundColor: success ? Ui.green : Ui.red,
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
      backgroundColor: Ui.canvas,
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
                  Ui.pagePad, 12, Ui.pagePad, 0),
              child: UiPanel(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.close,
                      size: 32,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 10),
                    const Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiEyebrow('Ground control'),
                          UiGap(h: 2),
                          UiTitle('Scan ticket', size: 17, maxLines: 1),
                        ],
                      ),
                    ),
                    UiIconButton(
                      Icons.flashlight_on,
                      size: 32,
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
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(
                  color: _isProcessing ? Ui.muted : Ui.volt,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(Ui.rCard),
              ),
            ),
          ),

          // Bottom result banner
          Positioned(
            bottom: 24,
            left: Ui.pagePad,
            right: Ui.pagePad,
            child: SafeArea(
              top: false,
              child: UiPanel(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: UiTitle(
                            widget.matchTitle,
                            size: 17,
                            maxLines: 1,
                          ),
                        ),
                        const UiGap(w: 8),
                        UiTag(
                          _isProcessing
                              ? 'Processing'
                              : _lastResultSuccess == true
                                  ? 'Checked in'
                                  : _lastResultSuccess == false
                                      ? 'Invalid'
                                      : 'Ready',
                          tone: _isProcessing
                              ? UiTagTone.orange
                              : _lastResultSuccess == true
                                  ? UiTagTone.volt
                                  : _lastResultSuccess == false
                                      ? UiTagTone.red
                                      : UiTagTone.neutral,
                        ),
                      ],
                    ),
                    const UiGap(h: 6),
                    Text(
                      _lastResultMessage ??
                          (_isProcessing
                              ? 'Checking ticket…'
                              : 'Align the ticket QR code inside the frame.'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Ui.body(
                        size: 12,
                        color: _lastResultSuccess == false
                            ? Ui.red
                            : _isProcessing
                                ? Ui.heatTint
                                : Ui.muted,
                      ),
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
