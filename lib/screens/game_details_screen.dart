import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/match_repository.dart';
import '../../models/user_model.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';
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
      backgroundColor: Volt.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Volt.rCard)),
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
                    const VoltEyebrow('STEP 1 OF 3'),
                    const VoltGap(h: 6),
                    const VoltTitle("DRAFT ROOM", size: 34),
                    const VoltGap(h: 18),
                    Row(
                      children: [
                        Expanded(
                          child: VoltChip(
                            "SQUAD BLUE",
                            height: 42,
                            selected: selectedTeam == "SQUAD BLUE",
                            onTap: () =>
                                setModalState(() => selectedTeam = "SQUAD BLUE"),
                          ),
                        ),
                        const VoltGap(w: 10),
                        Expanded(
                          child: VoltChip(
                            "SQUAD ORANGE",
                            height: 42,
                            selected: selectedTeam == "SQUAD ORANGE",
                            onTap: () => setModalState(
                                () => selectedTeam = "SQUAD ORANGE"),
                          ),
                        ),
                      ],
                    ),
                    const VoltGap(h: 18),
                    _buildRoleCheckoutButton(
                      modalContext,
                      "ATTACKER",
                      attCount,
                      maxAtt,
                      Volt.heat,
                      selectedTeam,
                      matchPrice,
                    ),
                    const VoltGap(h: 10),
                    _buildRoleCheckoutButton(
                      modalContext,
                      "MIDFIELDER",
                      midCount,
                      maxMid,
                      Volt.volt,
                      selectedTeam,
                      matchPrice,
                    ),
                    const VoltGap(h: 10),
                    _buildRoleCheckoutButton(
                      modalContext,
                      "DEFENDER",
                      defCount,
                      maxDef,
                      Volt.squadBlue,
                      selectedTeam,
                      matchPrice,
                    ),
                    const VoltGap(h: 10),
                    _buildRoleCheckoutButton(
                      modalContext,
                      "GOALKEEPER",
                      gkCount,
                      maxGk,
                      Volt.muted,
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
        color: Volt.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Volt.rInner),
          side: const BorderSide(color: Volt.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            if (isFull) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    "POSITION FULL. CHOOSE ANOTHER.",
                    style: Volt.body(
                        size: 12.5, color: Volt.ink, weight: FontWeight.w800),
                  ),
                  backgroundColor: Volt.surface2,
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
                    style: Volt.body(
                        size: 12.5, color: Volt.ink, weight: FontWeight.w800),
                  ),
                  backgroundColor: Volt.green,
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
                    const VoltGap(w: 12),
                    Text(
                      role,
                      style: Volt.display(
                        size: 20,
                        color: isFull ? Volt.muted : Volt.ink,
                        height: 1.0,
                      ).copyWith(
                        decoration: isFull
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                  ],
                ),
                VoltTag(
                  "$current / $max",
                  tone: isFull ? VoltTagTone.orange : VoltTagTone.neutral,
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
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: Stack(
            children: [
              StreamBuilder<Map<String, dynamic>?>(
                stream: MatchRepository.watchMatch(widget.matchId),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: Volt.volt),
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
                                      Volt.volt.withValues(alpha: 0.13),
                                      Volt.canvas.withValues(alpha: 0.0),
                                    ],
                                    stops: const [0.0, 0.65],
                                  ),
                                  border: const Border(
                                    bottom: BorderSide(color: Volt.hairline),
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
                                          style: Volt.display(
                                            size: 146,
                                            color: Volt.volt
                                                .withValues(alpha: 0.08),
                                            height: 0.95,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          Volt.pagePad, 14, Volt.pagePad, 22),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              VoltIconButton(
                                                Icons.arrow_back,
                                                onTap: () =>
                                                    Navigator.pop(context),
                                              ),
                                              VoltTag(
                                                alreadyJoined
                                                    ? "YOU'RE IN"
                                                    : (isFull
                                                        ? "MATCH FULL"
                                                        : "${joined.length} SLOTS TAKEN"),
                                                tone: isFull && !alreadyJoined
                                                    ? VoltTagTone.orange
                                                    : VoltTagTone.volt,
                                              ),
                                            ],
                                          ),
                                          const VoltGap(h: 24),
                                          VoltTitle(fieldName, size: 46),
                                          const VoltGap(h: 8),
                                          RichText(
                                            text: TextSpan(
                                              style: Volt.body(
                                                size: 10.5,
                                                color: Volt.muted,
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
                                                      color: Volt.volt),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const VoltGap(h: 16),
                                          Wrap(
                                            spacing: 7,
                                            runSpacing: 7,
                                            children: [
                                              GestureDetector(
                                                onTap: () => _launchGPS(
                                                    context,
                                                    matchData['mapLink']),
                                                child: const VoltTag(
                                                  "GET DIRECTIONS",
                                                  tone: VoltTagTone.blue,
                                                ),
                                              ),
                                              ...facilities.map(
                                                (f) => VoltTag(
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
                                    horizontal: Volt.pagePad),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const VoltGap(h: 20),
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
                                            const VoltEyebrow('PER TICKET',
                                                color: Volt.volt),
                                            const VoltGap(h: 6),
                                            VoltNumber('RM$priceCompact',
                                                size: 54, color: Volt.ink),
                                          ],
                                        ),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            VoltNumber('$slots',
                                                size: 30, color: Volt.ink),
                                            const VoltGap(h: 4),
                                            Text(
                                              'TOTAL SLOTS',
                                              style: Volt.body(
                                                size: 9,
                                                color: Volt.muted,
                                                weight: FontWeight.w800,
                                                letterSpacing: 1.6,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),

                                    const VoltGap(h: 24),
                                    VoltSectionHeader(
                                      'SQUAD LIST',
                                      trailing: '${joined.length} / $slots IN',
                                    ),
                                    const VoltGap(h: 12),

                                    _buildSquadPanel(
                                      teamName: "SQUAD BLUE",
                                      titleColor: Volt.squadBlueTint,
                                      tagTone: VoltTagTone.blue,
                                      avatarColor: Volt.volt,
                                      squad: blueSquad,
                                      maxSlots: teamMax,
                                      checkedInEmails: checkedInEmails,
                                      canJoin: !alreadyJoined && !isFull,
                                      onOpenSlotTap: () =>
                                          _showPositionSelector(matchData),
                                    ),
                                    const VoltGap(h: 12),
                                    _buildSquadPanel(
                                      teamName: "SQUAD ORANGE",
                                      titleColor: Volt.squadOrangeTint,
                                      tagTone: VoltTagTone.orange,
                                      avatarColor: Volt.heatTint,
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
                            Volt.pagePad, 12, Volt.pagePad, 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Volt.canvas.withValues(alpha: 0.0),
                              Volt.canvas,
                            ],
                            stops: const [0.0, 0.35],
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            VoltButton(
                              alreadyJoined
                                  ? "YOU ARE IN"
                                  : (isFull ? "MATCH FULL" : "SECURE SPOT"),
                              arrow: !alreadyJoined && !isFull,
                              height: 58,
                              variant: (alreadyJoined || isFull)
                                  ? VoltButtonVariant.dark
                                  : VoltButtonVariant.primary,
                              onTap: (alreadyJoined || isFull)
                                  ? null
                                  : () => _showPositionSelector(matchData),
                            ),
                            const VoltGap(h: 10),
                            Text(
                              'RM$priceCompact TICKET + RM1.00 FPX + RM1.50 FEE = RM${totalEstimate.toStringAsFixed(2)}',
                              textAlign: TextAlign.center,
                              style: Volt.body(
                                size: 9,
                                color: Volt.muted,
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
                  color: Volt.canvas.withValues(alpha: 0.8),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          color: Volt.volt,
                          strokeWidth: 4,
                        ),
                        const VoltGap(h: 20),
                        Text(
                          "SECURING SPOT...",
                          style: Volt.eyebrow(color: Volt.ink),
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
    required VoltTagTone tagTone,
    required Color avatarColor,
    required List squad,
    required int maxSlots,
    required List checkedInEmails,
    required bool canJoin,
    required VoidCallback onOpenSlotTap,
  }) {
    final openSlots = (maxSlots - squad.length).clamp(0, maxSlots);

    return VoltPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              VoltTitle(teamName, size: 18, color: titleColor),
              VoltTag("${squad.length} / $maxSlots", tone: tagTone),
            ],
          ),
          const VoltGap(h: 10),
          if (squad.isEmpty && openSlots == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                "AWAITING RECRUITS...",
                style: Volt.body(
                  size: 11,
                  color: Volt.muted,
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
                      : const Border(top: BorderSide(color: Volt.hairline)),
                ),
                child: Row(
                  children: [
                    VoltAvatar(initial, color: avatarColor),
                    const VoltGap(w: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Volt.body(
                              size: 13,
                              color: Volt.ink,
                              weight: FontWeight.w700,
                            ),
                          ),
                          const VoltGap(h: 2),
                          Text(
                            '${position.toUpperCase()} · #${(index + 1).toString().padLeft(2, '0')}',
                            style: Volt.body(
                              size: 9,
                              color: Volt.muted,
                              weight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    VoltTag(
                      isCheckedIn ? 'CHECKED IN' : 'JOINED',
                      tone:
                          isCheckedIn ? VoltTagTone.volt : VoltTagTone.neutral,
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
                        : const Border(top: BorderSide(color: Volt.hairline)),
                  ),
                  child: Row(
                    children: [
                      const VoltAvatar('+', ghost: true),
                      const VoltGap(w: 11),
                      Expanded(
                        child: Text(
                          openSlots == 1
                              ? "Open slot"
                              : "$openSlots open slots",
                          style: Volt.body(
                            size: 13,
                            color: Volt.muted,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      VoltOpenSlot(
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
      backgroundColor: Volt.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Volt.rCard)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const VoltEyebrow('STEP 2 OF 3'),
                const VoltGap(h: 6),
                const VoltTitle("PAYMENT BREAKDOWN", size: 32),
                const VoltGap(h: 16),
                Row(
                  children: [
                    VoltTag(
                      selectedTeam,
                      tone: selectedTeam.contains("BLUE")
                          ? VoltTagTone.blue
                          : VoltTagTone.orange,
                    ),
                    const VoltGap(w: 8),
                    VoltTag(selectedPosition),
                  ],
                ),
                const VoltGap(h: 18),
                VoltCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _buildReceiptRow(
                        "MATCH TICKET",
                        "RM ${pitchPrice.toStringAsFixed(2)}",
                        isHighlight: true,
                      ),
                      const VoltGap(h: 10),
                      _buildReceiptRow(
                        "JOMBOLA PLAYER FEE",
                        "RM ${jombolaPlayerFee.toStringAsFixed(2)}",
                      ),
                      const VoltGap(h: 10),
                      _buildReceiptRow(
                        "BANK GATEWAY (FPX)",
                        "RM ${toyyibPayFee.toStringAsFixed(2)}",
                      ),
                      const VoltGap(h: 16),
                      _buildDashedDivider(),
                      const VoltGap(h: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(bottom: 6),
                            child: VoltEyebrow("TOTAL", color: Volt.muted),
                          ),
                          VoltNumber(
                            "RM ${totalToPay.toStringAsFixed(2)}",
                            size: 46,
                            color: Volt.volt,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const VoltGap(h: 20),
                VoltButton(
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
                const VoltGap(h: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline,
                        size: 13, color: Volt.muted),
                    const VoltGap(w: 6),
                    Text(
                      "SECURED BY TOYYIBPAY & FPX",
                      style: Volt.body(
                        size: 9.5,
                        color: Volt.muted,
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
          style: Volt.body(
            size: 12.5,
            color: Volt.muted,
            weight: FontWeight.w600,
          ),
        ),
        Text(
          amount,
          style: Volt.body(
            size: 13,
            color: isHighlight ? Volt.ink : Volt.ink.withValues(alpha: 0.9),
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
                color: Volt.hairlineStrong,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        );
      },
    );
  }
}
