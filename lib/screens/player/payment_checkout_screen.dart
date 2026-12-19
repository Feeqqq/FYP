import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../data/payment_repository.dart';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';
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
  static const _teams = ['SQUAD BLUE', 'SQUAD ORANGE'];
  static const _positions = [
    'ATTACKER',
    'MIDFIELDER',
    'DEFENDER',
    'GOALKEEPER',
  ];

  late String _selectedTeam;
  late String _selectedPosition;
  bool _isProcessing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedTeam = widget.selectedTeam.toUpperCase().contains('ORANGE')
        ? 'SQUAD ORANGE'
        : 'SQUAD BLUE';
    final posUpper = widget.selectedPosition.toUpperCase();
    _selectedPosition = _positions.contains(posUpper) ? posUpper : 'DEFENDER';
  }

  String _teamLabel(String team) =>
      team.contains('ORANGE') ? 'Squad Orange' : 'Squad Blue';

  String _posShortLabel(String pos) {
    switch (pos) {
      case 'ATTACKER':
        return 'ATT';
      case 'MIDFIELDER':
        return 'MID';
      case 'DEFENDER':
        return 'DEF';
      case 'GOALKEEPER':
        return 'GK';
      default:
        return pos;
    }
  }

  Future<void> _processPaymentAndJoin() async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final playerName =
          widget.user.displayName ?? widget.user.email.split('@')[0];

      final bill = await PaymentRepository.createBill(
        matchId: widget.matchId,
        team: _selectedTeam,
        position: _selectedPosition,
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
          position: _selectedPosition,
          team: _selectedTeam,
          price: widget.price,
        );

        if (mounted) {
          Navigator.pop(context, true);
        }
      } else {
        if (mounted) {
          const msg =
              "Payment was cancelled or declined. Nothing was charged — try again when you're ready.";
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Payment cancelled or failed.",
                style:
                    Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
              ),
              backgroundColor: Ui.red,
            ),
          );
          setState(() {
            _isProcessing = false;
            _errorMessage = msg;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        final msg = "Couldn't initiate payment: $e";
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Payment error: $e",
              style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
            ),
            backgroundColor: Ui.red,
          ),
        );
        setState(() {
          _isProcessing = false;
          _errorMessage = msg;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Double-sided split pricing
    const double toyyibPayFee = 1.00;
    const double jombolaPlayerFee = 1.50;
    final double totalAmount = widget.price + toyyibPayFee + jombolaPlayerFee;

    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Ui.pagePad, 10, Ui.pagePad, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ---- Header ----
                Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      size: 32,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 10),
                    const Expanded(
                      child: UiTitle('Confirm & pay', size: 15),
                    ),
                    Text(
                      'Step 2 of 3',
                      style: Ui.body(size: 11, color: Ui.dim),
                    ),
                  ],
                ),

                const UiGap(h: 16),
                UiTitle(_teamLabel(_selectedTeam), size: 19),
                const UiGap(h: 2),
                Text(
                  'RM${widget.price.toStringAsFixed(2)} ticket · ${_posShortLabel(_selectedPosition)}',
                  style: Ui.body(size: 12, color: Ui.muted),
                ),

                // ---- Squad Picker ----
                const UiGap(h: 20),
                Text(
                  'Squad',
                  style: Ui.body(
                    size: 12,
                    color: Ui.muted,
                    weight: FontWeight.w500,
                  ),
                ),
                const UiGap(h: 6),
                UiSegmented<String>(
                  options: _teams,
                  value: _selectedTeam,
                  labelOf: _teamLabel,
                  onChanged: (val) => setState(() => _selectedTeam = val),
                ),

                // ---- Position Picker ----
                const UiGap(h: 14),
                Text(
                  'Position',
                  style: Ui.body(
                    size: 12,
                    color: Ui.muted,
                    weight: FontWeight.w500,
                  ),
                ),
                const UiGap(h: 6),
                UiSegmented<String>(
                  options: _positions,
                  value: _selectedPosition,
                  labelOf: _posShortLabel,
                  onChanged: (val) => setState(() => _selectedPosition = val),
                ),

                // ---- Receipt Summary ----
                const UiGap(h: 20),
                UiCard(
                  padding:
                      const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
                  child: Column(
                    children: [
                      _buildReceiptRow(
                        "Match ticket",
                        "RM${widget.price.toStringAsFixed(2)}",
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
                              "RM${totalAmount.toStringAsFixed(2)}",
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // ---- Inline Payment Error ----
                if (_errorMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: Ui.redDim,
                      borderRadius: BorderRadius.circular(Ui.rCtl),
                      border: Border.all(
                        color: Ui.red.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: Ui.body(
                        size: 12,
                        color: Ui.ink,
                      ),
                    ),
                  ),
                  const UiGap(h: 10),
                ],

                // ---- Proceed CTA ----
                UiButton(
                  "Proceed to payment",
                  height: 52,
                  busy: _isProcessing,
                  onTap: _isProcessing ? null : _processPaymentAndJoin,
                ),
                const UiGap(h: 8),
                Center(
                  child: Text(
                    "FPX · DuitNow QR · You'll be redirected to ToyyibPay",
                    textAlign: TextAlign.center,
                    style: Ui.body(size: 11, color: Ui.dim),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptRow(String item, String price) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ui.hairline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(item, style: Ui.body(size: 13, color: Ui.muted)),
          Text(
            price,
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
