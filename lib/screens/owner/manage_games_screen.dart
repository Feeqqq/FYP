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
  String _activeTab = 'LIVE';
  int _streamKey = 0;

  void _openCreateGame(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateGameScreen(
          user: widget.user,
          fieldId: widget.fieldId,
          fieldName: widget.fieldName,
        ),
      ),
    );
  }

  // ==========================================
  // LOGIC ENGINES (Owner RBAC)
  // ==========================================

  Future<void> _deleteMatch(
    BuildContext context,
    String matchId,
    int joinedCount,
  ) async {
    final bool confirm = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              title: const UiTitle(
                'Cancel match?',
                size: 18,
                color: Ui.red,
              ),
              content: Text(
                joinedCount > 0
                    ? 'There are $joinedCount players booked. You must manually refund or notify them. Cancel anyway?'
                    : 'Are you sure you want to remove this match from the feed?',
                style: Ui.body(size: 13, color: Ui.muted),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: UiButton(
                        'Keep match',
                        variant: UiButtonVariant.ghost,
                        height: 40,
                        onTap: () => Navigator.of(dialogContext).pop(false),
                      ),
                    ),
                    const UiGap(w: 10),
                    Expanded(
                      child: UiButton(
                        'Cancel match',
                        variant: UiButtonVariant.dark,
                        height: 40,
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
              content: Text('Match cancelled.'),
              backgroundColor: Ui.red,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${errorMessage(e)}'),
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
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Ui.pagePad,
              4,
              Ui.pagePad,
              24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const UiEyebrow('Match settings'),
                const UiGap(h: 4),
                const UiTitle('Adjust pricing', size: 20),
                const UiGap(h: 16),

                // Locked specs panel
                UiPanel(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Match format',
                            style: Ui.body(size: 11, color: Ui.muted),
                          ),
                          const UiGap(h: 4),
                          UiTitle(lockedFormat, size: 17),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Locked capacity',
                            style: Ui.body(size: 11, color: Ui.muted),
                          ),
                          const UiGap(h: 4),
                          UiTitle('$lockedSlots players', size: 17),
                        ],
                      ),
                    ],
                  ),
                ),
                const UiGap(h: 8),
                Text(
                  'Format and capacity cannot be changed once a match is live. Cancel and create a new match to change them.',
                  style: Ui.body(size: 12, color: Ui.muted),
                ),
                const UiGap(h: 16),

                Text(
                  'New ticket price (RM)',
                  style: Ui.body(
                    size: 12,
                    color: Ui.muted,
                    weight: FontWeight.w500,
                  ),
                ),
                const UiGap(h: 6),
                UiField(
                  controller: priceController,
                  hint: '20.00',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
                const UiGap(h: 20),

                UiButton(
                  'Update pricing',
                  height: 48,
                  onTap: () async {
                    final double newPrice =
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
                            'Price updated for new tickets.',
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

  Widget _buildLoadingState() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Ui.pagePad),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Ui.hairline)),
        ),
        child: Column(
          children: List.generate(
            3,
            (_) => Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Ui.hairline)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      UiSkeleton(width: 110, height: 14),
                      UiSkeleton(width: 72, height: 22, radius: 6),
                    ],
                  ),
                  UiGap(h: 8),
                  UiSkeleton(width: 160, height: 11),
                  UiGap(h: 12),
                  UiSkeleton(height: 4),
                ],
              ),
            ),
          ),
        ),
      ),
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
                  12,
                  Ui.pagePad,
                  12,
                ),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const UiEyebrow('Manage games'),
                          const UiGap(h: 2),
                          UiTitle(widget.fieldName, size: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Segmented tab switch
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Ui.pagePad,
                  0,
                  Ui.pagePad,
                  14,
                ),
                child: UiSegmented<String>(
                  options: const ['LIVE', 'ARCHIVE'],
                  value: _activeTab,
                  labelOf: (v) => v == 'LIVE' ? 'Upcoming' : 'Completed',
                  onChanged: (v) => setState(() => _activeTab = v),
                ),
              ),

              // Data stream
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  key: ValueKey(_streamKey),
                  stream: MatchRepository.watchByField(widget.fieldId),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Ui.pagePad,
                          vertical: 8,
                        ),
                        child: Column(
                          children: [
                            UiErrorBanner(
                              message: "Couldn't load matches",
                              detail: 'Check your connection and try again.',
                              onRetry: () => setState(() => _streamKey++),
                            ),
                          ],
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildLoadingState();
                    }

                    final allMatches = snapshot.data ?? [];
                    final displayMatches = allMatches.where((data) {
                      final bool isEnded = data['isEnded'] ?? false;
                      return _activeTab == 'LIVE' ? !isEnded : isEnded;
                    }).toList();

                    if (displayMatches.isEmpty) {
                      return _buildEmptyState(context);
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        Ui.pagePad,
                        0,
                        Ui.pagePad,
                        16,
                      ),
                      itemCount: displayMatches.length,
                      itemBuilder: (context, index) {
                        final match = displayMatches[index];
                        return _buildOwnerMatchRow(
                          context,
                          match,
                          match['id'].toString(),
                          showTopBorder: index == 0,
                        );
                      },
                    );
                  },
                ),
              ),

              if (_activeTab == 'LIVE') _buildBottomAction(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOwnerMatchRow(
    BuildContext context,
    Map<String, dynamic> matchData,
    String matchId, {
    required bool showTopBorder,
  }) {
    final int joinedCount = (matchData['joinedPlayers'] ?? []).length;
    final int slots = matchData['totalSlots'] ?? 10;
    final double price = matchData['pricePerPlayer'] != null
        ? (matchData['pricePerPlayer'] as num).toDouble()
        : 0.0;

    final String time = (matchData['time'] ?? 'TBA').toString();
    final String date = (matchData['date'] ?? 'TBA').toString();
    final String format = (matchData['matchFormat'] ?? 'Custom').toString();
    final bool isEnded = matchData['isEnded'] ?? false;
    final bool isFull = slots > 0 && joinedCount >= slots;

    final Map<String, dynamic>? financials = matchData['financials'];
    final double totalEarned = financials != null
        ? (financials['total_payable_to_owner'] ?? 0.0).toDouble()
        : 0.0;
    final String payoutStatus = matchData['payoutStatus'] ?? 'unpaid';
    final bool isPaid = payoutStatus == 'paid';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(
          top: showTopBorder
              ? const BorderSide(color: Ui.hairline)
              : BorderSide.none,
          bottom: const BorderSide(color: Ui.hairline),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 68,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      date,
                      style: Ui.body(
                        size: 12,
                        color: Ui.ink,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const UiGap(h: 2),
                    Text(
                      format,
                      style: Ui.body(size: 11, color: Ui.muted),
                    ),
                  ],
                ),
              ),
              const UiGap(w: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiTitle(
                      time,
                      size: 17,
                      color: isEnded ? Ui.muted : Ui.ink,
                    ),
                    const UiGap(h: 2),
                    Text(
                      'RM ${price.toStringAsFixed(2)} a player · $joinedCount / $slots joined',
                      style: Ui.body(size: 12, color: Ui.muted),
                    ),
                  ],
                ),
              ),
              const UiGap(w: 8),
              UiTag(
                isEnded
                    ? (isPaid ? 'Paid' : 'Pending')
                    : (isFull ? 'Full' : 'Open'),
                tone: isEnded
                    ? (isPaid ? UiTagTone.volt : UiTagTone.orange)
                    : (isFull ? UiTagTone.red : UiTagTone.volt),
              ),
            ],
          ),

          if (!isEnded) ...[
            const UiGap(h: 10),
            UiProgress(slots > 0 ? joinedCount / slots : 0.0),
            if (totalEarned > 0) ...[
              const UiGap(h: 8),
              Text(
                'Pending payout: RM ${totalEarned.toStringAsFixed(2)}',
                style: Ui.body(size: 12, color: Ui.heatTint),
              ),
            ],
            const UiGap(h: 12),
            Row(
              children: [
                Expanded(
                  child: UiButton(
                    'Edit price',
                    variant: UiButtonVariant.ghost,
                    height: 36,
                    onTap: () => _showEditMatchSheet(
                      context,
                      matchId,
                      price,
                      slots,
                      format,
                    ),
                  ),
                ),
                const UiGap(w: 8),
                Expanded(
                  child: UiButton(
                    'Cancel',
                    variant: UiButtonVariant.ghost,
                    height: 36,
                    onTap: () => _deleteMatch(context, matchId, joinedCount),
                  ),
                ),
                const UiGap(w: 8),
                Expanded(
                  child: UiButton(
                    'Tracker',
                    variant: UiButtonVariant.dark,
                    height: 36,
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
                ),
              ],
            ),
          ] else ...[
            const UiGap(h: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isPaid ? 'Funds settled' : 'Ready for payout',
                  style: Ui.body(size: 12, color: Ui.muted),
                ),
                UiNumber(
                  'RM ${totalEarned.toStringAsFixed(2)}',
                  size: 18,
                  color: isPaid ? Ui.muted : Ui.ink,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final bool isLive = _activeTab == 'LIVE';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Ui.pagePad, vertical: 12),
      child: UiEmptyState(
        title: isLive ? 'No matches yet' : 'No completed matches',
        message: isLive
            ? 'Publish a match to start taking player bookings.'
            : 'Finished matches and payout summaries will appear here.',
        actionLabel: isLive ? 'Create game' : null,
        onAction: isLive ? () => _openCreateGame(context) : null,
      ),
    );
  }

  Widget _buildBottomAction(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 12, Ui.pagePad, 16),
      decoration: const BoxDecoration(
        color: Ui.canvas,
        border: Border(top: BorderSide(color: Ui.hairline)),
      ),
      child: UiButton(
        'Create game',
        height: 48,
        onTap: () => _openCreateGame(context),
      ),
    );
  }
}
