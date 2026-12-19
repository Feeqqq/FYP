import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../data/payment_repository.dart';
import '../../models/user_model.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';
import 'payment_webview_screen.dart';

class PaymentCheckoutScreen extends StatefulWidget {
  final String matchId;
  final JomBolaUser user;
  final String selectedTeam;
  final String selectedPosition;
  final double price;

  const PaymentCheckoutScreen({
    super.key,
    required this.matchId,
    required this.user,
    required this.selectedTeam,
    required this.selectedPosition,
    required this.price,
  });

  @override
  _PaymentCheckoutScreenState createState() => _PaymentCheckoutScreenState();
}

class _PaymentCheckoutScreenState extends State<PaymentCheckoutScreen> {
  bool _isProcessing = false;

  Future<void> _processPaymentAndJoin() async {
    setState(() => _isProcessing = true);

    try {
      final playerName =
          widget.user.displayName ?? widget.user.email.split('@')[0];

      final bill = await PaymentRepository.createBill(
        matchId: widget.matchId,
        team: widget.selectedTeam,
        position: widget.selectedPosition,
        price: widget.price,
        playerName: playerName,
        playerEmail: widget.user.email,
      );

      // Launch the Webview to collect payment
      final paymentSuccess = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentWebviewScreen(
            billCode: bill.billCode,
            billUrl: bill.billUrl,
          ),
        ),
      );

      if (paymentSuccess == true) {
        await MatchRepository.joinMatch(
          matchId: widget.matchId,
          email: widget.user.email,
          name: playerName,
          position: widget.selectedPosition,
          team: widget.selectedTeam,
          price: widget.price,
        );

        if (mounted) {
          Navigator.pop(context, true);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "PAYMENT CANCELLED OR FAILED.",
                style: Volt.body(
                  size: 12.5,
                  color: Volt.ink,
                  weight: FontWeight.w800,
                ),
              ),
              backgroundColor: Volt.red,
            ),
          );
          setState(() => _isProcessing = false);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "PAYMENT ERROR: $e",
              style: Volt.body(
                size: 12.5,
                color: Volt.ink,
                weight: FontWeight.w800,
              ),
            ),
            backgroundColor: Volt.red,
          ),
        );
        setState(() => _isProcessing = false);
      }
    }
  }

  Widget _buildDashedDivider() {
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

  @override
  Widget build(BuildContext context) {
    // Double-sided split pricing
    const double toyyibPayFee = 1.00;
    const double jombolaPlayerFee = 1.50;
    final double totalAmount = widget.price + toyyibPayFee + jombolaPlayerFee;
    final String compactPrice = widget.price == widget.price.roundToDouble()
        ? widget.price.toInt().toString()
        : widget.price.toStringAsFixed(2);
    final bool isBlue = widget.selectedTeam.contains("BLUE");

    return Scaffold(
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Volt.pagePad, 14, Volt.pagePad, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ---- Header ----
                    Row(
                      children: [
                        VoltIconButton(
                          Icons.arrow_back,
                          onTap: () => Navigator.pop(context),
                        ),
                        const VoltGap(w: 14),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            VoltEyebrow('STEP 2 OF 3'),
                            VoltGap(h: 4),
                            VoltTitle('LOCK IN', size: 38),
                          ],
                        ),
                      ],
                    ),

                    // ---- 3-Segment Progress ----
                    const VoltGap(h: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 3,
                            decoration: BoxDecoration(
                              color: Volt.volt,
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                        ),
                        const VoltGap(w: 7),
                        Expanded(
                          child: Container(
                            height: 3,
                            decoration: BoxDecoration(
                              color: Volt.volt,
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                        ),
                        const VoltGap(w: 7),
                        Expanded(
                          child: Container(
                            height: 3,
                            decoration: BoxDecoration(
                              color: Volt.hairlineStrong,
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // ---- Mini Match Summary Row ----
                    const VoltGap(h: 18),
                    VoltPanel(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 15, vertical: 13),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: isBlue ? Volt.squadBlueDim : Volt.heatDim,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isBlue
                                    ? Volt.squadBlueTint.withValues(alpha: 0.4)
                                    : Volt.heatTint.withValues(alpha: 0.4),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.sports_soccer,
                              size: 20,
                              color: isBlue
                                  ? Volt.squadBlueTint
                                  : Volt.squadOrangeTint,
                            ),
                          ),
                          const VoltGap(w: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                VoltTitle(widget.selectedTeam, size: 19),
                                const VoltGap(h: 2),
                                Text(
                                  widget.selectedPosition.toUpperCase(),
                                  style: Volt.body(
                                    size: 10,
                                    color: Volt.muted,
                                    weight: FontWeight.w700,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          VoltNumber('RM$compactPrice',
                              size: 24, color: Volt.volt),
                        ],
                      ),
                    ),

                    // ---- Assignment Chips (locked from Draft Room) ----
                    const VoltGap(h: 20),
                    const VoltEyebrow('SQUAD', color: Volt.muted),
                    const VoltGap(h: 9),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        VoltChip(
                          'SQUAD BLUE',
                          height: 40,
                          selected: isBlue,
                        ),
                        VoltChip(
                          'SQUAD ORANGE',
                          height: 40,
                          selected: !isBlue,
                        ),
                      ],
                    ),

                    const VoltGap(h: 16),
                    const VoltEyebrow('POSITION', color: Volt.muted),
                    const VoltGap(h: 9),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final pos in const [
                          'ATTACKER',
                          'MIDFIELDER',
                          'DEFENDER',
                          'GOALKEEPER',
                        ])
                          VoltChip(
                            pos,
                            height: 40,
                            selected: widget.selectedPosition.toUpperCase() == pos,
                          ),
                      ],
                    ),

                    // ---- Receipt Card ----
                    const VoltGap(h: 22),
                    VoltCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildReceiptRow(
                            "Match ticket",
                            "RM ${widget.price.toStringAsFixed(2)}",
                          ),
                          const VoltGap(h: 10),
                          _buildReceiptRow(
                            "FPX gateway",
                            "RM ${toyyibPayFee.toStringAsFixed(2)}",
                          ),
                          const VoltGap(h: 10),
                          _buildReceiptRow(
                            "JomBola player fee",
                            "RM ${jombolaPlayerFee.toStringAsFixed(2)}",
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
                                "RM ${totalAmount.toStringAsFixed(2)}",
                                size: 50,
                                color: Volt.volt,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),

                    // ---- Proceed CTA ----
                    VoltButton(
                      "PROCEED TO TOYYIBPAY",
                      arrow: true,
                      height: 60,
                      busy: _isProcessing,
                      onTap: _isProcessing ? null : _processPaymentAndJoin,
                    ),
                    const VoltGap(h: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.lock_outline,
                            size: 13, color: Volt.muted),
                        const VoltGap(w: 7),
                        Text(
                          "ENCRYPTED · FPX · DUITNOW QR",
                          style: Volt.body(
                            size: 9,
                            color: Volt.muted,
                            weight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (_isProcessing)
                Container(
                  color: Volt.canvas.withValues(alpha: 0.85),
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
                          "INITIATING SECURE GATEWAY...",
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

  Widget _buildReceiptRow(String item, String price) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          item,
          style: Volt.body(
            size: 12.5,
            color: Volt.muted,
            weight: FontWeight.w600,
          ),
        ),
        Text(
          price,
          style: Volt.body(
            size: 13,
            color: Volt.ink,
            weight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
