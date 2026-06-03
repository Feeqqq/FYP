import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb; // 🔥 1. THE WEB DETECTOR

import '../models/user_model.dart';
import 'player/player_home_screen.dart';
// import 'owner/owner_dashboard.dart';
import 'admin/hq_dashboard_screen.dart';
import 'admin/admin_web_dashboard.dart'; // 🔥 2. IMPORT THE WEB DASHBOARD
import 'staff/staff_dashboard.dart'; 


class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLogin = true; // Toggles between Login and Signup
  bool _isLoading = false;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  Future<void> _authenticate() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("FILL ALL FIELDS.")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      UserCredential userCred;
      if (_isLogin) {
        // LOG IN
        userCred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      } else {
        // SIGN UP (Defaults to 'player' role)
        userCred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        
        // Create user profile in Firestore
        await FirebaseFirestore.instance.collection('users').doc(userCred.user!.uid).set({
          'uid': userCred.user!.uid,
          'email': userCred.user!.email,
          'role': 'player', // Everyone starts as a player
          'createdAt': Timestamp.now(),
        });
      }

      // 🔥 THE SMART ROUTER: Fetch user data and send them to the right dashboard
      DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(userCred.user!.uid).get();
      
      if (userDoc.exists) {
        JomBolaUser currentUser = JomBolaUser.fromMap(userDoc.data()! as Map<String, dynamic>, userDoc.id);
        
        if (mounted) {
          
          // ==========================================
          // 🔥 3. THE ADMIN CROSS-PLATFORM ROUTER
          // ==========================================
          if (currentUser.role == 'admin') {
            if (kIsWeb) {
              // THEY ARE ON A COMPUTER
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AdminWebDashboard(user: currentUser)));
            } else {
              // THEY ARE ON A PHONE
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HQDashboardScreen(user: currentUser)));
            }
          } 

          // else if (currentUser.role == 'field_owner') {
          //   Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => OwnerDashboard(user: currentUser)));
          // } 
          
          else if (currentUser.role == 'staff') {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => StaffDashboard(user: currentUser)));
          } else {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => PlayerHomeScreen(user: currentUser)));
          }
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().split('] ').last)));
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // THE MASSIVE LOGO TEXT
                const Text("JOM\nBOLA.", style: TextStyle(fontSize: 70, fontWeight: FontWeight.w900, letterSpacing: -4, height: 0.9, color: Colors.black)),
                const SizedBox(height: 8),
                Text(_isLogin ? "ENTER THE ARENA." : "JOIN THE SQUAD.", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.black54, letterSpacing: -0.5)),
                
                const SizedBox(height: 48),

                // CHUNKY INPUTS
                _buildNeoInput(controller: _emailController, hint: "EMAIL", icon: Icons.alternate_email, isObscure: false),
                const SizedBox(height: 16),
                _buildNeoInput(controller: _passwordController, hint: "PASSWORD", icon: Icons.lock_outline, isObscure: true),
                
                const SizedBox(height: 40),

                // THE PRIMARY ACTION BUTTON
                _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Colors.black))
                  : GestureDetector(
                      onTap: _authenticate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(
                          color: const Color(0xFF39B54A), // JomBola Green
                          border: Border.all(color: Colors.black, width: 4),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))],
                        ),
                        alignment: Alignment.center,
                        child: Text(_isLogin ? "LOGIN" : "CREATE ACCOUNT", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Colors.black, letterSpacing: -0.5)),
                      ),
                    ),

                const SizedBox(height: 24),

                // THE NEW 100,000x BETTER TOGGLE UX
                GestureDetector(
                  onTap: () => setState(() => _isLogin = !_isLogin),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: const TextStyle(fontSize: 15, color: Colors.black54, fontWeight: FontWeight.bold, letterSpacing: -0.5),
                        children: [
                          TextSpan(text: _isLogin ? "New to the pitch?  " : "Already in the squad?  "),
                          TextSpan(
                            text: _isLogin ? "CREATE ACCOUNT" : "LOG IN",
                            style: const TextStyle(
                              color: Colors.black, 
                              fontWeight: FontWeight.w900, 
                              decoration: TextDecoration.underline, 
                              decorationThickness: 3, 
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNeoInput({required TextEditingController controller, required String hint, required IconData icon, required bool isObscure}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black, width: 3),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
      ),
      child: TextField(
        controller: controller,
        obscureText: isObscure,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        decoration: InputDecoration(hintText: hint, hintStyle: const TextStyle(color: Colors.black38), prefixIcon: Icon(icon, color: Colors.black), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 20)),
      ),
    );
  }
}