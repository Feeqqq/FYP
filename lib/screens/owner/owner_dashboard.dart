import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/user_model.dart';
import 'add_field_screen.dart';
import 'manage_games_screen.dart'; 
import '../player/player_home_screen.dart'; 
import '../login_screen.dart'; 
import 'owner_stats_screen.dart'; // 🔥 IMPORT THE NEW STATS SCREEN

class OwnerDashboard extends StatelessWidget {
  final JomBolaUser user;

  const OwnerDashboard({required this.user});

  // 🔥 THE CLEANER NEO-BRUTALIST DRAWER
  Widget _buildNeoDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFFF4F4F0),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: Colors.black, width: 4),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFFF6B00), // Owner Orange
                border: Border(bottom: BorderSide(color: Colors.black, width: 4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.business_center, size: 40, color: Colors.black),
                  const SizedBox(height: 16),
                  Text(
                    user.businessName ?? "HQ", 
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -1, color: Colors.black, height: 1.0)
                  ),
                  const SizedBox(height: 4),
                  Text(user.email, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87)),
                ],
              ),
            ),
            
            const SizedBox(height: 20),

            _buildDrawerItem(
              icon: Icons.sports_soccer, 
              title: "PLAYER FEED", 
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => PlayerHomeScreen(user: user)));
              }
            ),

          // 🔥 START OF NEW CODE: THE ANALYTICS BUTTON 🔥
            _buildDrawerItem(
              icon: Icons.bar_chart, 
              title: "ARENA ANALYTICS", 
              onTap: () {
                Navigator.pop(context); // Close the drawer first
                // Push the new screen!
                Navigator.push(context, MaterialPageRoute(builder: (_) => OwnerStatsScreen(user: user)));
              }
            ),


            _buildDrawerItem(
              icon: Icons.settings, 
              title: "SETTINGS", 
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("COMING SOON."), backgroundColor: Colors.black));
              }
            ),

            const Spacer(),
            const Divider(color: Colors.black, thickness: 4, height: 0),

            GestureDetector(
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => LoginScreen()), (route) => false);
                }
              },
              child: Container(
                color: Colors.redAccent,
                padding: const EdgeInsets.all(24),
                child: const Row(
                  children: [
                    Icon(Icons.logout, color: Colors.black, size: 28),
                    SizedBox(width: 16),
                    Text("LOGOUT", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Colors.black)),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem({required IconData icon, required String title, required VoidCallback onTap}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      leading: Icon(icon, color: Colors.black, size: 28),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black, letterSpacing: -0.5)),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0), 
      drawer: _buildNeoDrawer(context),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B00), 
        title: const Text("OWNER HQ.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: -1, color: Colors.black)),
        centerTitle: false,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black, size: 32),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4.0), child: Container(color: Colors.black, height: 4.0)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 24, left: 24, right: 24, bottom: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  "YOUR\nEMPIRE.", 
                  style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -2, height: 0.9, color: Colors.black)
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => AddFieldScreen(user: user)));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.black, 
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: const [BoxShadow(color: Color(0xFFFF6B00), offset: Offset(4, 4))]
                    ),
                    child: const Text("+ NEW FIELD", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                  ),
                )
              ],
            ),
          ),
          
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('fields').where('ownerId', isEqualTo: user.uid).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text("ERROR:\n${snapshot.error}", style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.redAccent)));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Color(0xFFFF6B00), strokeWidth: 5));
                
                var docs = snapshot.data!.docs;
                if (docs.isEmpty) {
                  return const Center(child: Text("NO ARENAS YET.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black45)));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var data = docs[index].data() as Map<String, dynamic>;
                    bool isApproved = data['isApproved'] ?? false;
                    String docId = docs[index].id;
                    
                    // 🚨 THE BULLETPROOF LOCATION GRABBER
                    String displayLocation = data['location'] ?? data['city'] ?? data['address'] ?? data['area'] ?? "LOCATION TBA";

                    return GestureDetector(
                      onTap: () {
                        if (isApproved) {
                          Navigator.push(
                            context, 
                            MaterialPageRoute(
                              builder: (_) => ManageGamesScreen(
                                user: user, 
                                fieldId: docId, 
                                fieldName: data['fieldName'] ?? "Unknown"
                              )
                            )
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("ARENA PENDING APPROVAL."), backgroundColor: Colors.black));
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 24),
                        decoration: BoxDecoration(
                          color: Colors.white, 
                          border: Border.all(color: Colors.black, width: 4), 
                          borderRadius: BorderRadius.circular(16), 
                          boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))]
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
                                      Expanded(
                                        child: Text((data['fieldName'] ?? "UNKNOWN").toUpperCase(), 
                                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, height: 1.1, letterSpacing: -0.5)),
                                      ),
                                      const SizedBox(width: 12),
                                      _buildStatusBadge(isApproved),
                                    ],
                                  ),
                                  const SizedBox(height: 8), 
                                  
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.location_on, size: 16, color: Colors.black54),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          displayLocation.toUpperCase(), 
                                          style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.black54, fontSize: 13)
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: isApproved ? Colors.black : Colors.black12,
                                borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12)),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                isApproved ? "TAP TO MANAGE GAMES" : "AWAITING ADMIN APPROVAL", 
                                style: TextStyle(color: isApproved ? Colors.white : Colors.black38, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 0.5)
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(bool isApproved) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isApproved ? const Color(0xFF50D37F) : Colors.amberAccent,
        border: Border.all(color: Colors.black, width: 2),
        borderRadius: BorderRadius.circular(6)
      ),
      child: Text(isApproved ? "LIVE" : "PENDING", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10)),
    );
  }
}