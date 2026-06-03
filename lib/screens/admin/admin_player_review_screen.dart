import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminPlayerReviewScreen extends StatefulWidget {
  const AdminPlayerReviewScreen({super.key});

  @override
  _AdminPlayerReviewScreenState createState() => _AdminPlayerReviewScreenState();
}

class _AdminPlayerReviewScreenState extends State<AdminPlayerReviewScreen> {

  // 🔥 THE MODERATION ENGINE
  Future<void> _takeAction(String reportId, String targetUserId, String actionType) async {
    String confirmationText = actionType == 'SUSPEND' 
        ? "Suspend this player's account immediately?" 
        : actionType == 'WARN' 
            ? "Send a formal warning to this player?" 
            : "Dismiss this report as invalid?";

    bool confirm = await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFF4F4F0),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: BorderSide(color: Colors.black, width: 4)),
          title: Text("$actionType PLAYER?", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: actionType == 'SUSPEND' ? Colors.red : Colors.black)),
          content: Text(confirmationText, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("CANCEL", style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w900))),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: actionType == 'SUSPEND' ? Colors.red : Colors.black, border: Border.all(color: Colors.black, width: 2)),
                child: const Text("CONFIRM", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        );
      },
    ) ?? false;

    if (confirm) {
      try {
        // 1. Mark the report as resolved
        await FirebaseFirestore.instance.collection('player_reports').doc(reportId).update({
          'status': 'resolved',
          'resolution': actionType,
          'resolvedAt': FieldValue.serverTimestamp(),
        });

        // 2. Apply the penalty to the user's profile
        if (actionType == 'SUSPEND') {
          await FirebaseFirestore.instance.collection('users').doc(targetUserId).update({
            'accountStatus': 'suspended',
          });
        } else if (actionType == 'WARN') {
          await FirebaseFirestore.instance.collection('users').doc(targetUserId).update({
            'warningsCount': FieldValue.increment(1),
          });
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("ACTION LOGGED: $actionType", style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
            backgroundColor: const Color(0xFF39B54A),
          ));
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("ERROR: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEBEBE6),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("TRIBUNAL & CONDUCT", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), 
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: Color(0xFFF05454), // Danger Red
                  border: Border(bottom: BorderSide(color: Colors.black, width: 4)),
                ),
                child: const Text(
                  "ACTION REQUIRED:\nREVIEW POOR RATINGS", 
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: -1, color: Colors.black, height: 1.1)
                ),
              ),

              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  // 🔥 THE QUERY: Get all pending reports with a rating of 2 or less
                  stream: FirebaseFirestore.instance
                      .collection('player_reports')
                      .where('status', isEqualTo: 'pending')
                      .where('rating', isLessThanOrEqualTo: 2)
                      .orderBy('rating', descending: false) // Show 1-star reviews first
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) return const Center(child: Text("DATABASE ERROR", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.redAccent)));
                    if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.black, strokeWidth: 6));

                    var pendingReports = snapshot.data!.docs;

                    if (pendingReports.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.verified_user, size: 80, color: Colors.black12),
                            SizedBox(height: 16),
                            Text("NO PENDING REPORTS.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Colors.black26, letterSpacing: -1)),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(24),
                      itemCount: pendingReports.length,
                      itemBuilder: (context, index) {
                        var reportDoc = pendingReports[index];
                        var data = reportDoc.data() as Map<String, dynamic>;
                        return _buildReportCard(reportDoc.id, data);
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

  Widget _buildReportCard(String reportId, Map<String, dynamic> data) {
    String reportedEmail = data['reportedUserEmail'] ?? 'Unknown Player';
    String targetUserId = data['reportedUserId'] ?? '';
    String reason = data['reason'] ?? 'No reason provided by reviewer.';
    int rating = data['rating'] ?? 1;
    String matchContext = data['matchFieldName'] ?? 'Unknown Match';

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black, width: 4),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text("PLAYER: ${reportedEmail.split('@')[0].toUpperCase()}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: -0.5)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.black, width: 2)),
                child: Row(
                  children: [
                    Text(rating.toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white)),
                    const Icon(Icons.star, color: Colors.yellow, size: 16),
                  ],
                ),
              )
            ],
          ),
          const SizedBox(height: 8),
          Text("MATCH CONTEXT: $matchContext", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 16),
          
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFF4F4F0), border: Border.all(color: Colors.black12, width: 2), borderRadius: BorderRadius.circular(8)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("REVIEWER COMMENTS:", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black54)),
                const SizedBox(height: 4),
                Text('"$reason"', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, fontStyle: FontStyle.italic)),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          
          // 🔥 ACTION BUTTONS
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _takeAction(reportId, targetUserId, 'DISMISS'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 2), borderRadius: BorderRadius.circular(8)),
                    alignment: Alignment.center,
                    child: const Text("DISMISS", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => _takeAction(reportId, targetUserId, 'WARN'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(color: const Color(0xFFFFD700), border: Border.all(color: Colors.black, width: 2), borderRadius: BorderRadius.circular(8)),
                    alignment: Alignment.center,
                    child: const Text("WARNING", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => _takeAction(reportId, targetUserId, 'SUSPEND'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(color: Colors.redAccent, border: Border.all(color: Colors.black, width: 2), borderRadius: BorderRadius.circular(8)),
                    alignment: Alignment.center,
                    child: const Text("SUSPEND", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }
}