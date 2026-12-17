import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../data/supabase_client.dart';
import '../../services/authentication_service.dart';
import '../owner/owner_dashboard.dart';

class UpgradeToOwnerScreen extends StatefulWidget {
  final JomBolaUser user;

  const UpgradeToOwnerScreen({required this.user});

  @override
  _UpgradeToOwnerScreenState createState() => _UpgradeToOwnerScreenState();
}

class _UpgradeToOwnerScreenState extends State<UpgradeToOwnerScreen> {
  final _businessNameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;

  Future<void> _upgradeAccount() async {
    if (_businessNameController.text.isEmpty || _phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("WE NEED YOUR DETAILS TO UPGRADE YOU.")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 🔥 1. UPDATE PROFILE: Flip their role from 'player' to 'field_owner'
      await AuthService.updateProfile(widget.user.uid, {
        'role': 'field_owner',
        'businessName': _businessNameController.text.trim(),
        'contactNumber': _phoneController.text.trim(),
      });

      // 🔥 2. UPDATE LOCAL USER OBJECT
      JomBolaUser upgradedUser = JomBolaUser(
        uid: widget.user.uid,
        email: widget.user.email,
        role: 'field_owner',
        businessName: _businessNameController.text.trim(),
      );

      // 🔥 3. EJECT THEM FROM THE PLAYER APP AND THROW THEM INTO THE OWNER HQ
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context, 
          MaterialPageRoute(builder: (_) => OwnerDashboard(user: upgradedUser)), 
          (route) => false // This destroys the back button so they can't swipe back to the player feed
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("WELCOME TO THE BIG LEAGUES."), backgroundColor: Color(0xFFFF6B00))
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: ${errorMessage(e)}")));
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // THE PITCH
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFF6B00), // Owner Orange
                border: Border.all(color: Colors.black, width: 4),
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(8, 8))],
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.business_center, size: 50, color: Colors.black),
                  SizedBox(height: 16),
                  Text("TURN EMPTY\nSLOTS INTO\nREVENUE.", style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: -2, height: 1.0, color: Colors.black)),
                  SizedBox(height: 12),
                  Text("Upgrade to a Field Owner account today. List your arenas, manage games, and get paid.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black87)),
                ],
              ),
            ),
            
            const SizedBox(height: 40),
            
            // THE FORM
            const Text("BUSINESS DETAILS", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: -1)),
            const SizedBox(height: 16),
            
            _buildNeoInput(controller: _businessNameController, hint: "Arena / Brand Name", icon: Icons.sports_soccer),
            const SizedBox(height: 16),
            _buildNeoInput(controller: _phoneController, hint: "Contact Number", icon: Icons.phone, isNumber: true),

            const SizedBox(height: 40),

            // THE TRIGGER
            _isLoading 
              ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF6B00)))
              : GestureDetector(
                  onTap: _upgradeAccount,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [BoxShadow(color: Color(0xFFFF6B00), offset: Offset(6, 6))],
                    ),
                    alignment: Alignment.center,
                    child: const Text("BECOME A PARTNER", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
                  ),
                ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildNeoInput({required TextEditingController controller, required String hint, required IconData icon, bool isNumber = false}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black, width: 3),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
      ),
      child: TextField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.phone : TextInputType.text,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon, color: Colors.black), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 18)),
      ),
    );
  }
}