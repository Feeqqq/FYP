import 'package:flutter/material.dart';
import '../data/profile_repository.dart';
import '../data/supabase_client.dart';
import '../models/user_model.dart'; 

class ProfileScreen extends StatefulWidget {
  final JomBolaUser user;

  const ProfileScreen({required this.user});

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameController;
  String _selectedPosition = "ANY";
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill with existing data so they don't have to re-type it
    _nameController = TextEditingController(text: widget.user.displayName ?? "");
    _selectedPosition = widget.user.preferredPosition ?? "ANY";
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("ENTER A PITCH NAME.")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 🔥 PUSH TO PROFILE REPOSITORY
      await ProfileRepository.updateUser(widget.user.uid, {
        'displayName': _nameController.text.trim().toUpperCase(), // Force uppercase
        'preferredPosition': _selectedPosition,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("DOSSIER UPDATED."), backgroundColor: Color(0xFF39B54A))
        );
        Navigator.pop(context); // Send them back
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: ${errorMessage(e)}")));
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isOwner = widget.user.role == 'field_owner';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("IDENTITY.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "YOUR\nPROFILE.", 
              style: TextStyle(fontSize: 50, fontWeight: FontWeight.w900, letterSpacing: -3, height: 0.9, color: Colors.black)
            ),
            const SizedBox(height: 40),

            // --- 1. THE LOCKED ID CARD (Your original design) ---
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.black, width: 4),
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(8, 8))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ROLE BADGE
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isOwner ? const Color(0xFFFF6B00) : const Color(0xFF39B54A),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    child: Text(
                      isOwner ? "FIELD OWNER" : "PLAYER", 
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black)
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  const Text("ACCOUNT EMAIL (LOCKED)", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black38)),
                  Text(widget.user.email, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black54)),
                  
                  const SizedBox(height: 20),
                  const Divider(color: Colors.black, thickness: 2),
                  const SizedBox(height: 20),

                  // THE EDITABLE PITCH NAME
                  const Text("KNOWN AS", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black38)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.characters,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -1),
                    decoration: const InputDecoration(
                      hintText: "ENTER NAME",
                      hintStyle: TextStyle(color: Colors.black26),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 40),

            // --- 2. THE ROLE SELECTOR ---
            const Text("FUTURE ALERTS (PREFERRED POSITION)", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 12),
            
            Row(
              children: [
                Expanded(child: _buildRoleButton("ATTACKER", const Color(0xFFFF6B00))),
                const SizedBox(width: 16),
                Expanded(child: _buildRoleButton("MIDFIELDER", const Color(0xFF39B54A))),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildRoleButton("DEFENDER", const Color(0xFF4169E1))),
                const SizedBox(width: 16),
                Expanded(child: _buildRoleButton("GOALKEEPER", Colors.grey.shade300)), 
              ],
            ),

            const SizedBox(height: 60),

            // --- 3. THE SAVE BUTTON ---
            _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.black))
              : GestureDetector(
                  onTap: _saveProfile,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF39B54A),
                      border: Border.all(color: Colors.black, width: 4),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))],
                    ),
                    alignment: Alignment.center,
                    child: const Text("SAVE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Colors.black, letterSpacing: -0.5)),
                  ),
                ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // 🔥 THE TACTILE RADIO BUTTON
  Widget _buildRoleButton(String role, Color tagColor) {
    bool isSelected = _selectedPosition == role;

    return GestureDetector(
      onTap: () => setState(() => _selectedPosition = role),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.black : Colors.white, 
          border: Border.all(color: Colors.black, width: 3),
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected ? [] : const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(color: tagColor, border: Border.all(color: isSelected ? Colors.white : Colors.black, width: 2), shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(
              role, 
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: isSelected ? Colors.white : Colors.black)
            ),
          ],
        ),
      ),
    );
  }
}