import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/user_model.dart';
import '../login_screen.dart';
import 'package:url_launcher/url_launcher.dart'; 
import '../../utils/notification_service.dart';

class HQDashboardScreen extends StatefulWidget {
  final JomBolaUser user;

  const HQDashboardScreen({super.key, required this.user});

  @override
  _HQDashboardScreenState createState() => _HQDashboardScreenState();
}

class _HQDashboardScreenState extends State<HQDashboardScreen> {
  int _activeTab = 0; 
  bool _isProcessing = false;
  
  // 🔥 NEW: TRIBUNAL SEARCH ENGINE STATE
  String _userSearchQuery = "";

  // ==========================================
  // 🔥 CORE 1: THE GATEKEEPER
  // ==========================================
  Future<void> _launchGPS(BuildContext context, String? mapLink) async {
    if (mapLink == null || mapLink.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("NO GPS LINK PROVIDED.", style: TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Colors.redAccent));
      return;
    }
    final Uri url = Uri.parse(mapLink);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("INVALID LINK FORMAT.", style: TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Colors.redAccent));
    }
  }

  Future<void> _processApplication(String fieldDocId, String ownerEmail, String arenaName, bool isApproved) async {
    setState(() => _isProcessing = true);

    try {
      if (isApproved) {
        await FirebaseFirestore.instance.collection('fields').doc(fieldDocId).update({
          'isApproved': true,
          'approvedAt': FieldValue.serverTimestamp(),
          'approvedBy': widget.user.email,
        });

        QuerySnapshot userQuery = await FirebaseFirestore.instance.collection('users').where('email', isEqualTo: ownerEmail).get();
        if (userQuery.docs.isNotEmpty) {
          String targetUserId = userQuery.docs.first.id;
          await FirebaseFirestore.instance.collection('users').doc(targetUserId).update({'role': 'field_owner'});
          
          await NotificationService.sendInAppNotification(
            targetUserId: targetUserId,
            type: 'SYSTEM',
            title: 'ARENA AUTHORIZED',
            message: 'HQ has verified $arenaName. You are cleared to host matches.',
          );
        }
      } else {
        await FirebaseFirestore.instance.collection('fields').doc(fieldDocId).delete();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isApproved ? "NEW FIELD HAS BEEN ADDED" : "APPLICATION TERMINATED.", style: const TextStyle(fontWeight: FontWeight.w900)), backgroundColor: isApproved ? const Color(0xFF39B54A) : Colors.redAccent));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("SYSTEM ERROR: $e"), backgroundColor: Colors.black));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // ==========================================
  // 🔥 CORE 2: THE MEGAPHONE
  // ==========================================
  final _broadcastTitleController = TextEditingController();
  final _broadcastMsgController = TextEditingController();
  String _broadcastTarget = "ALL"; 

  Future<void> _fireBroadcast() async {
    if (_broadcastTitleController.text.isEmpty || _broadcastMsgController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("FILL ALL INFORMATION BEFORE BROADCASTING.", style: TextStyle(fontWeight: FontWeight.w900))));
      return;
    }
    setState(() => _isProcessing = true);

    try {
      Query query = FirebaseFirestore.instance.collection('users');
      if (_broadcastTarget == "PLAYERS") query = query.where('role', isEqualTo: 'player');
      if (_broadcastTarget == "OWNERS") query = query.where('role', isEqualTo: 'field_owner');
      
      QuerySnapshot usersSnap = await query.get();
      WriteBatch batch = FirebaseFirestore.instance.batch();

      int count = 0;
      for (var doc in usersSnap.docs) {
        DocumentReference notifRef = FirebaseFirestore.instance.collection('users').doc(doc.id).collection('notifications').doc();
        batch.set(notifRef, {
          'type': 'SYSTEM',
          'title': _broadcastTitleController.text.trim().toUpperCase(),
          'message': _broadcastMsgController.text.trim(),
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
        count++;
        if (count >= 490) break; 
      }

      await batch.commit();
      _broadcastTitleController.clear();
      _broadcastMsgController.clear();
      
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("TRANSMISSION SENT TO $count USERS.", style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.black)), backgroundColor: const Color(0xFFFFD700)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("BROADCAST FAILED: $e", style: const TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Colors.redAccent));
    }
    setState(() => _isProcessing = false);
  }

  // ==========================================
  // 🔥 CORE 3: THE TRIBUNAL
  // ==========================================
  Future<void> _toggleUserBan(String uid, bool isCurrentlyBanned) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({'isBanned': !isCurrentlyBanned});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(!isCurrentlyBanned ? "USER SUSPENDED." : "USER REINSTATED.", style: const TextStyle(fontWeight: FontWeight.w900))));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("ERROR: $e")));
    }
  }

  // ==========================================
  // 🎨 UI RENDERING
  // ==========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("HQ GROUND CONTROL.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => LoginScreen()), (route) => false);
            },
          )
        ],
        bottom: PreferredSize(preferredSize: const Size.fromHeight(8.0), child: Container(color: const Color(0xFFFFD700), height: 8.0)), 
      ),
      body: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: Colors.black, width: 4))),
                child: Row(
                  children: [
                    _buildTab(0, "ARENAS", Icons.business_center),
                    const SizedBox(width: 8),
                    _buildTab(1, "BROADCAST", Icons.campaign),
                    const SizedBox(width: 8),
                    _buildTab(2, "USERS", Icons.group),
                  ],
                ),
              ),
              Expanded(
                child: _activeTab == 0 ? _buildArenaQueue() 
                     : _activeTab == 1 ? _buildMegaphone() 
                     : _buildTribunal(),
              ),
            ],
          ),

          if (_isProcessing)
            Container(
              color: Colors.black.withOpacity(0.8),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Color(0xFFFFD700), strokeWidth: 6),
                    SizedBox(height: 24),
                    Text("EXECUTING HQ DIRECTIVE...", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1)),
                  ],
                ),
              ),
            )
        ],
      ),
    );
  }

  Widget _buildTab(int index, String label, IconData icon) {
    bool isActive = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? Colors.black : Colors.white,
            border: Border.all(color: Colors.black, width: 3),
            borderRadius: BorderRadius.circular(8),
            boxShadow: isActive ? [] : const [BoxShadow(color: Colors.black, offset: Offset(2, 2))]
          ),
          child: Column(
            children: [
              Icon(icon, color: isActive ? const Color(0xFFFFD700) : Colors.black, size: 20),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: isActive ? Colors.white : Colors.black)),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // TAB 1: THE ARENA QUEUE UI
  // ==========================================
  Widget _buildArenaQueue() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('fields').where('isApproved', isEqualTo: false).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text("DATABASE CONNECTION FAILED.", style: TextStyle(fontWeight: FontWeight.w900)));
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.black));

        var requests = snapshot.data!.docs;
        if (requests.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.security, size: 80, color: Colors.black12),
                const SizedBox(height: 16),
                const Text("PERIMETER SECURE.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Colors.black26, letterSpacing: -1)),
                const Text("No pending arena applications.", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black26)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(24),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            var data = requests[index].data() as Map<String, dynamic>;
            return _buildApplicationCard(data, requests[index].id);
          },
        );
      },
    );
  }

  Widget _buildApplicationCard(Map<String, dynamic> data, String fieldDocId) {
    String ownerEmail = data['ownerEmail'] ?? 'NO EMAIL';
    String arenaName = data['fieldName'] ?? 'UNNAMED ARENA';
    String location = data['location'] ?? 'NO LOCATION SPECIFIED';
    String mapLink = data['mapLink'] ?? ''; 
    List facilities = data['facilities'] ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))]),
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
                  children: [
                    // Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(4)), child: const Text("NEW INTEL", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black54))),
                    Expanded(child: Text(ownerEmail.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFF4169E1)), textAlign: TextAlign.right, overflow: TextOverflow.ellipsis)),
                  ],
                ),
                const SizedBox(height: 16),
                Text(arenaName.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: -1, height: 1.0)),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on, size: 16, color: Colors.black54),
                    const SizedBox(width: 8),
                    Expanded(child: Text(location.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54))),
                  ],
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => _launchGPS(context, mapLink),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.black, width: 2), boxShadow: const [BoxShadow(color: Color(0xFF4169E1), offset: Offset(2, 2))]),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.radar, color: Colors.black, size: 14),
                      SizedBox(width: 6),
                      Text("VERIFY GPS LINK", style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 0.5)),
                    ]),
                  ),
                ),
                if (facilities.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(color: Colors.black12, thickness: 2),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: facilities.map((f) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFF4F4F0), border: Border.all(color: Colors.black, width: 2), borderRadius: BorderRadius.circular(4)), child: Text(f.toString().toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black)))).toList(),
                  ),
                ]
              ],
            ),
          ),
          Row(
            children: [
              Expanded(child: GestureDetector(onTap: () => _processApplication(fieldDocId, ownerEmail, arenaName, false), child: Container(padding: const EdgeInsets.symmetric(vertical: 20), decoration: const BoxDecoration(color: Colors.redAccent, border: Border(top: BorderSide(color: Colors.black, width: 4), right: BorderSide(color: Colors.black, width: 2)), borderRadius: BorderRadius.only(bottomLeft: Radius.circular(12))), alignment: Alignment.center, child: const Text("REJECT", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black))))),
              Expanded(child: GestureDetector(onTap: () => _processApplication(fieldDocId, ownerEmail, arenaName, true), child: Container(padding: const EdgeInsets.symmetric(vertical: 20), decoration: const BoxDecoration(color: Color(0xFF39B54A), border: Border(top: BorderSide(color: Colors.black, width: 4), left: BorderSide(color: Colors.black, width: 2)), borderRadius: BorderRadius.only(bottomRight: Radius.circular(12))), alignment: Alignment.center, child: const Text("APPROVE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black))))),
            ],
          )
        ],
      ),
    );
  }

  // ==========================================
  // TAB 2: THE MEGAPHONE UI
  // ==========================================
  Widget _buildMegaphone() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("SYSTEM NOTIFICATION", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -2, height: 1.0)),
          const SizedBox(height: 8),
          const Text("Push a direct notification to user devices.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black54)),
          const SizedBox(height: 32),
          
          const Text("TARGET AUDIENCE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black38)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildTargetChip("ALL")), const SizedBox(width: 8),
              Expanded(child: _buildTargetChip("PLAYERS")), const SizedBox(width: 8),
              Expanded(child: _buildTargetChip("OWNERS")),
            ],
          ),
          const SizedBox(height: 24),

          _buildInputField("TRANSMISSION TITLE", "e.g., SERVER MAINTENANCE", _broadcastTitleController, maxLines: 1),
          const SizedBox(height: 16),
          _buildInputField("MESSAGE PAYLOAD", "Type your announcement here...", _broadcastMsgController, maxLines: 4),
          const SizedBox(height: 32),

          GestureDetector(
            onTap: _fireBroadcast,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(color: const Color(0xFFFFD700), border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))]),
              alignment: Alignment.center,
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.campaign, color: Colors.black),
                SizedBox(width: 8),
                Text("INITIATE BROADCAST", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetChip(String label) {
    bool isActive = _broadcastTarget == label;
    return GestureDetector(
      onTap: () => setState(() => _broadcastTarget = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(color: isActive ? Colors.black : Colors.white, border: Border.all(color: Colors.black, width: 2), borderRadius: BorderRadius.circular(8)),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: isActive ? Colors.white : Colors.black)),
      ),
    );
  }

  Widget _buildInputField(String label, String hint, TextEditingController controller, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black38)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 3), borderRadius: BorderRadius.circular(8)),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
            decoration: InputDecoration(hintText: hint, hintStyle: const TextStyle(color: Colors.black26), border: InputBorder.none, contentPadding: const EdgeInsets.all(16)),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // TAB 3: THE TRIBUNAL UI (UPGRADED!)
  // ==========================================
  Widget _buildTribunal() {
    return Column(
      children: [
        // 🔥 1. THE NEW SEARCH BAR
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.black, width: 3),
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]
            ),
            child: TextField(
              onChanged: (val) => setState(() => _userSearchQuery = val.toLowerCase()),
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
              decoration: const InputDecoration(
                hintText: "SEARCH USERS BY EMAIL...",
                hintStyle: TextStyle(color: Colors.black38),
                prefixIcon: Icon(Icons.search, color: Colors.black),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ),

        // 🔥 2. THE FILTERED USER LIST
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Center(child: Text("SYSTEM OFFLINE."));
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.black));

              var allUsers = snapshot.data?.docs ?? [];
              
              // Apply Local Search Filter
              var filteredUsers = allUsers.where((doc) {
                var data = doc.data() as Map<String, dynamic>;
                String email = (data['email'] ?? '').toLowerCase();
                return email.contains(_userSearchQuery);
              }).toList();

              if (filteredUsers.isEmpty) {
                return const Center(child: Text("NO PERSONNEL FOUND.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black26, fontSize: 18)));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(24),
                itemCount: filteredUsers.length,
                itemBuilder: (context, index) {
                  var data = filteredUsers[index].data() as Map<String, dynamic>;
                  bool isBanned = data['isBanned'] ?? false;
                  String rawRole = (data['role'] ?? 'player').toString().toUpperCase();
                  
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isBanned ? Colors.black12 : Colors.white, 
                      border: Border.all(color: Colors.black, width: 3), 
                      borderRadius: BorderRadius.circular(12)
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data['email'] ?? 'Unknown', 
                                style: TextStyle(
                                  fontWeight: FontWeight.w900, 
                                  fontSize: 16, 
                                  color: isBanned ? Colors.black54 : Colors.black, 
                                  decoration: isBanned ? TextDecoration.lineThrough : null
                                )
                              ),
                              const SizedBox(height: 8),
                              
                              // 🔥 3. THE MULTI-BADGE ROW
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _buildUserBadges(rawRole),
                              )
                            ],
                          ),
                        ),
                        Switch(
                          value: isBanned,
                          activeColor: Colors.redAccent,
                          inactiveThumbColor: Colors.black,
                          inactiveTrackColor: Colors.black12,
                          onChanged: (val) => _toggleUserBan(filteredUsers[index].id, !val),
                        )
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // Helper function to build the dynamic roles
  List<Widget> _buildUserBadges(String role) {
    List<Widget> badges = [];

    // EVERYONE is fundamentally a player in the app
    badges.add(_buildRoleBadge("PLAYER", const Color(0xFF4169E1)));

    // Stack their specific authority role next to it
    if (role == 'FIELD_OWNER') {
      badges.add(_buildRoleBadge("FIELD OWNER", const Color(0xFFFF6B00)));
    } else if (role == 'STAFF' || role == 'ADMIN') {
      badges.add(_buildRoleBadge(role, const Color(0xFF39B54A)));
    }

    return badges;
  }

  Widget _buildRoleBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color, 
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.black, width: 1.5) // Adds that brutalist crunch
      ),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 9, color: Colors.white, letterSpacing: 0.5)),
    );
  }
}