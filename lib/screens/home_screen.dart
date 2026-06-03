import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // 👈 Needed for logout

import '../../models/user_model.dart';
import 'game_details_screen.dart';
import 'login_screen.dart'; // 👈 Needed to route back to login

class PlayerHomeScreen extends StatelessWidget {
  final JomBolaUser user;

  const PlayerHomeScreen({required this.user});

  // 🔥 THE PLAYER'S ESCAPE HATCH (NEO-BRUTALIST DRAWER)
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
                color: Color(0xFF39B54A), // Player Green
                border: Border(
                  bottom: BorderSide(color: Colors.black, width: 4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.sports_soccer,
                    size: 40,
                    color: Colors.black,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user.email
                        .split('@')[0]
                        .toUpperCase(), // Quick username from email
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 24,
                      letterSpacing: -1,
                      color: Colors.black,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            _buildDrawerItem(
              icon: Icons.history,
              title: "MY BOOKINGS",
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("COMING SOON."),
                    backgroundColor: Colors.black,
                  ),
                );
              },
            ),

            _buildDrawerItem(
              icon: Icons.settings,
              title: "SETTINGS",
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("COMING SOON."),
                    backgroundColor: Colors.black,
                  ),
                );
              },
            ),

            const Spacer(),
            const Divider(color: Colors.black, thickness: 4, height: 0),

            // 🚨 THE EJECT BUTTON TO GET BACK TO LOGIN
            GestureDetector(
              onTap: () async {
                await FirebaseAuth.instance
                    .signOut(); // Kills the Firebase Session
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => LoginScreen()),
                    (route) => false,
                  );
                }
              },
              child: Container(
                color: Colors.redAccent,
                padding: const EdgeInsets.all(24),
                child: const Row(
                  children: [
                    Icon(Icons.logout, color: Colors.black, size: 28),
                    SizedBox(width: 16),
                    Text(
                      "LOGOUT",
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      leading: Icon(icon, color: Colors.black, size: 28),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 18,
          color: Colors.black,
          letterSpacing: -0.5,
        ),
      ),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      drawer: _buildNeoDrawer(context), // 👈 DRAWER ATTACHED HERE
      appBar: AppBar(
        backgroundColor: const Color(0xFF39B54A), // JomBola Green
        title: const Text(
          "THE FEED.",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 28,
            color: Colors.black,
            letterSpacing: -2,
          ),
        ),
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(
          color: Colors.black,
          size: 32,
        ), // Hamburger Menu Icon
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4.0),
          child: Container(color: Colors.black, height: 4.0),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              "JOIN A\nMATCH.",
              style: TextStyle(
                fontSize: 50,
                fontWeight: FontWeight.w900,
                letterSpacing: -3,
                height: 0.85,
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('matches')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return Center(child: Text("ERROR: ${snapshot.error}"));
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.black),
                  );

                var matches = snapshot.data!.docs;

                if (matches.isEmpty) {
                  return const Center(
                    child: Text(
                      "NO MATCHES FOUND. CHECK BACK LATER.",
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Colors.black26,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: matches.length,
                  itemBuilder: (context, index) {
                    var match = matches[index].data() as Map<String, dynamic>;
                    String matchId = matches[index].id;

                    return _buildPlayerMatchCard(context, match, matchId);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerMatchCard(
    BuildContext context,
    Map<String, dynamic> match,
    String id,
  ) {
    List joined = match['joinedPlayers'] ?? [];
    int slots = match['totalSlots'] ?? 10;
    bool isFull = joined.length >= slots;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => GameDetailsScreen(matchId: id, user: user),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.black, width: 4),
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: Colors.black, offset: Offset(6, 6)),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        match['date'] ?? "TBA",
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: Color(0xFF39B54A),
                        ),
                      ),
                      Text(
                        "RM ${match['pricePerPlayer'] ?? '0'}",
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    (match['title'] ?? "MATCH").toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 24,
                      letterSpacing: -1,
                    ),
                  ),
                  Text(
                    "@ ${match['fieldName'] ?? 'Arena'}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: isFull ? Colors.black26 : Colors.black,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                isFull
                    ? "MATCH FULL"
                    : "LACE UP - ${slots - joined.length} SLOTS LEFT",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
