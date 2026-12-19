import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../data/supabase_client.dart';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';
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
              backgroundColor: Ui.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Ui.rCard),
                side: const BorderSide(color: Ui.hairline),
              ),
              title: const UiTitle(
                'CANCEL MATCH?',
                size: 26,
                color: Ui.red,
              ),
              content: Text(
                joinedCount > 0
                    ? "WARNING: There are $joinedCount players booked. You must manually refund/notify them. Delete anyway?"
                    : "Are you sure you want to pull this match off the feed?",
                style: Ui.body(size: 13, color: Ui.muted),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: UiButton(
                        'NEVERMIND',
                        variant: UiButtonVariant.ghost,
                        height: 44,
                        onTap: () => Navigator.of(dialogContext).pop(false),
                      ),
                    ),
                    const UiGap(w: 10),
                    Expanded(
                      child: UiButton(
                        'YES',
                        variant: UiButtonVariant.dark,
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
              backgroundColor: Ui.red,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Error: ${errorMessage(e)}"),
              backgroundColor: Ui.red,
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
      backgroundColor: Ui.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Ui.rCard)),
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
                const UiEyebrow('MATCH SETTINGS'),
                const UiGap(h: 6),
                const UiTitle('ADJUST PRICING', size: 32),
                const UiGap(h: 20),

                // Locked specs panel
                UiPanel(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const UiEyebrow(
                            'MATCH FORMAT',
                            color: Ui.muted,
                          ),
                          const UiGap(h: 6),
                          UiTitle(lockedFormat, size: 22),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const UiEyebrow(
                            'LOCKED CAPACITY',
                            color: Ui.muted,
                          ),
                          const UiGap(h: 6),
                          UiTitle('$lockedSlots PLAYERS', size: 22),
                        ],
                      ),
                    ],
                  ),
                ),
                const UiGap(h: 10),
                Text(
                  "* Format and Capacity cannot be changed once a match is live. To change these, cancel the match and host a new one.",
                  style: Ui.body(
                    size: 11,
                    color: Ui.heatTint,
                    weight: FontWeight.w600,
                  ),
                ),
                const UiGap(h: 20),

                const UiEyebrow(
                  'NEW TICKET PRICE (RM)',
                  color: Ui.muted,
                ),
                const UiGap(h: 8),
                UiField(
                  controller: priceController,
                  hint: '20.00',
                  icon: Icons.sell_outlined,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
                const UiGap(h: 24),

                UiButton(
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
                            style: TextStyle(color: Ui.onVolt),
                          ),
                          backgroundColor: Ui.volt,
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
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Ui.pagePad,
                  14,
                  Ui.pagePad,
                  14,
                ),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const UiEyebrow('MANAGE GAMES'),
                          const UiGap(h: 4),
                          UiTitle(widget.fieldName, size: 27),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Pill Tab Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Ui.pagePad,
                  0,
                  Ui.pagePad,
                  14,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: UiChip(
                        'LIVE BATTLES',
                        selected: _activeTab == "LIVE",
                        height: 40,
                        onTap: () => setState(() => _activeTab = "LIVE"),
                      ),
                    ),
                    const UiGap(w: 10),
                    Expanded(
                      child: UiChip(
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
                          padding: const EdgeInsets.all(Ui.pagePad),
                          child: UiPanel(
                            child: const UiTitle(
                              'DATABASE ERROR',
                              size: 20,
                              color: Ui.red,
                            ),
                          ),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Ui.volt),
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
                        Ui.pagePad,
                        4,
                        Ui.pagePad,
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
      child: UiCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiTag(
                  date,
                  tone: isEnded ? UiTagTone.neutral : UiTagTone.orange,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    UiTag(
                      isEnded
                          ? 'MATCH COMPLETED'
                          : '$joinedCount / $slots BOOKED',
                      tone: isEnded ? UiTagTone.neutral : UiTagTone.volt,
                    ),
                    if (!isEnded && totalEarned > 0) ...[
                      const UiGap(h: 6),
                      UiTag(
                        '+ RM ${totalEarned.toStringAsFixed(2)} PENDING',
                        tone: UiTagTone.orange,
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const UiGap(h: 14),
            UiNumber(
              time,
              size: 40,
              color: isEnded ? Ui.muted : Ui.ink,
            ),
            const UiGap(h: 6),
            Text(
              '$format BATTLE',
              style: Ui.eyebrow(color: Ui.muted),
            ),

            if (!isEnded) ...[
              const UiGap(h: 14),
              UiProgress(slots > 0 ? joinedCount / slots : 0.0),
              const UiGap(h: 16),
              Row(
                children: [
                  Expanded(
                    child: UiButton(
                      'EDIT PRICING',
                      variant: UiButtonVariant.dark,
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
                  const UiGap(w: 10),
                  Expanded(
                    child: UiButton(
                      'CANCEL MATCH',
                      variant: UiButtonVariant.ghost,
                      height: 44,
                      onTap: () => _deleteMatch(context, matchId, joinedCount),
                    ),
                  ),
                ],
              ),
              const UiGap(h: 10),
              UiButton(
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
              const UiGap(h: 16),
              UiPanel(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UiEyebrow(
                          isPaid ? 'FUNDS SETTLED' : 'READY FOR PAYOUT',
                          color: isPaid ? Ui.muted : Ui.volt,
                        ),
                        const UiGap(h: 6),
                        UiNumber(
                          'RM ${totalEarned.toStringAsFixed(2)}',
                          size: 30,
                          color: isPaid ? Ui.muted : Ui.volt,
                        ),
                      ],
                    ),
                    if (isPaid)
                      const Icon(
                        Icons.check_circle,
                        color: Ui.volt,
                        size: 28,
                      )
                    else
                      const UiTag('PENDING ADMIN', tone: UiTagTone.orange),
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
        padding: const EdgeInsets.all(Ui.pagePad),
        child: UiPanel(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _activeTab == "LIVE"
                    ? Icons.event_busy_outlined
                    : Icons.inventory_2_outlined,
                size: 46,
                color: Ui.muted,
              ),
              const UiGap(h: 14),
              UiTitle(
                _activeTab == "LIVE" ? "NO LIVE GAMES." : "ARCHIVE EMPTY.",
                size: 22,
                color: Ui.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomAction(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 8, Ui.pagePad, 20),
      child: UiButton(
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
