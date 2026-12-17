import 'package:flutter/material.dart';
import '../data/profile_repository.dart';
import '../data/supabase_client.dart';
import '../services/authentication_service.dart';

class OwnerApplyScreen extends StatefulWidget {
  @override
  _OwnerApplyScreenState createState() => _OwnerApplyScreenState();
}

class _OwnerApplyScreenState extends State<OwnerApplyScreen> {
  final _businessNameController = TextEditingController();
  bool _isSubmitting = false;

  Future<void> _submitApplication() async {
    if (_businessNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("WE NEED A BUSINESS NAME!"), backgroundColor: Colors.redAccent));
      return;
    }

    final user = await AuthService.getCurrentUser();
    if (user == null) return;

    setState(() => _isSubmitting = true);

    try {
      // 🔥 Upgrade their account!
      await ProfileRepository.updateUser(user.uid, {
        'role': 'field_owner',
        'businessName': _businessNameController.text.trim().toUpperCase(),
        'isApproved': false, // 🔒 LOCK IT DOWN: Admin must approve them!
      });

      if (mounted) {
        // Go back to the Player Screen. The Drawer will now say "HQ PENDING APPROVAL"
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("APPLICATION SENT TO HQ!"), backgroundColor: Color(0xFFFF6B00)) // Orange
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: ${errorMessage(e)}"), backgroundColor: Colors.redAccent));
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B00), // Orange for Business
        title: const Text("PARTNER WITH US", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -1, color: Colors.black)),
        centerTitle: false,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4.0), child: Container(color: Colors.black, height: 4.0)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.handshake, size: 80, color: Colors.black),
            const SizedBox(height: 20),
            const Text("BECOME AN\nARENA BOSS.", style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -1.5, height: 1.0)),
            const SizedBox(height: 16),
            const Text("Upgrade your account to host matches, manage fields, and collect revenue directly through JomBola.", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54)),
            const SizedBox(height: 40),
            
            Container(
              decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 3), borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]),
              child: TextField(
                controller: _businessNameController,
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                decoration: const InputDecoration(hintText: "Registered Business Name", prefixIcon: Icon(Icons.business, color: Colors.black), border: InputBorder.none, contentPadding: EdgeInsets.symmetric(vertical: 20)),
              ),
            ),
            
            const SizedBox(height: 40),

            _isSubmitting
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF6B00), strokeWidth: 5))
                : GestureDetector(
                    onTap: _submitApplication,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(color: const Color(0xFFFF6B00), border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))]),
                      alignment: Alignment.center,
                      child: const Text("SUBMIT APPLICATION", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Colors.black, letterSpacing: 1.0)),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}