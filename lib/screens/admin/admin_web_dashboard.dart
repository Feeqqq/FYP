import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import 'hq_dashboard_screen.dart'; 
import 'package:firebase_auth/firebase_auth.dart';
import '../login_screen.dart';
import 'admin_payout_screen.dart'; 
import 'package:cloud_firestore/cloud_firestore.dart'; // 🔥 IMPORT ADDED FOR BROADCASTS
import 'admin_player_review_screen.dart'; // 🔥 Add this near your other imports

class AdminWebDashboard extends StatefulWidget {
  final JomBolaUser user;

  const AdminWebDashboard({super.key, required this.user});

  @override
  _AdminWebDashboardState createState() => _AdminWebDashboardState();
}

class _AdminWebDashboardState extends State<AdminWebDashboard> {
  int _selectedIndex = 0;

  // 🔥 1. THE BROADCAST VARIABLES
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  // 🔥 2. THE BROADCAST DIALOG UI
  void _showBroadcastDialog() {
    _titleController.clear();
    _messageController.clear();

    showDialog(
      context: context,
      builder: (context) {
        bool isSending = false;
        
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFFF4F4F0),
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: BorderSide(color: Colors.black, width: 4)),
              title: const Text("GLOBAL BROADCAST", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -1)),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("This will send a push notification to EVERY registered device. Use with caution.", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.redAccent)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _titleController,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                      decoration: const InputDecoration(
                        labelText: "Notification Title (e.g. SERVER UPDATE)",
                        labelStyle: TextStyle(fontWeight: FontWeight.bold, color: Colors.black54),
                        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.black, width: 2)),
                        focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF6B00), width: 3)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _messageController,
                      maxLines: 3,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      decoration: const InputDecoration(
                        labelText: "Notification Message",
                        labelStyle: TextStyle(fontWeight: FontWeight.bold, color: Colors.black54),
                        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.black, width: 2)),
                        focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF6B00), width: 3)),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("CANCEL", style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w900)),
                ),
                GestureDetector(
                  onTap: isSending ? null : () async {
                    if (_titleController.text.isEmpty || _messageController.text.isEmpty) return;
                    
                    setDialogState(() => isSending = true);

                    try {
                      // 🔥 THIS TRIGGERS YOUR BACKEND CLOUD FUNCTION
                      await FirebaseFirestore.instance.collection('broadcasts').add({
                        'title': _titleController.text,
                        'message': _messageController.text,
                        'timestamp': FieldValue.serverTimestamp(),
                        'sentBy': widget.user.email,
                      });

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text("BROADCAST DEPLOYED GLOBALLY.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)), 
                          backgroundColor: Color(0xFF39B54A)
                        ));
                      }
                    } catch (e) {
                      setDialogState(() => isSending = false);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("ERROR: $e", style: const TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Colors.redAccent));
                      }
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(color: isSending ? Colors.black38 : Colors.black, border: Border.all(color: Colors.black, width: 2)),
                    child: Text(isSending ? "SENDING..." : "DEPLOY", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  ),
                )
              ],
            );
          }
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEBEBE6),
      body: Row(
        children: [
          // 🔥 THE WEB SIDEBAR
          Container(
            width: 250,
            decoration: const BoxDecoration(
              color: Colors.black,
              border: Border(right: BorderSide(color: Color(0xFFFFD700), width: 4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("JOMBOLA", style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.w900, fontSize: 32, letterSpacing: -2)),
                      const Text("HQ COMMAND", style: TextStyle(color: Colors.white54, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 2)),
                      const SizedBox(height: 24),
                      Text("ADMIN: ${widget.user.email.split('@')[0].toUpperCase()}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                ),
                const Divider(color: Colors.white24, thickness: 1),
                
                // NAVIGATION LINKS
                _buildNavItem(Icons.admin_panel_settings, "HQ Ground Control", 0),
                _buildNavItem(Icons.account_balance, "Financials (Ledger)", 1),
                _buildNavItem(Icons.gavel, "Tribunal (Reviews)", 3), // 🔥 THE NEW BUTTON
                _buildNavItem(Icons.data_exploration, "Platform Analytics", 2),
                                
                const SizedBox(height: 16),
                const Divider(color: Colors.white24, thickness: 1),
                
                // 🔥 3. THE NEW BROADCAST TRIGGER BUTTON
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: GestureDetector(
                    onTap: _showBroadcastDialog, // Opens the modal
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF6B00), // Action Orange
                        border: Border.all(color: Colors.white, width: 2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.campaign, color: Colors.black, size: 20),
                          SizedBox(width: 8),
                          Text("SEND BROADCAST", style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ),

                const Spacer(),
                const Divider(color: Colors.white24, thickness: 1),
                
                // LOGOUT BUTTON
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.redAccent),
                  title: const Text("System Logout", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  onTap: () async {
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => LoginScreen()), (r) => false);
                  },
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),

          // THE MAIN DESKTOP CONTENT AREA
          Expanded(
            child: _getDesktopContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String title, int index) {
    bool isActive = _selectedIndex == index;
    return ListTile(
      leading: Icon(icon, color: isActive ? const Color(0xFFFFD700) : Colors.white54),
      title: Text(title, style: TextStyle(color: isActive ? Colors.white : Colors.white54, fontWeight: isActive ? FontWeight.w900 : FontWeight.normal)),
      tileColor: isActive ? Colors.white.withOpacity(0.1) : Colors.transparent,
      onTap: () => setState(() => _selectedIndex = index),
    );
  }

  Widget _getDesktopContent() {
    switch (_selectedIndex) {
      case 0:
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800), 
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: HQDashboardScreen(user: widget.user),
            ),
          ),
        );
      case 1:
        return const AdminPayoutScreen(); 
      case 2:
        return const Center(child: Text("PLATFORM ANALYTICS COMING SOON", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Colors.black26)));
      case 3:
        return const AdminPlayerReviewScreen(); // 🔥 ROUTES TO THE NEW TRIBUNAL SCREEN
      default:
        return const SizedBox();
    }
  }
}