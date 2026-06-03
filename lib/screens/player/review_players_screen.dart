import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ReviewPlayersScreen extends StatefulWidget {
  final String gameId;
  final String fieldName;

  // Notice: We don't even need playersJoined anymore, we let the database do the work!
  const ReviewPlayersScreen({
    super.key, 
    required this.gameId, 
    required this.fieldName, 
  });

  @override
  _ReviewPlayersScreenState createState() => _ReviewPlayersScreenState();
}

class _ReviewPlayersScreenState extends State<ReviewPlayersScreen> {
  final User currentUser = FirebaseAuth.instance.currentUser!;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEBEBE6),
      appBar: AppBar(
        title: const Text("SQUAD REVIEW", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4.0), 
          child: Container(color: const Color(0xFF39B54A), height: 4.0)
        ),
      ),
      // 🔥 WE FETCH THE MATCH DOC TO GET THE "CHECKED IN" LIST
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('matches').doc(widget.gameId).snapshots(),
        builder: (context, matchSnap) {
          if (!matchSnap.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));

          var matchData = matchSnap.data!.data() as Map<String, dynamic>? ?? {};
          
          // 🔥 THE FIX: ONLY pull the emails of people who actually showed up!
          List checkedInEmails = matchData['checkedInEmails'] ?? [];
          
          // Remove ourselves from the list so we don't review ourselves
          List teammates = checkedInEmails.where((email) => email != currentUser.email).toList();

          if (teammates.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.person_off, size: 80, color: Colors.black12),
                  SizedBox(height: 16),
                  Text("NO TEAMMATES TO REVIEW.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Colors.black26, letterSpacing: -1)),
                ],
              )
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  "RATE YOUR SQUAD\nAT ${widget.fieldName.toUpperCase()}", 
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -1, height: 1.1)
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: teammates.length,
                  itemBuilder: (context, index) {
                    String targetEmail = teammates[index];

                    // Now we query the users collection by their email to get their ID and Name
                    return FutureBuilder<QuerySnapshot>(
                      future: FirebaseFirestore.instance.collection('users').where('email', isEqualTo: targetEmail).get(),
                      builder: (context, userSnap) {
                        if (!userSnap.hasData || userSnap.data!.docs.isEmpty) {
                          return const SizedBox.shrink(); 
                        }

                        var userDoc = userSnap.data!.docs.first;
                        var userData = userDoc.data() as Map<String, dynamic>;
                        
                        String targetPlayerId = userDoc.id;
                        String displayName = (userData['name'] ?? userData['email'] ?? "Unknown").toString().split('@')[0].toUpperCase();

                        return GestureDetector(
                          onTap: () => _showCommentDialog(context, targetPlayerId, displayName, targetEmail),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(color: Colors.black, width: 3),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40, height: 40,
                                  decoration: BoxDecoration(color: const Color(0xFF4169E1), border: Border.all(color: Colors.black, width: 2), shape: BoxShape.circle),
                                  child: const Icon(Icons.person, color: Colors.white),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(displayName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: -0.5)),
                                      const Text("TAP TO RATE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black54)),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.rate_review, color: Colors.black),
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
          );
        }
      ),
    );
  }

  // --- THE UPGRADED REVIEW POP-UP (WITH TRIBUNAL LOGIC) ---
  void _showCommentDialog(BuildContext context, String targetUid, String playerName, String targetEmail) {
    TextEditingController commentController = TextEditingController();
    bool isSubmitting = false;
    int selectedRating = 0; 

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: const Color(0xFFF4F4F0),
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: BorderSide(color: Colors.black, width: 4)),
              title: Text("RATE $playerName", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -1)),
              content: Column(
                mainAxisSize: MainAxisSize.min, 
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("SPORTSMANSHIP RATING (REQUIRED)", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black54)),
                  const SizedBox(height: 8),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(5, (index) {
                      return GestureDetector(
                        onTap: () => setState(() => selectedRating = index + 1),
                        child: Icon(
                          index < selectedRating ? Icons.star : Icons.star_border,
                          color: index < selectedRating ? const Color(0xFFFFD700) : Colors.black26,
                          size: 40,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),

                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(
                      labelText: "LEAVE A COMMENT",
                      labelStyle: TextStyle(fontWeight: FontWeight.w900, color: Colors.black54, fontSize: 12),
                      alignLabelWithHint: true,
                      enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.black, width: 2)),
                      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF39B54A), width: 3)),
                    ),
                  ),
                  
                  if (selectedRating == 0 && isSubmitting)
                    const Padding(
                      padding: EdgeInsets.only(top: 8.0),
                      child: Text("SELECT A STAR RATING.", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w900, fontSize: 12)),
                    )
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("CANCEL", style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w900)),
                ),
                
                GestureDetector(
                  onTap: isSubmitting ? null : () async {
                    if (selectedRating == 0) {
                      setState(() => isSubmitting = true); 
                      return; 
                    }
                    
                    setState(() => isSubmitting = true);

                    await FirebaseFirestore.instance.collection('player_reviews').add({
                      'reviewerId': currentUser.uid,
                      'revieweeId': targetUid,
                      'gameId': widget.gameId,
                      'rating': selectedRating, 
                      'comment': commentController.text.trim(), 
                      'timestamp': FieldValue.serverTimestamp(),
                    });

                    // THE TRIBUNAL TRIGGER
                    if (selectedRating <= 2) {
                      await FirebaseFirestore.instance.collection('player_reports').add({
                        'status': 'pending', 
                        'rating': selectedRating,
                        'reportedUserEmail': targetEmail,
                        'reportedUserId': targetUid,
                        'reason': commentController.text.trim().isEmpty ? "Poor sportsmanship rating received." : commentController.text.trim(),
                        'matchFieldName': widget.fieldName,
                        'timestamp': FieldValue.serverTimestamp(),
                      });
                    }

                    if (context.mounted) {
                      Navigator.pop(context); 
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("REVIEW SECURED.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)), 
                          backgroundColor: Color(0xFF39B54A)
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(color: Colors.black, border: Border.all(color: Colors.black, width: 2)),
                    child: isSubmitting && selectedRating > 0
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text("SUBMIT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                  ),
                )
              ],
            );
          }
        );
      },
    );
  }
}