import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';

class PostMatchRatingScreen extends StatefulWidget {
  final String matchId;
  final JomBolaUser currentUser;
  final List joinedPlayers;
  final String currentUserTeam;

  const PostMatchRatingScreen({
    super.key,
    required this.matchId,
    required this.currentUser,
    required this.joinedPlayers,
    required this.currentUserTeam,
  });

  @override
  _PostMatchRatingScreenState createState() => _PostMatchRatingScreenState();
}

class _PostMatchRatingScreenState extends State<PostMatchRatingScreen> {
  Map<String, int> _ratings = {};
  Map<String, TextEditingController> _comments = {};
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    for (var player in widget.joinedPlayers) {
      if (player is Map && player['email'] != widget.currentUser.email) {
        _comments[player['email']] = TextEditingController();
      }
    }
  }

  @override
  void dispose() {
    for (var controller in _comments.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submitRatings() async {
    setState(() => _isSubmitting = true);

    try {
      WriteBatch batch = FirebaseFirestore.instance.batch();

      _ratings.forEach((targetEmail, stars) {
        DocumentReference reviewRef = FirebaseFirestore.instance.collection('reviews').doc();
        batch.set(reviewRef, {
          'matchId': widget.matchId,
          'reviewerEmail': widget.currentUser.email,
          'targetEmail': targetEmail,
          'stars': stars,
          'comment': _comments[targetEmail]?.text.trim() ?? "",
          'timestamp': FieldValue.serverTimestamp(),
        });

        // 🔥 THE TRIBUNAL TRIGGER
        if (stars <= 2) {
          DocumentReference reportRef = FirebaseFirestore.instance.collection('player_reports').doc();
          batch.set(reportRef, {
            'status': 'pending', 
            'rating': stars,
            'reportedUserEmail': targetEmail,
            'reportedUserId': targetEmail, // Note: Ideally pass the actual UID if available in joinedPlayers
            'reason': _comments[targetEmail]?.text.trim().isEmpty ?? true ? "Poor sportsmanship rating received." : _comments[targetEmail]?.text.trim(),
            'matchFieldName': "JomBola Arena", // Fallback if match name not passed
            'timestamp': FieldValue.serverTimestamp(),
          });
        }
      });

      DocumentReference matchRef = FirebaseFirestore.instance.collection('matches').doc(widget.matchId);
      batch.update(matchRef, {
        'ratedByEmails': FieldValue.arrayUnion([widget.currentUser.email])
      });

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("REPUTATION SCORES LOCKED IN.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)), backgroundColor: Color(0xFF39B54A)));
        Navigator.pop(context); 
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("SYSTEM ERROR: $e"), backgroundColor: Colors.redAccent));
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("RATE SQUAD.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4.0), child: Container(color: const Color(0xFFFFD700), height: 4.0)), 
      ),
      // 🔥 WE WRAP THE BODY TO FETCH THE LIVE CHECK-IN LIST
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('matches').doc(widget.matchId).get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));

          var matchData = snapshot.data!.data() as Map<String, dynamic>? ?? {};
          List checkedInEmails = matchData['checkedInEmails'] ?? [];

          // 🔥 THE FIX: We filter joinedPlayers down to ONLY those who actually checked in
          List actualAttendees = widget.joinedPlayers.where((p) {
            if (p is Map) return checkedInEmails.contains(p['email']);
            return false;
          }).toList();

          // Now we split the filtered list!
          List teammates = actualAttendees.where((p) => p['team'] == widget.currentUserTeam && p['email'] != widget.currentUser.email).toList();
          List opponents = actualAttendees.where((p) => p['team'] != widget.currentUserTeam && p['email'] != widget.currentUser.email).toList();

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("REPUTATION\nMATTERS.", style: TextStyle(fontSize: 45, fontWeight: FontWeight.w900, letterSpacing: -2, height: 0.9, color: Colors.black)),
                      const SizedBox(height: 8),
                      const Text("Rate your teammates to build the JomBola community. Opponents are optional.", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black54)),
                      const SizedBox(height: 32),

                      // --- TEAMMATES SECTION ---
                      const Text("YOUR SQUAD (REQUIRED)", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.black38)),
                      const SizedBox(height: 12),
                      if (teammates.isEmpty)
                        const Text("No teammates attended.", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black26))
                      else
                        ...teammates.map((p) => _buildRatingCard(p['name'] ?? 'PLAYER', p['email'], p['position'] ?? 'ANY', true)).toList(),

                      const SizedBox(height: 40),

                      // --- OPPONENTS SECTION ---
                      const Text("OPPONENTS (OPTIONAL)", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.black38)),
                      const SizedBox(height: 12),
                      if (opponents.isEmpty)
                        const Text("No opponents attended.", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black26))
                      else
                        ...opponents.map((p) => _buildRatingCard(p['name'] ?? 'PLAYER', p['email'], p['position'] ?? 'ANY', false)).toList(),
                    ],
                  ),
                ),
              ),

              // --- SUBMIT BUTTON ---
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(color: Color(0xFFF4F4F0), border: Border(top: BorderSide(color: Colors.black, width: 3))),
                child: _isSubmitting 
                  ? const Center(child: CircularProgressIndicator(color: Colors.black))
                  : GestureDetector(
                      onTap: () {
                        if (_ratings.length < teammates.length) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("RATE ALL TEAMMATES TO CONTINUE.", style: TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Colors.black));
                          return;
                        }
                        _submitRatings();
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD700), 
                          border: Border.all(color: Colors.black, width: 4),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))],
                        ),
                        alignment: Alignment.center,
                        child: const Text("SUBMIT RATING", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black, letterSpacing: 0.5)),
                      ),
                    ),
              )
            ],
          );
        }
      ),
    );
  }

  Widget _buildRatingCard(String name, String email, String position, bool isTeammate) {
    int currentStars = _ratings[email] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black, width: 3),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(name.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: -0.5))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: isTeammate ? Colors.black : Colors.black12, borderRadius: BorderRadius.circular(6)),
                child: Text(position, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: isTeammate ? Colors.white : Colors.black54)),
              )
            ],
          ),
          const SizedBox(height: 16),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(5, (index) {
              int starValue = index + 1;
              return GestureDetector(
                onTap: () => setState(() => _ratings[email] = starValue),
                child: Icon(
                  starValue <= currentStars ? Icons.star : Icons.star_border,
                  color: starValue <= currentStars ? const Color(0xFFFFD700) : Colors.black26,
                  size: 40,
                ),
              );
            }),
          ),
          
          if (currentStars > 0) ...[
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(color: const Color(0xFFF4F4F0), border: Border.all(color: Colors.black, width: 2), borderRadius: BorderRadius.circular(8)),
              child: TextField(
                controller: _comments[email],
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                decoration: const InputDecoration(
                  hintText: "Add a quick note (Optional)...",
                  hintStyle: TextStyle(color: Colors.black38),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ]
        ],
      ),
    );
  }
}