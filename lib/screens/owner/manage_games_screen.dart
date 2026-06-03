import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';
import 'create_game_screen.dart';
import '../staff/match_tracker_screen.dart'; 

class ManageGamesScreen extends StatefulWidget {
  final JomBolaUser user;
  final String fieldId;
  final String fieldName;

  const ManageGamesScreen({
    super.key,
    required this.user, 
    required this.fieldId, 
    required this.fieldName
  });

  @override
  _ManageGamesScreenState createState() => _ManageGamesScreenState();
}

class _ManageGamesScreenState extends State<ManageGamesScreen> {
  String _activeTab = "LIVE"; // 🔥 THE TAB STATE

  // ==========================================
  // 🔥 THE LOGIC ENGINES (Streamlined for Owner RBAC)
  // ==========================================

  Future<void> _deleteMatch(BuildContext context, String matchId, int joinedCount) async {
    bool confirm = await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFF4F4F0),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: BorderSide(color: Colors.black, width: 4)),
          title: const Text("CANCEL MATCH?", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Colors.red)),
          content: Text(
            joinedCount > 0 
              ? "WARNING: There are $joinedCount players booked. You must manually refund/notify them. Delete anyway?"
              : "Are you sure you want to pull this match off the feed?",
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text("NEVERMIND", style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w900))),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: Colors.red, border: Border.all(color: Colors.black, width: 2)),
                child: const Text("YES", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        );
      },
    ) ?? false;

    if (confirm) {
      await FirebaseFirestore.instance.collection('matches').doc(matchId).delete();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("MATCH PURGED."), backgroundColor: Colors.red));
    }
  }

  void _showEditMatchSheet(BuildContext context, String matchId, double currentPrice, int lockedSlots, String lockedFormat) {
    final priceController = TextEditingController(text: currentPrice.toStringAsFixed(2));

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 48),
            decoration: const BoxDecoration(
              color: Color(0xFFF4F4F0),
              border: Border(top: BorderSide(color: Colors.black, width: 4), left: BorderSide(color: Colors.black, width: 4), right: BorderSide(color: Colors.black, width: 4)),
              borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text("ADJUST PRICING", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -2, color: Colors.black)),
                const SizedBox(height: 24),
                
                // 🔥 THE LOCKED SPECS UI
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.black12, 
                    border: Border.all(color: Colors.black, width: 2), 
                    borderRadius: BorderRadius.circular(8)
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("MATCH FORMAT", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: Colors.black54)),
                          Text(lockedFormat, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text("LOCKED CAPACITY", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: Colors.black54)),
                          Text("$lockedSlots PLAYERS", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Text("* Format and Capacity cannot be changed once a match is live. To change these, cancel the match and host a new one.", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.redAccent)),
                const SizedBox(height: 24),

                // 🔥 THE ONLY EDITABLE FIELD
                TextField(
                  controller: priceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                  decoration: InputDecoration(
                    labelText: "New Ticket Price (RM)", 
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black54),
                    filled: true, fillColor: Colors.white,
                    prefixIcon: const Icon(Icons.sell, color: Colors.black),
                    enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.black, width: 3), borderRadius: BorderRadius.circular(8)),
                    focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFFFF6B00), width: 3), borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                const SizedBox(height: 32),

                GestureDetector(
                  onTap: () async {
                    double newPrice = double.tryParse(priceController.text) ?? currentPrice;
                    
                    // Only update the price!
                    await FirebaseFirestore.instance.collection('matches').doc(matchId).update({
                      'pricePerPlayer': newPrice,
                    });
                    
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("PRICE UPDATED FOR NEW TICKETS.", style: TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Color(0xFF39B54A)));
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF6B00), 
                      border: Border.all(color: Colors.black, width: 4), 
                      borderRadius: BorderRadius.circular(12), 
                      boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]
                    ),
                    alignment: Alignment.center,
                    child: const Text("UPDATE PRICING", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black)),
                  ),
                )
              ],
            ),
          ),
        );
      }
    );
  }

  // ==========================================
  // 🎨 UI RENDERING
  // ==========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEBEBE6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B00),
        title: Text(widget.fieldName.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.black, letterSpacing: -1)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4.0), child: Container(color: Colors.black, height: 4.0)),
      ),
      body: Column(
        children: [
          // 🔥 1. THE NEO-BRUTALIST TAB BAR
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: Colors.black, width: 4))),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _activeTab = "LIVE"),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _activeTab == "LIVE" ? Colors.black : Colors.white,
                        border: Border.all(color: Colors.black, width: 3),
                        borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), bottomLeft: Radius.circular(8)),
                      ),
                      alignment: Alignment.center,
                      child: Text("LIVE BATTLES", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: _activeTab == "LIVE" ? Colors.white : Colors.black)),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _activeTab = "ARCHIVE"),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _activeTab == "ARCHIVE" ? Colors.black : Colors.white,
                        border: const Border(top: BorderSide(color: Colors.black, width: 3), right: BorderSide(color: Colors.black, width: 3), bottom: BorderSide(color: Colors.black, width: 3)),
                        borderRadius: const BorderRadius.only(topRight: Radius.circular(8), bottomRight: Radius.circular(8)),
                      ),
                      alignment: Alignment.center,
                      child: Text("COMPLETED", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: _activeTab == "ARCHIVE" ? Colors.white : Colors.black)),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 🔥 2. THE FILTERED DATA STREAM
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('matches')
                  .where('fieldId', isEqualTo: widget.fieldId)
                  .orderBy('createdAt', descending: true) 
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text("DATABASE ERROR", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.redAccent)));
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.black, strokeWidth: 6));

                var allMatches = snapshot.data!.docs;

                // SPLIT THE DATA BASED ON THE TAB
                var displayMatches = allMatches.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  bool isEnded = data['isEnded'] ?? false;
                  return _activeTab == "LIVE" ? !isEnded : isEnded;
                }).toList();

                if (displayMatches.isEmpty) return _buildEmptyState();

                return ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: displayMatches.length,
                  itemBuilder: (context, index) {
                    var matchDoc = displayMatches[index];
                    var match = matchDoc.data() as Map<String, dynamic>;
                    return _buildOwnerMatchCard(context, match, matchDoc.id);
                  },
                );
              },
            ),
          ),
          
          if (_activeTab == "LIVE") _buildBottomAction(context),
        ],
      ),
    );
  }

  // 🔥 3. THE UPGRADED CARD UX (Owner / Management Mode)
  // 🔥 3. THE UPGRADED CARD UX (Owner / Management Mode with Financial Ledger)
  Widget _buildOwnerMatchCard(BuildContext context, Map<String, dynamic> matchData, String matchId) {
    int joinedCount = (matchData['joinedPlayers'] ?? []).length;
    int slots = matchData['totalSlots'] ?? 10;
    double price = matchData['pricePerPlayer'] != null ? (matchData['pricePerPlayer'] as num).toDouble() : 0.0;
    
    String time = matchData['time'] ?? 'TBA';
    String date = matchData['date'] ?? 'TBA';
    String format = matchData['matchFormat'] ?? 'CUSTOM';
    bool isEnded = matchData['isEnded'] ?? false;

    // 🔥 THE FINANCIAL DATA EXTRACTION
    Map<String, dynamic>? financials = matchData['financials'];
    double totalEarned = financials != null ? (financials['total_payable_to_owner'] ?? 0.0).toDouble() : 0.0;
    String payoutStatus = matchData['payout_status'] ?? 'unpaid'; 
    bool isPaid = payoutStatus == 'paid';

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F4F0),
        border: Border.all(color: Colors.black, width: 4),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: isEnded ? Colors.black26 : const Color(0xFFFF6B00), border: Border.all(color: Colors.black, width: 2), borderRadius: BorderRadius.circular(4)),
                      child: Text(date, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black)),
                    ),
                    
                    // 🔥 DYNAMIC EARNINGS & CAPACITY PILLS
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: isEnded ? Colors.black54 : Colors.black, borderRadius: BorderRadius.circular(20)),
                          child: Text(isEnded ? "MATCH COMPLETED" : "$joinedCount / $slots BOOKED", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.white, letterSpacing: 1)),
                        ),
                        if (!isEnded && totalEarned > 0) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF39B54A).withOpacity(0.2), 
                              border: Border.all(color: const Color(0xFF39B54A), width: 2), 
                              borderRadius: BorderRadius.circular(6)
                            ),
                            child: Text("+ RM ${totalEarned.toStringAsFixed(2)} PENDING", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Color(0xFF2E8B3C))),
                          ),
                        ]
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(time, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 40, letterSpacing: -2, height: 1.0, color: isEnded ? Colors.black38 : Colors.black)),
                const SizedBox(height: 4),
                Text("$format BATTLE", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.black54, letterSpacing: 1)),
              ],
            ),
          ),
          
          // 🔥 IF THE MATCH IS LIVE, SHOW THE BUSINESS MANAGEMENT BUTTONS
          if (!isEnded) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _showEditMatchSheet(context, matchId, price, slots, format),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 3), borderRadius: BorderRadius.circular(8)),
                        alignment: Alignment.center,
                        child: const Text("EDIT PRICING", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _deleteMatch(context, matchId, joinedCount),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(color: const Color(0xFFF05454), border: Border.all(color: Colors.black, width: 3), borderRadius: BorderRadius.circular(8)),
                        alignment: Alignment.center,
                        child: const Text("CANCEL MATCH", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.white)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MatchTrackerScreen(matchId: matchId, matchTitle: widget.fieldName))),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: const BoxDecoration(
                  color: Colors.black,
                  border: Border(top: BorderSide(color: Colors.black, width: 4)),
                  borderRadius: BorderRadius.only(bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.qr_code_scanner, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text("OPEN STAFF PORTAL", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 0.5)),
                  ],
                ),
              ),
            ),
          ] else ...[
            // 🔥 IF IT IS ARCHIVED, SHOW THE FINANCIAL PAYOUT LEDGER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isPaid ? Colors.black12 : const Color(0xFF39B54A), // Grey if paid, Green if waiting
                border: const Border(top: BorderSide(color: Colors.black, width: 4)),
                borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isPaid ? "FUNDS SETTLED" : "READY FOR PAYOUT", style: TextStyle(color: isPaid ? Colors.black54 : Colors.black, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1)),
                      const SizedBox(height: 4),
                      Text("RM ${totalEarned.toStringAsFixed(2)}", style: TextStyle(color: isPaid ? Colors.black38 : Colors.white, fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -1)),
                    ],
                  ),
                  if (isPaid)
                    const Icon(Icons.check_circle, color: Colors.black38, size: 32)
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(8)),
                      child: const Text("PENDING ADMIN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 10)),
                    )
                ],
              ),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(_activeTab == "LIVE" ? Icons.event_busy : Icons.inventory_2, size: 80, color: Colors.black12),
          const SizedBox(height: 16),
          Text(_activeTab == "LIVE" ? "NO LIVE GAMES." : "ARCHIVE EMPTY.", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Colors.black26, letterSpacing: -1)),
        ],
      ),
    );
  }

  Widget _buildBottomAction(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreateGameScreen(user: widget.user, fieldId: widget.fieldId, fieldName: widget.fieldName))),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Color(0xFFFF6B00), offset: Offset(6, 6))]),
          alignment: Alignment.center,
          child: const Text("CREATE NEW GAME", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
        ),
      ),
    );
  }
}