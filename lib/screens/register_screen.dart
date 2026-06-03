import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import 'player/player_home_screen.dart'; // The Green Feed

class RegisterScreen extends StatefulWidget {
  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  Future<void> _register() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("FILL OUT EVERYTHING!"), backgroundColor: Colors.redAccent));
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Create the account in Firebase Auth
      UserCredential userCred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // 2. Set up their default Player Profile in Firestore
      await FirebaseFirestore.instance.collection('users').doc(userCred.user!.uid).set({
        'email': _emailController.text.trim(),
        'role': 'player',      // Default role
        'isApproved': true,    // Players are always approved instantly
        'createdAt': Timestamp.now(),
      });

      // 3. Create the Local JomBolaUser Object
      JomBolaUser newUser = JomBolaUser(
        uid: userCred.user!.uid,
        email: _emailController.text.trim(),
        role: 'player',
        isApproved: true,
      );

      if (mounted) {
        // Drop them straight into the Battle Feed!
        Navigator.pushAndRemoveUntil(
          context, 
          MaterialPageRoute(builder: (_) => PlayerHomeScreen(user: newUser)), 
          (route) => false
        );
      }
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? "REGISTRATION FAILED."), backgroundColor: Colors.redAccent));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, iconTheme: const IconThemeData(color: Colors.black)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("JOIN THE\nSQUAD.", style: TextStyle(fontSize: 60, fontWeight: FontWeight.w900, letterSpacing: -3, height: 0.9, color: Colors.black)),
            const SizedBox(height: 40),
            
            _buildNeoInput(controller: _emailController, hint: "Email Address", icon: Icons.alternate_email),
            const SizedBox(height: 20),
            _buildNeoInput(controller: _passwordController, hint: "Password", icon: Icons.lock_outline, isPassword: true),
            
            const SizedBox(height: 40),
            _isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.black, strokeWidth: 5))
                : GestureDetector(
                    onTap: _register,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(color: const Color(0xFF3A86FF), border: Border.all(color: Colors.black, width: 4), borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))]),
                      alignment: Alignment.center,
                      child: const Text("CREATE ACCOUNT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: 1)),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildNeoInput({required TextEditingController controller, required String hint, required IconData icon, bool isPassword = false}) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 3), borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]),
      child: TextField(controller: controller, obscureText: isPassword, style: const TextStyle(fontWeight: FontWeight.bold), decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon, color: Colors.black), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 20))),
    );
  }
}