import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/user_model.dart';
import 'player/payment_checkout_screen.dart'; // 🔥 THE BRIDGE TO TOYYIBPAY

class GameDetailsScreen extends StatefulWidget {
  final String matchId;
  final JomBolaUser user;

  const GameDetailsScreen({super.key, required this.matchId, required this.user});

  @override
  _GameDetailsScreenState createState() => _GameDetailsScreenState();
}

class _GameDetailsScreenState extends State<GameDetailsScreen> {
  bool _isJoining = false;
  String _activeTab = "SQUAD BLUE"; 

  Future<void> _launchGPS(BuildContext context, String? mapLink) async {
    if (mapLink == null || mapLink.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("NO GPS LINK AVAILABLE FOR THIS ARENA.", style: TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Colors.black)
      );
      return;
    }

    final Uri url = Uri.parse(mapLink);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("COULD NOT LAUNCH GPS APP.", style: TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Colors.redAccent)
      );
    }
  }

  void _showPositionSelector(Map<String, dynamic> matchData) {
    List joined = matchData['joinedPlayers'] ?? [];
    Map<String, dynamic> caps = matchData['positionCaps'] ?? {
      'ATTACKER': 10, 'MIDFIELDER': 10, 'DEFENDER': 10, 'GOALKEEPER': 4 
    };
    
    double matchPrice = (matchData['pricePerPlayer'] ?? 15.0).toDouble();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent, 
      isScrollControlled: true,
      builder: (BuildContext modalContext) {
        String selectedTeam = "SQUAD BLUE"; 

        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {

            int attCount = joined.where((p) => p is Map && p['position'] == 'ATTACKER' && p['team'] == selectedTeam).length;
            int midCount = joined.where((p) => p is Map && p['position'] == 'MIDFIELDER' && p['team'] == selectedTeam).length;
            int defCount = joined.where((p) => p is Map && p['position'] == 'DEFENDER' && p['team'] == selectedTeam).length;
            int gkCount = joined.where((p) => p is Map && p['position'] == 'GOALKEEPER' && p['team'] == selectedTeam).length;

            int maxAtt = (caps['ATTACKER'] / 2).floor();
            int maxMid = (caps['MIDFIELDER'] / 2).floor();
            int maxDef = (caps['DEFENDER'] / 2).floor();
            int maxGk = (caps['GOALKEEPER'] / 2).floor();

            return Container(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 48),
              decoration: const BoxDecoration(
                color: Color(0xFFF4F4F0), 
                border: Border(
                  top: BorderSide(color: Colors.black, width: 4),
                  left: BorderSide(color: Colors.black, width: 4),
                  right: BorderSide(color: Colors.black, width: 4),
                ),
                borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text("DRAFT ROOM", style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -2, height: 0.9, color: Colors.black)),
                  const SizedBox(height: 24),

                  Container(
                    decoration: BoxDecoration(border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(12), color: Colors.white),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setModalState(() => selectedTeam = "SQUAD BLUE"),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: selectedTeam == "SQUAD BLUE" ? const Color(0xFF4169E1) : Colors.transparent, 
                                borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), bottomLeft: Radius.circular(8)),
                                border: Border(right: BorderSide(color: Colors.black, width: selectedTeam == "SQUAD BLUE" ? 4 : 2)),
                              ),
                              alignment: Alignment.center,
                              child: Text("SQUAD BLUE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: selectedTeam == "SQUAD BLUE" ? Colors.white : Colors.black38)),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setModalState(() => selectedTeam = "SQUAD ORANGE"),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: selectedTeam == "SQUAD ORANGE" ? const Color(0xFFFF6B00) : Colors.transparent, 
                                borderRadius: const BorderRadius.only(topRight: Radius.circular(8), bottomRight: Radius.circular(8)),
                                border: Border(left: BorderSide(color: Colors.black, width: selectedTeam == "SQUAD ORANGE" ? 4 : 2)),
                              ),
                              alignment: Alignment.center,
                              child: Text("SQUAD ORANGE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: selectedTeam == "SQUAD ORANGE" ? Colors.black : Colors.black38)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  _buildRoleCheckoutButton(modalContext, "ATTACKER", attCount, maxAtt, const Color(0xFFFF6B00), selectedTeam, matchPrice), 
                  const SizedBox(height: 12),
                  _buildRoleCheckoutButton(modalContext, "MIDFIELDER", midCount, maxMid, const Color(0xFF39B54A), selectedTeam, matchPrice), 
                  const SizedBox(height: 12),
                  _buildRoleCheckoutButton(modalContext, "DEFENDER", defCount, maxDef, const Color(0xFF4169E1), selectedTeam, matchPrice), 
                  const SizedBox(height: 12),
                  _buildRoleCheckoutButton(modalContext, "GOALKEEPER", gkCount, maxGk, Colors.grey.shade400, selectedTeam, matchPrice), 
                ],
              ),
            );
          }
        );
      }
    );
  }

  Widget _buildRoleCheckoutButton(BuildContext modalContext, String role, int current, int max, Color themeColor, String selectedTeam, double matchPrice) {
    bool isFull = current >= max;

    return GestureDetector(
      onTap: () async {
        if (isFull) {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("POSITION FULL. CHOOSE ANOTHER.", style: TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Colors.black));
           return;
        }
        
        // 1. Close the Draft Room Sheet
        Navigator.pop(modalContext); 

        // 2. Open the Transparent Checkout Receipt Sheet & Wait for Result
        final paymentSuccess = await CheckoutUX.showCheckoutSheet(
          context: context,
          pitchPrice: matchPrice,
          matchId: widget.matchId,
          user: widget.user,
          selectedTeam: selectedTeam,
          selectedPosition: role,
        );

        // 3. Handle the Result
        if (paymentSuccess == true && mounted) {
          setState(() => _activeTab = selectedTeam);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("PAYMENT SECURED. DRAFTED TO $selectedTeam.", style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white)), 
              backgroundColor: const Color(0xFF39B54A),
              behavior: SnackBarBehavior.floating,
            )
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
        decoration: BoxDecoration(
          color: isFull ? Colors.black12 : Colors.white,
          border: Border.all(color: isFull ? Colors.black26 : Colors.black, width: 3),
          borderRadius: BorderRadius.circular(12),
          boxShadow: isFull ? [] : const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(role, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: -0.5, color: isFull ? Colors.black38 : Colors.black, decoration: isFull ? TextDecoration.lineThrough : TextDecoration.none)),
                const SizedBox(width: 12),
                Container(
                  width: 16, height: 16,
                  decoration: BoxDecoration(color: isFull ? Colors.grey : themeColor, border: Border.all(color: isFull ? Colors.black26 : Colors.black, width: 2), shape: BoxShape.circle),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: isFull ? Colors.black26 : Colors.black, borderRadius: BorderRadius.circular(6)),
              child: Text("$current / $max", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.white)),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Stack(
        children: [
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('matches').doc(widget.matchId).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));
              
              var matchData = snapshot.data!.data() as Map<String, dynamic>; 
              List joined = matchData['joinedPlayers'] ?? [];
              int slots = matchData['totalSlots'] ?? 10;
              int teamMax = (slots / 2).floor();
              bool isFull = joined.length >= slots;
              
              String displayLocation = matchData['location'] ?? matchData['city'] ?? matchData['address'] ?? matchData['area'] ?? 'LOCATION TBA';
              
              bool alreadyJoined = joined.any((player) {
                if (player is Map) return player['email'] == widget.user.email;
                if (player is String) return player == widget.user.email; 
                return false;
              });

              List blueSquad = joined.where((p) => (p is Map && p['team'] != 'SQUAD ORANGE') || p is String).toList();
              List orangeSquad = joined.where((p) => p is Map && p['team'] == 'SQUAD ORANGE').toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                      color: Colors.black,
                      border: Border(bottom: BorderSide(color: Color(0xFF39B54A), width: 8)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(matchData['date'] ?? "TBA", style: const TextStyle(color: Color(0xFF39B54A), fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text((matchData['fieldName'] ?? "ARENA").toUpperCase(), 
                          style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -2, height: 1.0)),
                        const SizedBox(height: 16),
                        
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.location_on, size: 16, color: Colors.white54),
                            const SizedBox(width: 6),
                            Expanded(child: Text(displayLocation.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white54, fontSize: 14))),
                          ],
                        ),
                        const SizedBox(height: 12),
                        
                        GestureDetector(
                          onTap: () => _launchGPS(context, matchData['mapLink']),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(30), 
                              border: Border.all(color: const Color(0xFF4169E1), width: 2), 
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.near_me, color: Color(0xFF4169E1), size: 14),
                                SizedBox(width: 6),
                                Text(
                                  "GET DIRECTIONS", 
                                  style: TextStyle(color: Color(0xFF4169E1), fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 0.5)
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),
                        Text("KICKOFF @ ${matchData['time']}", style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  
                  Expanded(
                    child: joined.isEmpty 
                      ? _buildEmptySquadState() 
                      : Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                              child: Container(
                                decoration: BoxDecoration(border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(12), color: Colors.white),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () => setState(() => _activeTab = "SQUAD BLUE"),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(vertical: 14),
                                          decoration: BoxDecoration(
                                            color: _activeTab == "SQUAD BLUE" ? const Color(0xFF4169E1) : Colors.transparent, 
                                            borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), bottomLeft: Radius.circular(8)),
                                            border: Border(right: BorderSide(color: Colors.black, width: _activeTab == "SQUAD BLUE" ? 4 : 2)),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text("SQUAD BLUE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: _activeTab == "SQUAD BLUE" ? Colors.white : Colors.black38)),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () => setState(() => _activeTab = "SQUAD ORANGE"),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(vertical: 14),
                                          decoration: BoxDecoration(
                                            color: _activeTab == "SQUAD ORANGE" ? const Color(0xFFFF6B00) : Colors.transparent, 
                                            borderRadius: const BorderRadius.only(topRight: Radius.circular(8), bottomRight: Radius.circular(8)),
                                            border: Border(left: BorderSide(color: Colors.black, width: _activeTab == "SQUAD ORANGE" ? 4 : 2)),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text("SQUAD ORANGE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: _activeTab == "SQUAD ORANGE" ? Colors.black : Colors.black38)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            
                            Expanded(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.only(bottom: 120),
                                child: _activeTab == "SQUAD BLUE" 
                                  ? _buildTeamRoster("SQUAD BLUE", const Color(0xFF4169E1), blueSquad, teamMax)
                                  : _buildTeamRoster("SQUAD ORANGE", const Color(0xFFFF6B00), orangeSquad, teamMax),
                              ),
                            ),
                          ],
                        ),
                  ),

                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF4F4F0),
                      border: Border(top: BorderSide(color: Colors.black, width: 3)),
                    ),
                    child: GestureDetector(
                      onTap: () {
                        if (alreadyJoined) return;
                        if (isFull) return;
                        _showPositionSelector(matchData); 
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(
                          color: alreadyJoined ? Colors.black : (isFull ? Colors.black26 : const Color(0xFF39B54A)),
                          border: Border.all(color: Colors.black, width: 4),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: (alreadyJoined || isFull) ? [] : const [BoxShadow(color: Colors.black, offset: Offset(6, 6))],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          alreadyJoined ? "YOU ARE IN" : (isFull ? "MATCH FULL" : "SECURE SPOT"),
                          style: TextStyle(color: alreadyJoined ? Colors.white : Colors.black, fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: -0.5),
                        ),
                      ),
                    ),
                  )
                ],
              );
            },
          ),
          
          if (_isJoining)
            Container(
              color: Colors.black.withOpacity(0.7), 
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Color(0xFF39B54A), strokeWidth: 6),
                    SizedBox(height: 24),
                    Text("SECURING SPOT...", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTeamRoster(String teamName, Color teamColor, List squad, int maxSlots) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(width: 18, height: 18, decoration: BoxDecoration(color: teamColor, shape: BoxShape.circle, border: Border.all(color: Colors.black, width: 3))),
                  const SizedBox(width: 12),
                  Text(teamName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: -1)),
                ]
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(6)),
                child: Text("${squad.length} / $maxSlots", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.white)),
              ),
            ]
          ),
        ),
        
        if (squad.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Text("AWAITING RECRUITS...", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.black26)),
          )
        else
          ...squad.asMap().entries.map((entry) {
            int index = entry.key;
            var playerData = entry.value;
            
            String name = "PLAYER";
            String position = "ANY";
            
            if (playerData is Map) {
              name = (playerData['name'] ?? playerData['email'] ?? 'P').toString().toUpperCase();
              if (name.contains('@')) name = name.split('@')[0];
              position = playerData['position'] ?? 'ANY';
            } else if (playerData is String) {
              name = playerData.split('@')[0].toUpperCase();
            }
            
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildTakenSlot(index + 1, name, position, teamName),
            );
          }).toList(),
      ],
    );
  }

  Widget _buildTakenSlot(int number, String name, String position, String team) {
    bool isBlue = team == "SQUAD BLUE";
    Color teamColor = isBlue ? const Color(0xFF4169E1) : const Color(0xFFFF6B00); 

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black, width: 3),
        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: teamColor, border: Border.all(color: Colors.black, width: 3), borderRadius: BorderRadius.circular(8)),
            alignment: Alignment.center,
            child: Text(number.toString().padLeft(2, '0'), style: TextStyle(color: isBlue ? Colors.white : Colors.black, fontWeight: FontWeight.w900, fontSize: 18)),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(name, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: -0.5))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(6)),
            child: Text(position, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 10)),
          )
        ],
      ),
    );
  }

  Widget _buildEmptySquadState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.sports_kabaddi, size: 80, color: Colors.black12),
          const SizedBox(height: 16),
          const Text("THE PITCH IS EMPTY.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Colors.black26, letterSpacing: -1)),
          const Text("Be the first to join!.", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black26)),
        ],
      ),
    );
  }
}

// ========================================================
// 🔥 THE CHECKOUT UX ENGINE (UPDATED TO MATCH CHECKOUT UI)
// ========================================================
class CheckoutUX {
  static Future<bool?> showCheckoutSheet({
    required BuildContext context,
    required double pitchPrice,
    required String matchId,
    required JomBolaUser user,
    required String selectedTeam,
    required String selectedPosition,
  }) async {
    
    final double toyyibPayFee = 1.00;
    final double jombolaPlayerFee = 1.50;
    final double totalToPay = pitchPrice + toyyibPayFee + jombolaPlayerFee;

    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Color(0xFFF4F4F0),
            borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
            border: Border(top: BorderSide(color: Colors.black, width: 4), left: BorderSide(color: Colors.black, width: 4), right: BorderSide(color: Colors.black, width: 4)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("PAYMENT\nBREAKDOWN.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 32, letterSpacing: -1, height: 1.0)),
              const SizedBox(height: 24),

              // --- THE TRANSPARENT RECEIPT ---
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.black, width: 3),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
                ),
                child: Column(
                  children: [
                    _buildReceiptRow("MATCH TICKET", "RM ${pitchPrice.toStringAsFixed(2)}", isBold: true),
                    const SizedBox(height: 12),
                    const Divider(color: Colors.black12, thickness: 2),
                    const SizedBox(height: 12),
                    // 🔥 BROKEN OUT FOR ULTIMATE TRANSPARENCY
                    _buildReceiptRow("JOMBOLA PLAYER FEE", "RM ${jombolaPlayerFee.toStringAsFixed(2)}", isBold: false, textColor: Colors.black54),
                    const SizedBox(height: 8),
                    _buildReceiptRow("BANK GATEWAY (FPX)", "RM ${toyyibPayFee.toStringAsFixed(2)}", isBold: false, textColor: Colors.black54),
                    const SizedBox(height: 12),
                    const Divider(color: Colors.black, thickness: 3),
                    const SizedBox(height: 12),
                    _buildReceiptRow("TOTAL", "RM ${totalToPay.toStringAsFixed(2)}", isBold: true, fontSize: 24, textColor: const Color(0xFF39B54A)),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // --- FPX TRUST BADGE ---
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock, size: 14, color: Colors.black54),
                  const SizedBox(width: 6),
                  const Text("SECURED BY TOYYIBPAY & FPX", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black54, letterSpacing: 1)),
                ],
              ),
              const SizedBox(height: 16),

              // --- THE FINAL CHECKOUT TRIGGER ---
              GestureDetector(
                onTap: () async {
                  // 1. Close the Breakdown Sheet
                  Navigator.pop(sheetContext); 
                  
                  // 2. Route the player to your actual PaymentCheckoutScreen
                  // We pass pitchPrice here so the backend knows what to send the Field Owner.
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PaymentCheckoutScreen(
                        matchId: matchId,
                        user: user,
                        selectedTeam: selectedTeam,
                        selectedPosition: selectedPosition,
                        price: pitchPrice, 
                      ),
                    ),
                  );

                  // 3. If they paid successfully and come back, return true!
                  if (result == true) {
                    Navigator.pop(context, true); 
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4169E1), // Trust Blue
                    border: Border.all(color: Colors.black, width: 4),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))]
                  ),
                  alignment: Alignment.center,
                  child: Text("PAY RM ${totalToPay.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.white, letterSpacing: 1)),
                ),
              ),
              const SizedBox(height: 24), 
            ],
          ),
        );
      },
    );
  }

  static Widget _buildReceiptRow(String label, String amount, {bool isBold = false, double fontSize = 14, Color textColor = Colors.black}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontWeight: FontWeight.w900, fontSize: fontSize > 14 ? 14 : fontSize, color: textColor)),
        Text(amount, style: TextStyle(fontWeight: isBold ? FontWeight.w900 : FontWeight.bold, fontSize: fontSize, color: textColor)),
      ],
    );
  }
}