import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';

class AdminPayoutScreen extends StatefulWidget {
  const AdminPayoutScreen({super.key});

  @override
  State<AdminPayoutScreen> createState() => _AdminPayoutScreenState();
}

class _AdminPayoutScreenState extends State<AdminPayoutScreen> {
  late final Stream<List<Map<String, dynamic>>> _unpaidPayoutsStream;

  @override
  void initState() {
    super.initState();
    _unpaidPayoutsStream = MatchRepository.watchUnpaidEnded();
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
              backgroundColor: Volt.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Volt.rCard),
                side: const BorderSide(color: Volt.hairlineStrong),
              ),
              title: const VoltTitle("CONFIRM BANK TRANSFER?", size: 24),
              content: Text(
                "Have you successfully transferred RM ${amount.toStringAsFixed(2)} to the owner of $fieldName?\n\nThis action will clear their pending balance and turn their ledger green.",
                style: Volt.body(size: 13.5, color: Volt.muted),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              actions: [
                VoltButton(
                  "CANCEL",
                  variant: VoltButtonVariant.ghost,
                  height: 44,
                  expand: false,
                  onTap: () => Navigator.of(context).pop(false),
                ),
                VoltButton(
                  "FUNDS TRANSFERRED",
                  height: 44,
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
              "PAYMENT SETTLED. LEDGER UPDATED.",
              style: Volt.body(size: 12.5, color: Volt.ink, weight: FontWeight.w800),
            ),
            backgroundColor: Volt.green,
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
      backgroundColor: Volt.canvas,
      body: VoltBackground(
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
                          Volt.pagePad,
                          14,
                          Volt.pagePad,
                          0,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (canPop) ...[
                              VoltIconButton(
                                Icons.arrow_back,
                                onTap: () => Navigator.pop(context),
                              ),
                              const VoltGap(w: 12),
                            ],
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  VoltEyebrow("HQ · LEDGER"),
                                  VoltGap(h: 6),
                                  VoltTitle("PENDING PAYOUTS", size: 38),
                                ],
                              ),
                            ),
                            VoltTag(
                              "${payable.length} UNPAID",
                              tone: payable.isEmpty
                                  ? VoltTagTone.neutral
                                  : VoltTagTone.orange,
                            ),
                          ],
                        ),
                      ),

                      const VoltGap(h: 16),

                      // Summary banner
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Volt.pagePad),
                        child: VoltPanel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Volt.heatDim,
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: Volt.heat.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.account_balance_outlined,
                                  color: Volt.heatTint,
                                  size: 18,
                                ),
                              ),
                              const VoltGap(w: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const VoltEyebrow(
                                      "ACTION REQUIRED",
                                      color: Volt.heatTint,
                                    ),
                                    const VoltGap(h: 3),
                                    Text(
                                      "Transfer funds to owners",
                                      style: Volt.body(
                                        size: 12.5,
                                        color: Volt.muted,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (payable.isNotEmpty) ...[
                                const VoltGap(w: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const VoltEyebrow("TOTAL OWED", color: Volt.muted),
                                    const VoltGap(h: 4),
                                    VoltNumber(
                                      "RM ${totalOwed.toStringAsFixed(2)}",
                                      size: 24,
                                      color: Volt.volt,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      const VoltGap(h: 14),

                      // Payouts list
                      Expanded(
                        child: snapshot.hasError
                            ? Center(
                                child: Text(
                                  "DATABASE ERROR",
                                  style: Volt.body(
                                    size: 13,
                                    color: Volt.red,
                                    weight: FontWeight.w800,
                                  ),
                                ),
                              )
                            : snapshot.connectionState == ConnectionState.waiting
                                ? const Center(
                                    child: CircularProgressIndicator(
                                      color: Volt.volt,
                                      strokeWidth: 3,
                                    ),
                                  )
                                : payable.isEmpty
                                    ? Center(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: Volt.pagePad,
                                          ),
                                          child: VoltPanel(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 40,
                                              horizontal: 24,
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.check_circle_outline,
                                                  size: 52,
                                                  color: Volt.hairlineStrong,
                                                ),
                                                const VoltGap(h: 14),
                                                const VoltTitle(
                                                  "ALL LEDGERS CLEARED.",
                                                  size: 22,
                                                  color: Volt.muted,
                                                  align: TextAlign.center,
                                                ),
                                                const VoltGap(h: 6),
                                                Text(
                                                  "No unpaid ended matches waiting for settlement.",
                                                  style: Volt.body(
                                                    size: 13,
                                                    color: Volt.muted,
                                                  ),
                                                  textAlign: TextAlign.center,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      )
                                    : ListView.builder(
                                        padding: const EdgeInsets.fromLTRB(
                                          Volt.pagePad,
                                          0,
                                          Volt.pagePad,
                                          24,
                                        ),
                                        itemCount: payable.length,
                                        itemBuilder: (context, index) {
                                          final matchData = payable[index];
                                          final matchId = matchData['id'].toString();
                                          final totalEarned = _extractTotal(matchData);
                                          final fieldName = (matchData['fieldName'] ??
                                                  'UNKNOWN ARENA')
                                              .toString();

                                          return _buildPayoutCard(
                                            matchId,
                                            matchData,
                                            totalEarned,
                                            fieldName,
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

  Widget _buildPayoutCard(
    String matchId,
    Map<String, dynamic> matchData,
    double amountOwed,
    String fieldName,
  ) {
    final String date = (matchData['date'] ?? 'TBA').toString();
    final String time = (matchData['time'] ?? 'TBA').toString();
    final int joinedCount = ((matchData['joinedPlayers'] as List?) ?? const []).length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: VoltCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VoltTitle(fieldName, size: 22),
                      const VoltGap(h: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 13,
                            color: Volt.muted,
                          ),
                          const VoltGap(w: 6),
                          Flexible(
                            child: Text(
                              "$date @ $time".toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Volt.body(
                                size: 11,
                                color: Volt.muted,
                                weight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const VoltGap(w: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const VoltEyebrow("AMOUNT OWED", color: Volt.muted),
                    const VoltGap(h: 4),
                    VoltNumber(
                      "RM ${amountOwed.toStringAsFixed(2)}",
                      size: 32,
                      color: Volt.volt,
                    ),
                  ],
                ),
              ],
            ),
            const VoltGap(h: 14),
            const Divider(color: Volt.hairline, height: 1),
            const VoltGap(h: 12),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      const VoltTag("UNPAID", tone: VoltTagTone.orange),
                      VoltTag("$joinedCount PLAYERS PAID", tone: VoltTagTone.neutral),
                    ],
                  ),
                ),
                const VoltGap(w: 10),
                VoltButton(
                  "MARK PAID",
                  height: 44,
                  expand: false,
                  onTap: () => _processPayout(matchId, amountOwed, fieldName),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
