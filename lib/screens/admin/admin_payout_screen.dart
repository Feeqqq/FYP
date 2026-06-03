import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminPayoutScreen extends StatefulWidget {
  const AdminPayoutScreen({super.key});

  @override
  _AdminPayoutScreenState createState() => _AdminPayoutScreenState();
}

class _AdminPayoutScreenState extends State<AdminPayoutScreen> {

  // 🔥 THE CLEARANCE ENGINE
  Future<void> _processPayout(String matchId, double amount, String fieldName) async {
    bool confirm = await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFF4F4F0),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: BorderSide(color: Colors.black, width: 4)),
          title: const Text("CONFIRM BANK TRANSFER?", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Colors.black)),
          content: Text(
            "Have you successfully transferred RM ${amount.toStringAsFixed(2)} to the owner of $fieldName?\n\nThis action will clear their pending balance and turn their ledger green.",
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false), 
              child: const Text("CANCEL", style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w900))
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: const Color(0xFF39B54A), border: Border.all(color: Colors.black, width: 2)),
                child: const Text("FUNDS TRANSFERRED", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        );
      },
    ) ?? false;

    if (confirm) {
      // Update the ledger to 'paid'
      await FirebaseFirestore.instance.collection('matches').doc(matchId).update({
        'payout_status': 'paid',
        'payout_date': FieldValue.serverTimestamp(), // Keep a record of WHEN you paid them
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("PAYMENT SETTLED. LEDGER UPDATED.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
            backgroundColor: Color(0xFF39B54A),
          )
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEBEBE6),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("PENDING PAYOUTS", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Keeps it looking good on Desktop Web
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: Color(0xFFFF6B00),
                  border: Border(bottom: BorderSide(color: Colors.black, width: 4)),
                ),
                child: const Text(
                  "ACTION REQUIRED:\nTRANSFER FUNDS TO OWNERS", 
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: -1, color: Colors.black, height: 1.1)
                ),
              ),

              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  // 🔥 THE QUERY: Get completed games that have NOT been paid out
                  stream: FirebaseFirestore.instance
                      .collection('matches')
                      .where('isEnded', isEqualTo: true)
                      .where('payout_status', isEqualTo: 'unpaid')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) return const Center(child: Text("DATABASE ERROR", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.redAccent)));
                    if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.black, strokeWidth: 6));

                    var pendingPayouts = snapshot.data!.docs;

                    if (pendingPayouts.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle_outline, size: 80, color: Colors.black12),
                            SizedBox(height: 16),
                            Text("ALL LEDGERS CLEARED.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Colors.black26, letterSpacing: -1)),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(24),
                      itemCount: pendingPayouts.length,
                      itemBuilder: (context, index) {
                        var matchDoc = pendingPayouts[index];
                        var matchData = matchDoc.data() as Map<String, dynamic>;
                        
                        Map<String, dynamic>? financials = matchData['financials'];
                        double totalEarned = financials != null ? (financials['total_payable_to_owner'] ?? 0.0).toDouble() : 0.0;
                        String fieldName = matchData['fieldName'] ?? 'UNKNOWN ARENA';

                        // Don't show matches that made RM 0.00
                        if (totalEarned <= 0) return const SizedBox.shrink();

                        return _buildPayoutCard(matchDoc.id, matchData, totalEarned, fieldName);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPayoutCard(String matchId, Map<String, dynamic> matchData, double amountOwed, String fieldName) {
    String date = matchData['date'] ?? 'TBA';
    String time = matchData['time'] ?? 'TBA';
    int joinedCount = (matchData['joinedPlayers'] ?? []).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black, width: 4),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left Side: Match Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fieldName.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: -0.5)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 14, color: Colors.black54),
                    const SizedBox(width: 4),
                    Text("$date @ $time", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54)),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(4)),
                  child: Text("$joinedCount PLAYERS PAID", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black)),
                ),
              ],
            ),
          ),

          // Right Side: Money & Action
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text("AMOUNT OWED", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black54, letterSpacing: 1)),
              Text("RM ${amountOwed.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 28, color: Color(0xFF39B54A), letterSpacing: -1)),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => _processPayout(matchId, amountOwed, fieldName),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.black, width: 2),
                  ),
                  child: const Text("MARK AS PAID", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}