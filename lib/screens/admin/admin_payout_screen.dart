import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';

class AdminPayoutScreen extends StatefulWidget {
  const AdminPayoutScreen({super.key});

  @override
  State<AdminPayoutScreen> createState() => _AdminPayoutScreenState();
}

class _AdminPayoutScreenState extends State<AdminPayoutScreen> {
  late Stream<List<Map<String, dynamic>>> _unpaidPayoutsStream;

  @override
  void initState() {
    super.initState();
    _unpaidPayoutsStream = MatchRepository.watchUnpaidEnded();
  }

  void _retryPayouts() {
    setState(() {
      _unpaidPayoutsStream = MatchRepository.watchUnpaidEnded();
    });
  }

  // CLEARANCE ENGINE
  Future<void> _processPayout(
    String matchId,
    double amount,
    String fieldName,
  ) async {
    final bool confirm = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const UiTitle('Confirm bank transfer?', size: 18),
              content: Text(
                'Have you successfully transferred RM ${amount.toStringAsFixed(2)} to the owner of $fieldName?\n\nThis action will clear their pending balance and turn their ledger green.',
                style: Ui.body(size: 13, color: Ui.muted),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                UiButton(
                  'Cancel',
                  variant: UiButtonVariant.ghost,
                  height: 40,
                  expand: false,
                  onTap: () => Navigator.of(context).pop(false),
                ),
                UiButton(
                  'Funds transferred',
                  height: 40,
                  expand: false,
                  arrow: true,
                  onTap: () => Navigator.of(context).pop(true),
                ),
              ],
            );
          },
        ) ??
        false;

    if (confirm) {
      await MatchRepository.markPayoutPaid(matchId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Payment settled. Ledger updated.',
              style: Ui.body(size: 13, color: Ui.green, weight: FontWeight.w500),
            ),
          ),
        );
      }
    }
  }

  double _extractTotal(Map<String, dynamic> matchData) {
    final financials = matchData['financials'];
    if (financials is Map<String, dynamic>) {
      return ((financials['total_payable_to_owner'] as num?) ?? 0.0).toDouble();
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _unpaidPayoutsStream,
                builder: (context, snapshot) {
                  final rawPayouts = snapshot.data ?? [];
                  final payable =
                      rawPayouts.where((m) => _extractTotal(m) > 0).toList();
                  final totalOwed = payable.fold<double>(
                    0.0,
                    (sum, m) => sum + _extractTotal(m),
                  );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Ui.pagePad,
                          14,
                          Ui.pagePad,
                          0,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (canPop) ...[
                              UiIconButton(
                                Icons.arrow_back,
                                onTap: () => Navigator.pop(context),
                              ),
                              const UiGap(w: 12),
                            ],
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  UiEyebrow('Ledger'),
                                  UiGap(h: 4),
                                  UiTitle('Pending payouts', size: 24),
                                ],
                              ),
                            ),
                            UiTag(
                              '${payable.length} unpaid',
                              tone: payable.isEmpty
                                  ? UiTagTone.neutral
                                  : UiTagTone.orange,
                            ),
                          ],
                        ),
                      ),

                      const UiGap(h: 16),

                      // Summary banner
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Ui.pagePad),
                        child: UiPanel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.account_balance_outlined,
                                color: Ui.muted,
                                size: 18,
                              ),
                              const UiGap(w: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Action required',
                                      style: Ui.body(
                                        size: 12,
                                        color: Ui.ink,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    const UiGap(h: 2),
                                    Text(
                                      'Transfer funds to venue owners.',
                                      style: Ui.body(size: 12, color: Ui.muted),
                                    ),
                                  ],
                                ),
                              ),
                              if (payable.isNotEmpty) ...[
                                const UiGap(w: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Total owed',
                                      style: Ui.body(size: 11, color: Ui.muted),
                                    ),
                                    const UiGap(h: 2),
                                    UiNumber(
                                      'RM ${totalOwed.toStringAsFixed(2)}',
                                      size: 20,
                                      color: Ui.volt,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      const UiGap(h: 16),

                      // Payouts list
                      Expanded(
                        child: snapshot.hasError
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: Ui.pagePad,
                                ),
                                child: Align(
                                  alignment: Alignment.topCenter,
                                  child: UiErrorBanner(
                                    message: "Couldn't load payouts",
                                    detail: 'Check your connection and try again.',
                                    onRetry: _retryPayouts,
                                  ),
                                ),
                              )
                            : snapshot.connectionState == ConnectionState.waiting
                                ? _buildSkeletonList()
                                : payable.isEmpty
                                    ? const Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: Ui.pagePad,
                                          vertical: 8,
                                        ),
                                        child: UiEmptyState(
                                          title: 'All ledgers cleared',
                                          message:
                                              'No unpaid ended matches waiting for settlement.',
                                        ),
                                      )
                                    : ListView.separated(
                                        padding: const EdgeInsets.fromLTRB(
                                          Ui.pagePad,
                                          0,
                                          Ui.pagePad,
                                          24,
                                        ),
                                        itemCount: payable.length,
                                        separatorBuilder: (_, _) =>
                                            const Divider(color: Ui.hairline, height: 1),
                                        itemBuilder: (context, index) {
                                          final matchData = payable[index];
                                          final matchId = matchData['id'].toString();
                                          final totalEarned = _extractTotal(matchData);
                                          final fieldName = (matchData['fieldName'] ??
                                                  'Unknown arena')
                                              .toString();

                                          return _buildPayoutRow(
                                            matchId,
                                            matchData,
                                            totalEarned,
                                            fieldName,
                                            isFirst: index == 0,
                                          );
                                        },
                                      ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkeletonList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 0, Ui.pagePad, 24),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(
              top: index == 0
                  ? const BorderSide(color: Ui.hairline)
                  : BorderSide.none,
              bottom: const BorderSide(color: Ui.hairline),
            ),
          ),
          child: const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiSkeleton(width: 160, height: 12),
                    UiGap(h: 8),
                    UiSkeleton(width: 120, height: 10),
                  ],
                ),
              ),
              UiGap(w: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  UiSkeleton(width: 72, height: 16),
                  UiGap(h: 8),
                  UiSkeleton(width: 84, height: 32, radius: 10),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPayoutRow(
    String matchId,
    Map<String, dynamic> matchData,
    double amountOwed,
    String fieldName, {
    required bool isFirst,
  }) {
    final String date = (matchData['date'] ?? 'TBA').toString();
    final String time = (matchData['time'] ?? 'TBA').toString();
    final int joinedCount = ((matchData['joinedPlayers'] as List?) ?? const []).length;

    return Container(
      decoration: isFirst
          ? const BoxDecoration(
              border: Border(top: BorderSide(color: Ui.hairline)),
            )
          : null,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fieldName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ui.display(size: 16),
                ),
                const UiGap(h: 3),
                Text(
                  '$date · $time',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ui.body(size: 12, color: Ui.muted),
                ),
                const UiGap(h: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    const UiTag('Unpaid', tone: UiTagTone.orange),
                    UiTag('$joinedCount paid', tone: UiTagTone.neutral),
                  ],
                ),
              ],
            ),
          ),
          const UiGap(w: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              UiNumber(
                'RM ${amountOwed.toStringAsFixed(2)}',
                size: 18,
                color: Ui.ink,
              ),
              const UiGap(h: 10),
              UiButton(
                'Mark paid',
                height: 36,
                expand: false,
                onTap: () => _processPayout(matchId, amountOwed, fieldName),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
