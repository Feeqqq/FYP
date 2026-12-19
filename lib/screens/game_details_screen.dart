import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/match_repository.dart';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';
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

  String _formatPriceCompact(double price) {
    return price == price.roundToDouble()
        ? price.toInt().toString()
        : price.toStringAsFixed(2);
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
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const UiEyebrow('STEP 1 OF 3'),
                    const UiGap(h: 6),
                    const UiTitle("DRAFT ROOM", size: 34),
                    const UiGap(h: 18),
                    Row(
                      children: [
                        Expanded(
                          child: UiChip(
                            "SQUAD BLUE",
                            height: 42,
                            selected: selectedTeam == "SQUAD BLUE",
                            onTap: () =>
                                setModalState(() => selectedTeam = "SQUAD BLUE"),
                          ),
                        ),
                        const UiGap(w: 10),
                        Expanded(
                          child: UiChip(
                            "SQUAD ORANGE",
                            height: 42,
                            selected: selectedTeam == "SQUAD ORANGE",
                            onTap: () => setModalState(
                                () => selectedTeam = "SQUAD ORANGE"),
                          ),
                        ),
                      ],
                    ),
                    const UiGap(h: 18),
                    _buildRoleCheckoutButton(
                      modalContext,
                      "ATTACKER",
                      attCount,
                      maxAtt,
                      Ui.heat,
                      selectedTeam,
                      matchPrice,
                    ),
                    const UiGap(h: 10),
                    _buildRoleCheckoutButton(
                      modalContext,
                      "MIDFIELDER",
                      midCount,
                      maxMid,
                      Ui.volt,
                      selectedTeam,
                      matchPrice,
                    ),
                    const UiGap(h: 10),
                    _buildRoleCheckoutButton(
                      modalContext,
                      "DEFENDER",
                      defCount,
                      maxDef,
                      Ui.squadBlue,
                      selectedTeam,
                      matchPrice,
                    ),
                    const UiGap(h: 10),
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
                    "POSITION FULL. CHOOSE ANOTHER.",
                    style: Ui.body(
                        size: 12.5, color: Ui.ink, weight: FontWeight.w800),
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
                    "PAYMENT SECURED. DRAFTED TO $selectedTeam.",
                    style: Ui.body(
                        size: 12.5, color: Ui.ink, weight: FontWeight.w800),
                  ),
                  backgroundColor: Ui.green,
                ),
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: themeColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const UiGap(w: 12),
                    Text(
                      role,
                      style: Ui.display(
                        size: 20,
                        color: isFull ? Ui.muted : Ui.ink,
                        height: 1.0,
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
                  tone: isFull ? UiTagTone.orange : UiTagTone.neutral,
                ),
              ],
            ),
          ),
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
          child: Stack(
            children: [
              StreamBuilder<Map<String, dynamic>?>(
                stream: MatchRepository.watchMatch(widget.matchId),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: Ui.volt),
                    );
                  }

                  var matchData = snapshot.data!;
                  List joined = matchData['joinedPlayers'] ?? [];
                  List checkedInEmails = matchData['checkedInEmails'] ?? [];
                  int slots = matchData['totalSlots'] ?? 10;
                  int teamMax = (slots / 2).floor();
                  bool isFull = joined.length >= slots;

                  double matchPrice =
                      (matchData['pricePerPlayer'] ?? 0).toDouble();
                  String priceCompact = _formatPriceCompact(matchPrice);
                  double totalEstimate = matchPrice + 1.00 + 1.50;

                  String fieldName =
                      (matchData['fieldName'] ?? "ARENA").toString();
                  String matchFormat =
                      (matchData['matchFormat'] ?? "5V5").toString().toUpperCase();
                  String dateStr = (matchData['date'] ?? "TBA").toString();
                  String timeStr = (matchData['time'] ?? "TBA").toString();
                  String displayLocation = (matchData['location'] ??
                          matchData['city'] ??
                          matchData['address'] ??
                          matchData['area'] ??
                          'LOCATION TBA')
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
                      .where(
                          (p) => p is Map && p['team'] == 'SQUAD ORANGE')
                      .toList();

                  return Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ---- Hero Block ----
                              Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Ui.volt.withValues(alpha: 0.13),
                                      Ui.canvas.withValues(alpha: 0.0),
                                    ],
                                    stops: const [0.0, 0.65],
                                  ),
                                  border: const Border(
                                    bottom: BorderSide(color: Ui.hairline),
                                  ),
                                ),
                                child: Stack(
                                  clipBehavior: Clip.hardEdge,
                                  children: [
                                    Positioned(
                                      right: 4,
                                      top: 0,
                                      child: IgnorePointer(
                                        child: Text(
                                          matchFormat,
                                          style: Ui.display(
                                            size: 146,
                                            color: Ui.volt
                                                .withValues(alpha: 0.08),
                                            height: 0.95,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          Ui.pagePad, 14, Ui.pagePad, 22),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              UiIconButton(
                                                Icons.arrow_back,
                                                onTap: () =>
                                                    Navigator.pop(context),
                                              ),
                                              UiTag(
                                                alreadyJoined
                                                    ? "YOU'RE IN"
                                                    : (isFull
                                                        ? "MATCH FULL"
                                                        : "${joined.length} SLOTS TAKEN"),
                                                tone: isFull && !alreadyJoined
                                                    ? UiTagTone.orange
                                                    : UiTagTone.volt,
                                              ),
                                            ],
                                          ),
                                          const UiGap(h: 24),
                                          UiTitle(fieldName, size: 46),
                                          const UiGap(h: 8),
                                          RichText(
                                            text: TextSpan(
                                              style: Ui.body(
                                                size: 10.5,
                                                color: Ui.muted,
                                                weight: FontWeight.w800,
                                                letterSpacing: 1.5,
                                              ),
                                              children: [
                                                TextSpan(
                                                    text:
                                                        '${displayLocation.toUpperCase()} · '),
                                                TextSpan(
                                                  text:
                                                      '${dateStr.toUpperCase()} · ${timeStr.toUpperCase()}',
                                                  style: const TextStyle(
                                                      color: Ui.volt),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const UiGap(h: 16),
                                          Wrap(
                                            spacing: 7,
                                            runSpacing: 7,
                                            children: [
                                              GestureDetector(
                                                onTap: () => _launchGPS(
                                                    context,
                                                    matchData['mapLink']),
                                                child: const UiTag(
                                                  "GET DIRECTIONS",
                                                  tone: UiTagTone.blue,
                                                ),
                                              ),
                                              ...facilities.map(
                                                (f) => UiTag(
                                                  f.toString().toUpperCase(),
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

                              // ---- Content ----
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: Ui.pagePad),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const UiGap(h: 20),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const UiEyebrow('PER TICKET',
                                                color: Ui.volt),
                                            const UiGap(h: 6),
                                            UiNumber('RM$priceCompact',
                                                size: 54, color: Ui.ink),
                                          ],
                                        ),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            UiNumber('$slots',
                                                size: 30, color: Ui.ink),
                                            const UiGap(h: 4),
                                            Text(
                                              'TOTAL SLOTS',
                                              style: Ui.body(
                                                size: 9,
                                                color: Ui.muted,
                                                weight: FontWeight.w800,
                                                letterSpacing: 1.6,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),

                                    const UiGap(h: 24),
                                    UiSectionHeader(
                                      'SQUAD LIST',
                                      trailing: '${joined.length} / $slots IN',
                                    ),
                                    const UiGap(h: 12),

                                    _buildSquadPanel(
                                      teamName: "SQUAD BLUE",
                                      titleColor: Ui.squadBlueTint,
                                      tagTone: UiTagTone.blue,
                                      avatarColor: Ui.volt,
                                      squad: blueSquad,
                                      maxSlots: teamMax,
                                      checkedInEmails: checkedInEmails,
                                      canJoin: !alreadyJoined && !isFull,
                                      onOpenSlotTap: () =>
                                          _showPositionSelector(matchData),
                                    ),
                                    const UiGap(h: 12),
                                    _buildSquadPanel(
                                      teamName: "SQUAD ORANGE",
                                      titleColor: Ui.squadOrangeTint,
                                      tagTone: UiTagTone.orange,
                                      avatarColor: Ui.heatTint,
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
                            ],
                          ),
                        ),
                      ),

                      // ---- Sticky Footer CTA ----
                      Container(
                        padding: const EdgeInsets.fromLTRB(
                            Ui.pagePad, 12, Ui.pagePad, 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Ui.canvas.withValues(alpha: 0.0),
                              Ui.canvas,
                            ],
                            stops: const [0.0, 0.35],
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            UiButton(
                              alreadyJoined
                                  ? "YOU ARE IN"
                                  : (isFull ? "MATCH FULL" : "SECURE SPOT"),
                              arrow: !alreadyJoined && !isFull,
                              height: 58,
                              variant: (alreadyJoined || isFull)
                                  ? UiButtonVariant.dark
                                  : UiButtonVariant.primary,
                              onTap: (alreadyJoined || isFull)
                                  ? null
                                  : () => _showPositionSelector(matchData),
                            ),
                            const UiGap(h: 10),
                            Text(
                              'RM$priceCompact TICKET + RM1.00 FPX + RM1.50 FEE = RM${totalEstimate.toStringAsFixed(2)}',
                              textAlign: TextAlign.center,
                              style: Ui.body(
                                size: 9,
                                color: Ui.muted,
                                weight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              if (_isJoining)
                Container(
                  color: Ui.canvas.withValues(alpha: 0.8),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          color: Ui.volt,
                          strokeWidth: 4,
                        ),
                        const UiGap(h: 20),
                        Text(
                          "SECURING SPOT...",
                          style: Ui.eyebrow(color: Ui.ink),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSquadPanel({
    required String teamName,
    required Color titleColor,
    required UiTagTone tagTone,
    required Color avatarColor,
    required List squad,
    required int maxSlots,
    required List checkedInEmails,
    required bool canJoin,
    required VoidCallback onOpenSlotTap,
  }) {
    final openSlots = (maxSlots - squad.length).clamp(0, maxSlots);

    return UiPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              UiTitle(teamName, size: 18, color: titleColor),
              UiTag("${squad.length} / $maxSlots", tone: tagTone),
            ],
          ),
          const UiGap(h: 10),
          if (squad.isEmpty && openSlots == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                "AWAITING RECRUITS...",
                style: Ui.body(
                  size: 11,
                  color: Ui.muted,
                  weight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
            )
          else ...[
            ...squad.asMap().entries.map((entry) {
              final index = entry.key;
              final playerData = entry.value;

              String name = "PLAYER";
              String position = "ANY";
              String email = "";

              if (playerData is Map) {
                email = (playerData['email'] ?? '').toString();
                name = (playerData['name'] ?? playerData['email'] ?? 'PLAYER')
                    .toString();
                if (name.contains('@')) name = name.split('@')[0];
                position = (playerData['position'] ?? 'ANY').toString();
              } else if (playerData is String) {
                email = playerData;
                name = playerData.split('@')[0];
              }

              final isCheckedIn =
                  email.isNotEmpty && checkedInEmails.contains(email);
              final initial =
                  name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'P';

              return Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  border: index == 0
                      ? null
                      : const Border(top: BorderSide(color: Ui.hairline)),
                ),
                child: Row(
                  children: [
                    UiAvatar(initial, color: avatarColor),
                    const UiGap(w: 11),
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
                              weight: FontWeight.w700,
                            ),
                          ),
                          const UiGap(h: 2),
                          Text(
                            '${position.toUpperCase()} · #${(index + 1).toString().padLeft(2, '0')}',
                            style: Ui.body(
                              size: 9,
                              color: Ui.muted,
                              weight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    UiTag(
                      isCheckedIn ? 'CHECKED IN' : 'JOINED',
                      tone:
                          isCheckedIn ? UiTagTone.volt : UiTagTone.neutral,
                    ),
                  ],
                ),
              );
            }),
            if (openSlots > 0)
              GestureDetector(
                onTap: canJoin ? onOpenSlotTap : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    border: squad.isEmpty
                        ? null
                        : const Border(top: BorderSide(color: Ui.hairline)),
                  ),
                  child: Row(
                    children: [
                      const UiAvatar('+', ghost: true),
                      const UiGap(w: 11),
                      Expanded(
                        child: Text(
                          openSlots == 1
                              ? "Open slot"
                              : "$openSlots open slots",
                          style: Ui.body(
                            size: 13,
                            color: Ui.muted,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      UiOpenSlot(
                        label: canJoin ? 'Pick me' : 'Open slot',
                        onTap: canJoin ? onOpenSlotTap : null,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ========================================================
// THE CHECKOUT UX ENGINE (VOLT Receipt Sheet)
// ========================================================
class CheckoutUX {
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
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const UiEyebrow('STEP 2 OF 3'),
                const UiGap(h: 6),
                const UiTitle("PAYMENT BREAKDOWN", size: 32),
                const UiGap(h: 16),
                Row(
                  children: [
                    UiTag(
                      selectedTeam,
                      tone: selectedTeam.contains("BLUE")
                          ? UiTagTone.blue
                          : UiTagTone.orange,
                    ),
                    const UiGap(w: 8),
                    UiTag(selectedPosition),
                  ],
                ),
                const UiGap(h: 18),
                UiCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _buildReceiptRow(
                        "MATCH TICKET",
                        "RM ${pitchPrice.toStringAsFixed(2)}",
                        isHighlight: true,
                      ),
                      const UiGap(h: 10),
                      _buildReceiptRow(
                        "JOMBOLA PLAYER FEE",
                        "RM ${jombolaPlayerFee.toStringAsFixed(2)}",
                      ),
                      const UiGap(h: 10),
                      _buildReceiptRow(
                        "BANK GATEWAY (FPX)",
                        "RM ${toyyibPayFee.toStringAsFixed(2)}",
                      ),
                      const UiGap(h: 16),
                      _buildDashedDivider(),
                      const UiGap(h: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(bottom: 6),
                            child: UiEyebrow("TOTAL", color: Ui.muted),
                          ),
                          UiNumber(
                            "RM ${totalToPay.toStringAsFixed(2)}",
                            size: 46,
                            color: Ui.volt,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const UiGap(h: 20),
                UiButton(
                  "PAY RM ${totalToPay.toStringAsFixed(2)}",
                  arrow: true,
                  height: 58,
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
                const UiGap(h: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline,
                        size: 13, color: Ui.muted),
                    const UiGap(w: 6),
                    Text(
                      "SECURED BY TOYYIBPAY & FPX",
                      style: Ui.body(
                        size: 9.5,
                        color: Ui.muted,
                        weight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _buildReceiptRow(
    String label,
    String amount, {
    bool isHighlight = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Ui.body(
            size: 12.5,
            color: Ui.muted,
            weight: FontWeight.w600,
          ),
        ),
        Text(
          amount,
          style: Ui.body(
            size: 13,
            color: isHighlight ? Ui.ink : Ui.ink.withValues(alpha: 0.9),
            weight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  static Widget _buildDashedDivider() {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dashWidth = 6.0;
        const dashGap = 5.0;
        final count =
            (constraints.maxWidth / (dashWidth + dashGap)).floor().clamp(1, 80);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(
              width: dashWidth,
              height: 1.5,
              decoration: BoxDecoration(
                color: Ui.hairlineStrong,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        );
      },
    );
  }
}
