import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../data/supabase_client.dart';
import '../../models/user_model.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';
import '../staff/match_tracker_screen.dart';
import 'create_game_screen.dart';

class ManageGamesScreen extends StatefulWidget {
  final JomBolaUser user;
  final String fieldId;
  final String fieldName;

  const ManageGamesScreen({
    super.key,
    required this.user,
    required this.fieldId,
    required this.fieldName,
  });

  @override
  State<ManageGamesScreen> createState() => _ManageGamesScreenState();
}

class _ManageGamesScreenState extends State<ManageGamesScreen> {
  String _activeTab = "LIVE";

  // ==========================================
  // LOGIC ENGINES (Owner RBAC)
  // ==========================================

  Future<void> _deleteMatch(
    BuildContext context,
    String matchId,
    int joinedCount,
  ) async {
    bool confirm = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              backgroundColor: Volt.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Volt.rCard),
                side: const BorderSide(color: Volt.hairline),
              ),
              title: const VoltTitle(
                'CANCEL MATCH?',
                size: 26,
                color: Volt.red,
              ),
              content: Text(
                joinedCount > 0
                    ? "WARNING: There are $joinedCount players booked. You must manually refund/notify them. Delete anyway?"
                    : "Are you sure you want to pull this match off the feed?",
                style: Volt.body(size: 13, color: Volt.muted),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: VoltButton(
                        'NEVERMIND',
                        variant: VoltButtonVariant.ghost,
                        height: 44,
                        onTap: () => Navigator.of(dialogContext).pop(false),
                      ),
                    ),
                    const VoltGap(w: 10),
                    Expanded(
                      child: VoltButton(
                        'YES',
                        variant: VoltButtonVariant.dark,
                        height: 44,
                        onTap: () => Navigator.of(dialogContext).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ) ??
        false;

    if (confirm) {
      try {
        await MatchRepository.deleteMatch(matchId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("MATCH PURGED."),
              backgroundColor: Volt.red,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Error: ${errorMessage(e)}"),
              backgroundColor: Volt.red,
            ),
          );
        }
      }
    }
  }

  void _showEditMatchSheet(
    BuildContext context,
    String matchId,
    double currentPrice,
    int lockedSlots,
    String lockedFormat,
  ) {
    final priceController =
        TextEditingController(text: currentPrice.toStringAsFixed(2));

    showModalBottomSheet(
      context: context,
      backgroundColor: Volt.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Volt.rCard)),
      ),
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const VoltEyebrow('MATCH SETTINGS'),
                const VoltGap(h: 6),
                const VoltTitle('ADJUST PRICING', size: 32),
                const VoltGap(h: 20),

                // Locked specs panel
                VoltPanel(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const VoltEyebrow(
                            'MATCH FORMAT',
                            color: Volt.muted,
                          ),
                          const VoltGap(h: 6),
                          VoltTitle(lockedFormat, size: 22),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const VoltEyebrow(
                            'LOCKED CAPACITY',
                            color: Volt.muted,
                          ),
                          const VoltGap(h: 6),
                          VoltTitle('$lockedSlots PLAYERS', size: 22),
                        ],
                      ),
                    ],
                  ),
                ),
                const VoltGap(h: 10),
                Text(
                  "* Format and Capacity cannot be changed once a match is live. To change these, cancel the match and host a new one.",
                  style: Volt.body(
                    size: 11,
                    color: Volt.heatTint,
                    weight: FontWeight.w600,
                  ),
                ),
                const VoltGap(h: 20),

                const VoltEyebrow(
                  'NEW TICKET PRICE (RM)',
                  color: Volt.muted,
                ),
                const VoltGap(h: 8),
                VoltField(
                  controller: priceController,
                  hint: '20.00',
                  icon: Icons.sell_outlined,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
                const VoltGap(h: 24),

                VoltButton(
                  'UPDATE PRICING',
                  arrow: true,
                  height: 56,
                  onTap: () async {
                    double newPrice =
                        double.tryParse(priceController.text) ?? currentPrice;

                    // Only update the price!
                    await MatchRepository.updateMatch(matchId, {
                      'pricePerPlayer': newPrice,
                    });

                    if (mounted) {
                      Navigator.pop(sheetContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "PRICE UPDATED FOR NEW TICKETS.",
                            style: TextStyle(color: Volt.onVolt),
                          ),
                          backgroundColor: Volt.volt,
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // UI RENDERING
  // ==========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Volt.pagePad,
                  14,
                  Volt.pagePad,
                  14,
                ),
                child: Row(
                  children: [
                    VoltIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const VoltGap(w: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const VoltEyebrow('MANAGE GAMES'),
                          const VoltGap(h: 4),
                          VoltTitle(widget.fieldName, size: 27),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Pill Tab Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Volt.pagePad,
                  0,
                  Volt.pagePad,
                  14,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: VoltChip(
                        'LIVE BATTLES',
                        selected: _activeTab == "LIVE",
                        height: 40,
                        onTap: () => setState(() => _activeTab = "LIVE"),
                      ),
                    ),
                    const VoltGap(w: 10),
                    Expanded(
                      child: VoltChip(
                        'COMPLETED',
                        selected: _activeTab == "ARCHIVE",
                        height: 40,
                        onTap: () => setState(() => _activeTab = "ARCHIVE"),
                      ),
                    ),
                  ],
                ),
              ),

              // Data stream
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: MatchRepository.watchByField(widget.fieldId),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(Volt.pagePad),
                          child: VoltPanel(
                            child: const VoltTitle(
                              'DATABASE ERROR',
                              size: 20,
                              color: Volt.red,
                            ),
                          ),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Volt.volt),
                      );
                    }

                    var allMatches = snapshot.data ?? [];

                    var displayMatches = allMatches.where((data) {
                      bool isEnded = data['isEnded'] ?? false;
                      return _activeTab == "LIVE" ? !isEnded : isEnded;
                    }).toList();

                    if (displayMatches.isEmpty) return _buildEmptyState();

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        Volt.pagePad,
                        4,
                        Volt.pagePad,
                        16,
                      ),
                      itemCount: displayMatches.length,
                      itemBuilder: (context, index) {
                        var match = displayMatches[index];
                        return _buildOwnerMatchCard(
                          context,
                          match,
                          match['id'].toString(),
                        );
                      },
                    );
                  },
                ),
              ),

              if (_activeTab == "LIVE") _buildBottomAction(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOwnerMatchCard(
    BuildContext context,
    Map<String, dynamic> matchData,
    String matchId,
  ) {
    int joinedCount = (matchData['joinedPlayers'] ?? []).length;
    int slots = matchData['totalSlots'] ?? 10;
    double price = matchData['pricePerPlayer'] != null
        ? (matchData['pricePerPlayer'] as num).toDouble()
        : 0.0;

    String time = matchData['time'] ?? 'TBA';
    String date = matchData['date'] ?? 'TBA';
    String format = matchData['matchFormat'] ?? 'CUSTOM';
    bool isEnded = matchData['isEnded'] ?? false;

    Map<String, dynamic>? financials = matchData['financials'];
    double totalEarned = financials != null
        ? (financials['total_payable_to_owner'] ?? 0.0).toDouble()
        : 0.0;
    String payoutStatus = matchData['payoutStatus'] ?? 'unpaid';
    bool isPaid = payoutStatus == 'paid';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: VoltCard(
        watermark: format,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VoltTag(
                  date,
                  tone: isEnded ? VoltTagTone.neutral : VoltTagTone.orange,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    VoltTag(
                      isEnded
                          ? 'MATCH COMPLETED'
                          : '$joinedCount / $slots BOOKED',
                      tone: isEnded ? VoltTagTone.neutral : VoltTagTone.volt,
                    ),
                    if (!isEnded && totalEarned > 0) ...[
                      const VoltGap(h: 6),
                      VoltTag(
                        '+ RM ${totalEarned.toStringAsFixed(2)} PENDING',
                        tone: VoltTagTone.orange,
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const VoltGap(h: 14),
            VoltNumber(
              time,
              size: 40,
              color: isEnded ? Volt.muted : Volt.ink,
            ),
            const VoltGap(h: 6),
            Text(
              '$format BATTLE',
              style: Volt.eyebrow(color: Volt.muted),
            ),

            if (!isEnded) ...[
              const VoltGap(h: 14),
              VoltProgress(slots > 0 ? joinedCount / slots : 0.0),
              const VoltGap(h: 16),
              Row(
                children: [
                  Expanded(
                    child: VoltButton(
                      'EDIT PRICING',
                      variant: VoltButtonVariant.dark,
                      height: 44,
                      onTap: () => _showEditMatchSheet(
                        context,
                        matchId,
                        price,
                        slots,
                        format,
                      ),
                    ),
                  ),
                  const VoltGap(w: 10),
                  Expanded(
                    child: VoltButton(
                      'CANCEL MATCH',
                      variant: VoltButtonVariant.ghost,
                      height: 44,
                      onTap: () => _deleteMatch(context, matchId, joinedCount),
                    ),
                  ),
                ],
              ),
              const VoltGap(h: 10),
              VoltButton(
                'OPEN STAFF PORTAL',
                arrow: true,
                height: 46,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MatchTrackerScreen(
                      matchId: matchId,
                      matchTitle: widget.fieldName,
                    ),
                  ),
                ),
              ),
            ] else ...[
              const VoltGap(h: 16),
              VoltPanel(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        VoltEyebrow(
                          isPaid ? 'FUNDS SETTLED' : 'READY FOR PAYOUT',
                          color: isPaid ? Volt.muted : Volt.volt,
                        ),
                        const VoltGap(h: 6),
                        VoltNumber(
                          'RM ${totalEarned.toStringAsFixed(2)}',
                          size: 30,
                          color: isPaid ? Volt.muted : Volt.volt,
                        ),
                      ],
                    ),
                    if (isPaid)
                      const Icon(
                        Icons.check_circle,
                        color: Volt.volt,
                        size: 28,
                      )
                    else
                      const VoltTag('PENDING ADMIN', tone: VoltTagTone.orange),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Volt.pagePad),
        child: VoltPanel(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _activeTab == "LIVE"
                    ? Icons.event_busy_outlined
                    : Icons.inventory_2_outlined,
                size: 46,
                color: Volt.muted,
              ),
              const VoltGap(h: 14),
              VoltTitle(
                _activeTab == "LIVE" ? "NO LIVE GAMES." : "ARCHIVE EMPTY.",
                size: 22,
                color: Volt.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomAction(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Volt.pagePad, 8, Volt.pagePad, 20),
      child: VoltButton(
        'CREATE NEW GAME',
        arrow: true,
        height: 56,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CreateGameScreen(
              user: widget.user,
              fieldId: widget.fieldId,
              fieldName: widget.fieldName,
            ),
          ),
        ),
      ),
    );
  }
}
