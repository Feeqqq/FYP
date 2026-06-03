import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'payment_webview_screen.dart'; 
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../utils/notification_service.dart'; 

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

  Future<void> _processPaymentAndJoin(double totalAmount) async {
    setState(() => _isProcessing = true);

    try {
      // ToyyibPay expects the amount in cents (e.g., RM 17.50 = 1750)
      int amountInCents = (totalAmount * 100).toInt();

      var response = await http.post(
        Uri.parse('https://dev.toyyibpay.com/index.php/api/createBill'),
        body: {
          'userSecretKey': dotenv.env['TOYYIBPAY_SECRET_KEY'] ?? '', 
          'categoryCode': dotenv.env['TOYYIBPAY_CATEGORY_CODE'] ?? '', 
          'billName': 'JomBola Match Ticket',
          'billDescription': 'Payment for ${widget.selectedTeam} - ${widget.selectedPosition}',
          'billPriceSetting': '1', 
          'billPayorInfo': '1', 
          'billAmount': amountInCents.toString(),
          'billReturnUrl': 'https://jombola.com/success', 
          'billCallbackUrl': 'https://jombola.com/callback', 
          'billExternalReferenceNo': widget.matchId,
          'billTo': widget.user.displayName ?? 'JomBola Player',
          'billEmail': widget.user.email,
          'billPhone': '0123456789', 
        },
      );

      var responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData is List && responseData.isNotEmpty) {
        String billCode = responseData[0]['BillCode'];
        
        // Launch the Webview to collect payment
        final paymentSuccess = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PaymentWebviewScreen(billCode: billCode)),
        );

        if (paymentSuccess == true) {
          // 🔥 1. THE MATHEMATICS ENGINE 
          double ownerPlatformFee = 1.50; // The fee deducted from the owner's cut
          double netPerPlayer = widget.price - ownerPlatformFee; // What the owner actually takes home
          double jombolaTotalProfit = 3.00; // (RM 1.50 from player + RM 1.50 from owner)

          // 🔥 2. WRITE TO FIRESTORE (ROSTER + FINANCIAL LEDGER)
          await FirebaseFirestore.instance.collection('matches').doc(widget.matchId).update({
            // A. Update the Squad Roster
            'joinedPlayers': FieldValue.arrayUnion([{
              'email': widget.user.email,
              'name': widget.user.displayName ?? widget.user.email.split('@')[0], 
              'position': widget.selectedPosition,
              'team': widget.selectedTeam 
            }]), 
            
            // B. Update the Financial Ledger (Using FieldValue.increment to prevent race conditions)
            'financials.total_players_joined': FieldValue.increment(1),
            'financials.total_payable_to_owner': FieldValue.increment(netPerPlayer),
            'financials.total_jombola_profit': FieldValue.increment(jombolaTotalProfit),
            
            // C. Store the base rates for record keeping (will just overwrite with same static numbers)
            'financials.price_per_player': widget.price,
            'financials.owner_platform_fee': ownerPlatformFee,
            'payout_status': 'unpaid', // Defaults to unpaid so admin knows to pay them later
          });

          // 3. FIRE THE NOTIFICATION! 
          await NotificationService.sendInAppNotification(
            targetUserId: widget.user.uid,
            type: 'PAYMENT',
            title: 'TICKET SECURED',
            message: 'You have officially been drafted into ${widget.selectedTeam} as ${widget.selectedPosition}. See you on the pitch.',
          );

          if (mounted) {
            Navigator.pop(context, true); 
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("PAYMENT CANCELLED OR FAILED.", style: TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Colors.redAccent));
            setState(() => _isProcessing = false);
          }
        }
      } else {
        throw Exception("Failed to generate payment link.");
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("PAYMENT ERROR: $e", style: const TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Colors.redAccent));
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 🔥 THE MATHEMATICS ENGINE (Double-Sided Split)
    final double toyyibPayFee = 1.00;
    final double jombolaPlayerFee = 1.50;
    final double totalAmount = widget.price + toyyibPayFee + jombolaPlayerFee;

    // Determine colors based on team
    bool isBlue = widget.selectedTeam.contains("BLUE");
    Color teamColor = isBlue ? const Color(0xFF4169E1) : const Color(0xFFFF6B00);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("SECURE\nCHECKOUT.", style: TextStyle(fontSize: 45, fontWeight: FontWeight.w900, letterSpacing: -2, height: 1.0)),
                const SizedBox(height: 32),
                
                // --- THE TRANSPARENT RECEIPT ---
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.black, width: 4),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("ORDER SUMMARY", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54, letterSpacing: 1)),
                      const SizedBox(height: 16),
                      
                      _buildReceiptRow("MATCH TICKET", "RM ${widget.price.toStringAsFixed(2)}"),
                      const SizedBox(height: 8),
                      // 🔥 BROKEN OUT FOR ULTIMATE TRANSPARENCY
                      _buildReceiptRow("JOMBOLA PLAYER FEE", "RM ${jombolaPlayerFee.toStringAsFixed(2)}", textColor: Colors.black54),
                      const SizedBox(height: 8),
                      _buildReceiptRow("BANK GATEWAY (FPX)", "RM ${toyyibPayFee.toStringAsFixed(2)}", textColor: Colors.black54),
                      
                      const SizedBox(height: 16),
                      const Divider(color: Colors.black, thickness: 2),
                      const SizedBox(height: 16),
                      
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("TOTAL", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                          Text("RM ${totalAmount.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: -1, color: Color(0xFF39B54A))),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // --- SQUAD ASSIGNMENT TICKET ---
                const Text("YOUR ASSIGNMENT", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54, letterSpacing: 1)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: teamColor, 
                    border: Border.all(color: Colors.black, width: 3),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(3, 3))]
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(widget.selectedTeam, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: isBlue ? Colors.white : Colors.black)),
                      Text(widget.selectedPosition, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: isBlue ? Colors.white : Colors.black)),
                    ],
                  ),
                ),

                const Spacer(),

                // --- THE FINAL TRIGGER ---
                GestureDetector(
                  onTap: _isProcessing ? null : () => _processPaymentAndJoin(totalAmount),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      border: Border.all(color: Colors.black, width: 3),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [BoxShadow(color: Color(0xFF39B54A), offset: Offset(4, 4))],
                    ),
                    alignment: Alignment.center,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock, color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text("PROCEED TO TOYYIBPAY", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Center(child: Text("Secured by FPX & ToyyibPay", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black38, letterSpacing: 1))),
              ],
            ),
          ),

          if (_isProcessing)
            Container(
              color: Colors.black.withOpacity(0.8),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Color(0xFF39B54A), strokeWidth: 6),
                    SizedBox(height: 24),
                    Text("INITIATING SECURE GATEWAY...", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReceiptRow(String item, String price, {Color textColor = Colors.black87}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(item, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: textColor)),
        Text(price, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: textColor)),
      ],
    );
  }
}