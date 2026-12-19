import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/match_repository.dart';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';
import 'boarding_pass_screen.dart';
import 'player/payment_checkout_screen.dart';

class GameDetailsScreen extends StatefulWidget {
  final String matchId;
  final JomBolaUser user;

  const GameDetailsScreen({
    super.key,
    required this.matchId,
    required this.user,
  });

  @override
  _GameDetailsScreenState createState() => _GameDetailsScreenState();
}

class _GameDetailsScreenState extends State<GameDetailsScreen> {
  final bool _isJoining = false;
  int _streamKey = 0;

  String _cap(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  String _teamLabel(String team) {
    if (team.toUpperCase().contains('ORANGE')) return 'Squad Orange';
    return 'Squad Blue';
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

  void _showPositionSelector(Map<String, dynamic> matchData) {
    List joined = matchData['joinedPlayers'] ?? [];
    Map<String, dynamic> caps = matchData['positionCaps'] ??
        {'ATTACKER': 10, 'MIDFIELDER': 10, 'DEFENDER': 10, 'GOALKEEPER': 4};

    double matchPrice = (matchData['pricePerPlayer'] ?? 15.0).toDouble();

    showModalBottomSheet(
      context: context,
      backgroundColor: Ui.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Ui.rCard)),
      ),
      builder: (BuildContext modalContext) {
        String selectedTeam = "SQUAD BLUE";

        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            int attCount = joined
                .where((p) =>
                    p is Map &&
                    p['position'] == 'ATTACKER' &&
                    p['team'] == selectedTeam)
                .length;
            int midCount = joined
                .where((p) =>
                    p is Map &&
                    p['position'] == 'MIDFIELDER' &&
                    p['team'] == selectedTeam)
                .length;
            int defCount = joined
                .where((p) =>
                    p is Map &&
                    p['position'] == 'DEFENDER' &&
                    p['team'] == selectedTeam)
                .length;
            int gkCount = joined
                .where((p) =>
                    p is Map &&
                    p['position'] == 'GOALKEEPER' &&
                    p['team'] == selectedTeam)
                .length;

            int maxAtt = ((caps['ATTACKER'] ?? 10) / 2).floor();
            int maxMid = ((caps['MIDFIELDER'] ?? 10) / 2).floor();
            int maxDef = ((caps['DEFENDER'] ?? 10) / 2).floor();
            int maxGk = ((caps['GOALKEEPER'] ?? 4) / 2).floor();

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    Ui.pagePad, 4, Ui.pagePad, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const UiEyebrow('Step 1 of 3'),
                    const UiGap(h: 4),
                    const UiTitle("Choose squad & position", size: 19),
                    const UiGap(h: 16),
                    UiSegmented<String>(
                      options: const ['SQUAD BLUE', 'SQUAD ORANGE'],
                      value: selectedTeam,
                      labelOf: _teamLabel,
                      onChanged: (val) =>
                          setModalState(() => selectedTeam = val),
                    ),
                    const UiGap(h: 14),
                    _buildRoleCheckoutButton(
                      modalContext,
                      "ATTACKER",
                      attCount,
                      maxAtt,
                      Ui.heat,
                      selectedTeam,
                      matchPrice,
                    ),
                    const UiGap(h: 8),
                    _buildRoleCheckoutButton(
                      modalContext,
                      "MIDFIELDER",
                      midCount,
                      maxMid,
                      Ui.green,
                      selectedTeam,
                      matchPrice,
                    ),
                    const UiGap(h: 8),
                    _buildRoleCheckoutButton(
                      modalContext,
                      "DEFENDER",
                      defCount,
                      maxDef,
                      Ui.squadBlue,
                      selectedTeam,
                      matchPrice,
                    ),
                    const UiGap(h: 8),
                    _buildRoleCheckoutButton(
                      modalContext,
                      "GOALKEEPER",
                      gkCount,
                      maxGk,
                      Ui.muted,
                      selectedTeam,
                      matchPrice,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRoleCheckoutButton(
    BuildContext modalContext,
    String role,
    int current,
    int max,
    Color themeColor,
    String selectedTeam,
    double matchPrice,
  ) {
    bool isFull = current >= max;

    return Opacity(
      opacity: isFull ? 0.45 : 1.0,
      child: Material(
        color: Ui.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Ui.rInner),
          side: const BorderSide(color: Ui.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            if (isFull) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    "Position full. Choose another.",
                    style: Ui.body(
                        size: 13, color: Ui.ink, weight: FontWeight.w500),
                  ),
                  backgroundColor: Ui.surface2,
                ),
              );
              return;
            }

            // 1. Close the Draft Room Sheet
            Navigator.pop(modalContext);

            // 2. Open the Transparent Checkout Receipt Sheet & Wait for Result
            final paymentSuccess = await CheckoutUX.showCheckoutSheet(
              context: context,
              pitchPrice: matchPrice,
              matchId: widget.matchId,
              user: widget.user,
              selectedTeam: selectedTeam,
              selectedPosition: role,
            );

            // 3. Handle the Result
            if (paymentSuccess == true && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    "Payment confirmed. Added to ${_teamLabel(selectedTeam)}.",
                    style: Ui.body(
                        size: 13, color: Ui.ink, weight: FontWeight.w600),
                  ),
                  backgroundColor: Ui.green,
                ),
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: themeColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const UiGap(w: 10),
                    Text(
                      _cap(role),
                      style: Ui.body(
                        size: 14,
                        color: isFull ? Ui.muted : Ui.ink,
                        weight: FontWeight.w600,
                      ).copyWith(
                        decoration: isFull
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                  ],
                ),
                UiTag(
                  "$current / $max",
                  tone: isFull ? UiTagTone.red : UiTagTone.neutral,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return Padding(
      padding: const EdgeInsets.all(Ui.pagePad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UiIconButton(
                Icons.arrow_back,
                onTap: () => Navigator.pop(context),
              ),
              const UiGap(w: 10),
              const UiTitle('Match details', size: 15),
            ],
          ),
          const UiGap(h: 20),
          const UiSkeleton(width: 220, height: 24, radius: 6),
          const UiGap(h: 8),
          const UiSkeleton(width: 180, height: 12, radius: 4),
          const UiGap(h: 20),
          for (int i = 0; i < 4; i++) ...[
            const UiSkeleton(height: 14, radius: 4),
            const UiGap(h: 16),
          ],
          const UiGap(h: 12),
          const UiSkeleton(height: 44, radius: 8),
          const UiGap(h: 10),
          const UiSkeleton(height: 44, radius: 8),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: KeyedSubtree(
            key: ValueKey(_streamKey),
            child: StreamBuilder<Map<String, dynamic>?>(
              stream: MatchRepository.watchMatch(widget.matchId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(Ui.pagePad),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            UiIconButton(
                              Icons.arrow_back,
                              onTap: () => Navigator.pop(context),
                            ),
                            const UiGap(w: 10),
                            const UiTitle('Match details', size: 15),
                          ],
                        ),
                        const UiGap(h: 20),
                        UiErrorBanner(
                          message: "Couldn't load match details",
                          detail: 'Check your connection and try again.',
                          onRetry: () => setState(() => _streamKey++),
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return _buildLoadingSkeleton();
                }

                var matchData = snapshot.data!;
                List joined = matchData['joinedPlayers'] ?? [];
                List checkedInEmails = matchData['checkedInEmails'] ?? [];
                int slots = matchData['totalSlots'] ?? 10;
                int teamMax = (slots / 2).floor();
                bool isFull = joined.length >= slots;

                double matchPrice =
                    (matchData['pricePerPlayer'] ?? 0).toDouble();
                double totalEstimate = matchPrice + 1.00 + 1.50;

                String fieldName =
                    (matchData['fieldName'] ?? "Arena").toString();
                String matchFormat =
                    (matchData['matchFormat'] ?? "5v5").toString();
                String dateStr = (matchData['date'] ?? "TBA").toString();
                String timeStr = (matchData['time'] ?? "TBA").toString();
                String displayLocation = (matchData['location'] ??
                        matchData['city'] ??
                        matchData['address'] ??
                        matchData['area'] ??
                        'Location TBA')
                    .toString();
                List<dynamic> facilities = matchData['facilities'] ?? [];

                bool alreadyJoined = joined.any((player) {
                  if (player is Map) {
                    return player['email'] == widget.user.email;
                  }
                  if (player is String) return player == widget.user.email;
                  return false;
                });

                List blueSquad = joined
                    .where((p) =>
                        (p is Map && p['team'] != 'SQUAD ORANGE') ||
                        p is String)
                    .toList();
                List orangeSquad = joined
                    .where((p) => p is Map && p['team'] == 'SQUAD ORANGE')
                    .toList();

                return Stack(
                  children: [
                    Column(
                      children: [
                        // ---- Header Row ----
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                              Ui.pagePad, 10, Ui.pagePad, 0),
                          child: Row(
                            children: [
                              UiIconButton(
                                Icons.arrow_back,
                                size: 32,
                                onTap: () => Navigator.pop(context),
                              ),
                              const UiGap(w: 10),
                              const Expanded(
                                child: UiTitle('Match details', size: 15),
                              ),
                              UiTag(matchFormat, tone: UiTagTone.neutral),
                            ],
                          ),
                        ),

                        // ---- Scrollable Body ----
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(
                                Ui.pagePad, 14, Ui.pagePad, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                UiTitle(fieldName, size: 24),
                                const UiGap(h: 4),
                                Text(
                                  '$displayLocation · $dateStr · $timeStr',
                                  style: Ui.body(size: 12, color: Ui.muted),
                                ),
                                const UiGap(h: 16),

                                // ---- Facts Hairline List ----
                                Container(
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      top: BorderSide(color: Ui.hairline),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      _buildFactRow(
                                        'Price per player',
                                        'RM${matchPrice.toStringAsFixed(2)}',
                                      ),
                                      _buildFactRow(
                                        'Slots',
                                        '${joined.length} / $slots filled',
                                      ),
                                      _buildFactRow(
                                        'Format',
                                        '$matchFormat · 2 squads',
                                      ),
                                      _buildFactRow(
                                        'Facilities',
                                        facilities.isEmpty
                                            ? 'Standard pitch'
                                            : facilities
                                                .map((f) => _cap(f.toString()))
                                                .join(' · '),
                                      ),
                                      InkWell(
                                        onTap: () => _launchGPS(
                                            context, matchData['mapLink']),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 11),
                                          decoration: const BoxDecoration(
                                            border: Border(
                                              bottom: BorderSide(
                                                  color: Ui.hairline),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Directions',
                                                style: Ui.body(
                                                  size: 13,
                                                  color: Ui.muted,
                                                ),
                                              ),
                                              Text(
                                                'Open map',
                                                style: Ui.body(
                                                  size: 13,
                                                  color: Ui.squadBlueTint,
                                                  weight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const UiGap(h: 20),
                                _buildSquadSection(
                                  teamName: "Squad Blue",
                                  titleColor: Ui.squadBlueTint,
                                  squad: blueSquad,
                                  maxSlots: teamMax,
                                  checkedInEmails: checkedInEmails,
                                  canJoin: !alreadyJoined && !isFull,
                                  onOpenSlotTap: () =>
                                      _showPositionSelector(matchData),
                                ),

                                const UiGap(h: 16),
                                _buildSquadSection(
                                  teamName: "Squad Orange",
                                  titleColor: Ui.squadOrangeTint,
                                  squad: orangeSquad,
                                  maxSlots: teamMax,
                                  checkedInEmails: checkedInEmails,
                                  canJoin: !alreadyJoined && !isFull,
                                  onOpenSlotTap: () =>
                                      _showPositionSelector(matchData),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // ---- Sticky Footer Bar ----
                        Container(
                          padding: const EdgeInsets.fromLTRB(
                              Ui.pagePad, 12, Ui.pagePad, 16),
                          decoration: const BoxDecoration(
                            color: Ui.canvas,
                            border: Border(
                              top: BorderSide(color: Ui.hairline),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (alreadyJoined) ...[
                                Row(
                                  children: [
                                    const UiTag(
                                      "You're in",
                                      tone: UiTagTone.volt,
                                    ),
                                    const UiGap(w: 8),
                                    Expanded(
                                      child: Text(
                                        'Paid · confirmed',
                                        style: Ui.body(
                                          size: 12,
                                          color: Ui.muted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const UiGap(h: 10),
                                UiButton(
                                  'View ticket',
                                  variant: UiButtonVariant.ghost,
                                  height: 48,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => BoardingPassScreen(
                                        matchId: widget.matchId,
                                        matchData: matchData,
                                        user: widget.user,
                                      ),
                                    ),
                                  ),
                                ),
                              ] else ...[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Total with fees (FPX RM1 + fee RM1.50)',
                                        style: Ui.body(
                                          size: 12,
                                          color: Ui.muted,
                                        ),
                                      ),
                                    ),
                                    const UiGap(w: 8),
                                    UiNumber(
                                      'RM${totalEstimate.toStringAsFixed(2)}',
                                      size: 18,
                                    ),
                                  ],
                                ),
                                const UiGap(h: 10),
                                UiButton(
                                  isFull ? 'Match full' : 'Join match',
                                  height: 48,
                                  variant: isFull
                                      ? UiButtonVariant.dark
                                      : UiButtonVariant.primary,
                                  onTap: isFull
                                      ? null
                                      : () => _showPositionSelector(matchData),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_isJoining)
                      Container(
                        color: Ui.canvas.withValues(alpha: 0.8),
                        child: const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Ui.ink,
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFactRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ui.hairline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Ui.body(size: 13, color: Ui.muted)),
          const UiGap(w: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: Ui.body(
                size: 13,
                color: Ui.ink,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSquadSection({
    required String teamName,
    required Color titleColor,
    required List squad,
    required int maxSlots,
    required List checkedInEmails,
    required bool canJoin,
    required VoidCallback onOpenSlotTap,
  }) {
    final openSlots = (maxSlots - squad.length).clamp(0, maxSlots);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            UiTitle(teamName, size: 15, color: titleColor),
            Text(
              '${squad.length} / $maxSlots',
              style: Ui.body(
                size: 11,
                color: Ui.dim,
                weight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const UiGap(h: 6),
        if (squad.isEmpty && openSlots == 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'No players yet',
              style: Ui.body(size: 12, color: Ui.muted),
            ),
          )
        else ...[
          ...squad.asMap().entries.map((entry) {
            final playerData = entry.value;

            String name = "Player";
            String position = "Any";
            String email = "";

            if (playerData is Map) {
              email = (playerData['email'] ?? '').toString();
              name = (playerData['name'] ?? playerData['email'] ?? 'Player')
                  .toString();
              if (name.contains('@')) name = name.split('@')[0];
              position = _cap((playerData['position'] ?? 'Any').toString());
            } else if (playerData is String) {
              email = playerData;
              name = playerData.split('@')[0];
            }

            final isCheckedIn =
                email.isNotEmpty && checkedInEmails.contains(email);
            final initial =
                name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'P';

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  UiAvatar(initial, size: 28),
                  const UiGap(w: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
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
                          '$position · ${isCheckedIn ? 'checked in' : 'joined'}',
                          style: Ui.body(size: 11, color: Ui.muted),
                        ),
                      ],
                    ),
                  ),
                  UiTag(
                    isCheckedIn ? 'Checked in' : 'Joined',
                    tone: isCheckedIn ? UiTagTone.volt : UiTagTone.neutral,
                  ),
                ],
              ),
            );
          }),
          if (openSlots > 0)
            InkWell(
              onTap: canJoin ? onOpenSlotTap : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const UiAvatar('+', ghost: true, size: 28),
                    const UiGap(w: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            openSlots == 1
                                ? "Open slot"
                                : "$openSlots open slots",
                            style: Ui.body(
                              size: 13,
                              color: Ui.muted,
                              weight: FontWeight.w500,
                            ),
                          ),
                          const UiGap(h: 1),
                          Text(
                            canJoin ? 'Tap to pick position' : '—',
                            style: Ui.body(size: 11, color: Ui.dim),
                          ),
                        ],
                      ),
                    ),
                    Text('—', style: Ui.body(size: 11, color: Ui.dim)),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

// ========================================================
// THE CHECKOUT UX ENGINE (Matchday Receipt Sheet)
// ========================================================
class CheckoutUX {
  static String _cap(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  static String _teamLabel(String team) {
    if (team.toUpperCase().contains('ORANGE')) return 'Squad Orange';
    return 'Squad Blue';
  }

  static Future<bool?> showCheckoutSheet({
    required BuildContext context,
    required double pitchPrice,
    required String matchId,
    required JomBolaUser user,
    required String selectedTeam,
    required String selectedPosition,
  }) async {
    const double toyyibPayFee = 1.00;
    const double jombolaPlayerFee = 1.50;
    final double totalToPay = pitchPrice + toyyibPayFee + jombolaPlayerFee;

    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Ui.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Ui.rCard)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Ui.pagePad, 4, Ui.pagePad, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const UiEyebrow('Step 2 of 3'),
                const UiGap(h: 4),
                const UiTitle("Payment breakdown", size: 19),
                const UiGap(h: 12),
                Row(
                  children: [
                    UiTag(
                      _teamLabel(selectedTeam),
                      tone: selectedTeam.toUpperCase().contains("BLUE")
                          ? UiTagTone.blue
                          : UiTagTone.squadOrange,
                    ),
                    const UiGap(w: 8),
                    UiTag(_cap(selectedPosition)),
                  ],
                ),
                const UiGap(h: 14),
                UiCard(
                  padding:
                      const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
                  child: Column(
                    children: [
                      _buildReceiptRow(
                        "Match ticket",
                        "RM${pitchPrice.toStringAsFixed(2)}",
                      ),
                      _buildReceiptRow(
                        "FPX gateway",
                        "RM${toyyibPayFee.toStringAsFixed(2)}",
                      ),
                      _buildReceiptRow(
                        "JomBola fee",
                        "RM${jombolaPlayerFee.toStringAsFixed(2)}",
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Total",
                              style: Ui.body(
                                size: 13,
                                color: Ui.ink,
                                weight: FontWeight.w600,
                              ),
                            ),
                            UiNumber(
                              "RM${totalToPay.toStringAsFixed(2)}",
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const UiGap(h: 16),
                UiButton(
                  "Pay RM${totalToPay.toStringAsFixed(2)}",
                  height: 48,
                  onTap: () async {
                    final result = await Navigator.push<bool>(
                      sheetContext,
                      MaterialPageRoute(
                        builder: (_) => PaymentCheckoutScreen(
                          matchId: matchId,
                          user: user,
                          selectedTeam: selectedTeam,
                          selectedPosition: selectedPosition,
                          price: pitchPrice,
                        ),
                      ),
                    );

                    if (sheetContext.mounted) {
                      Navigator.pop(sheetContext, result == true);
                    }
                  },
                ),
                const UiGap(h: 8),
                Center(
                  child: Text(
                    "FPX · DuitNow QR · Secured by ToyyibPay",
                    style: Ui.body(size: 11, color: Ui.dim),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _buildReceiptRow(String label, String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ui.hairline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Ui.body(size: 13, color: Ui.muted)),
          Text(
            amount,
            style: Ui.body(
              size: 13,
              color: Ui.ink,
              weight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
