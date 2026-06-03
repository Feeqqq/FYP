import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/user_model.dart';
import '../login_screen.dart';
import 'match_tracker_screen.dart'; 

class StaffDashboard extends StatefulWidget {
  final JomBolaUser user;

  const StaffDashboard({super.key, required this.user});

  @override
  _StaffDashboardState createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> {
  String _activeFilter = "TODAY";

  String _getDateString(int offsetDays) {
    DateTime target = DateTime.now().add(Duration(days: offsetDays));
    String day = target.day.toString().padLeft(2, '0');
    String month = target.month.toString().padLeft(2, '0');
    String year = target.year.toString().substring(2);
    return "$day/$month/$year";
  }

  // 🔥 THE COORDINATE TRIGGER ENGINE
  Future<void> _openMapPinpoint(double lat, double lng, String label) async {
    final Uri googleMapsUrl = Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng");
    final Uri appleMapsUrl = Uri.parse("https://maps.apple.com/?q=$label&ll=$lat,$lng");

    try {
      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(appleMapsUrl)) {
        await launchUrl(appleMapsUrl, mode: LaunchMode.externalApplication);
      } else {
        throw 'Could not launch maps.';
      }
    } catch (e) {
      debugPrint("Map Launch Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    String todayString = _getDateString(0);
    String tomorrowString = _getDateString(1);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("FRONT DESK.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 28, color: Colors.white, letterSpacing: -1)),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => LoginScreen()), (route) => false);
              }
            },
          )
        ],
        bottom: PreferredSize(preferredSize: const Size.fromHeight(6.0), child: Container(color: const Color(0xFF8A2BE2), height: 6.0)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("LIVE SCHEDULE", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black54, fontSize: 14, letterSpacing: 1)),
                const Text("MATCH\nMANIFEST.", style: TextStyle(fontSize: 45, fontWeight: FontWeight.w900, letterSpacing: -2, height: 0.9, color: Colors.black)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: const Color(0xFF8A2BE2), borderRadius: BorderRadius.circular(20)),
                  child: Text("STAFF ID: ${widget.user.email.split('@')[0].toUpperCase()}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                )
              ],
            ),
          ),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                _buildFilterPill("TODAY"),
                _buildFilterPill("TOMORROW"),
                _buildFilterPill("ALL SCHEDULED"),
              ],
            ),
          ),
          
          const SizedBox(height: 16),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('matches')
                  .orderBy('createdAt', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text("ERROR: ${snapshot.error}", style: const TextStyle(fontWeight: FontWeight.w900)));
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Color(0xFF8A2BE2)));

                var allMatches = snapshot.data!.docs;

                var filteredMatches = allMatches.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  
                  // 🔥 THE FIX: Instantly hide the match if it has been finalized
                  bool isEnded = data['isEnded'] ?? false;
                  if (isEnded) return false; 

                  String matchDate = data['date'] ?? "";
                  
                  if (_activeFilter == "TODAY") return matchDate == todayString;
                  if (_activeFilter == "TOMORROW") return matchDate == tomorrowString;
                  return true; 
                }).toList();

                if (filteredMatches.isEmpty) return _buildEmptyState();

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  itemCount: filteredMatches.length,
                  itemBuilder: (context, index) {
                    var match = filteredMatches[index].data() as Map<String, dynamic>;
                    String matchId = filteredMatches[index].id;
                    return _buildStaffMatchCard(context, match, matchId);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPill(String label) {
    bool isActive = _activeFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _activeFilter = label),
      child: Container(
        margin: const EdgeInsets.only(right: 12, bottom: 8), 
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF8A2BE2) : Colors.white, 
          border: Border.all(color: Colors.black, width: 3),
          borderRadius: BorderRadius.circular(20),
          boxShadow: isActive ? [] : const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 14,
            letterSpacing: 0.5,
            color: isActive ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }

  Widget _buildStaffMatchCard(BuildContext context, Map<String, dynamic> match, String matchId) {
    int slots = match['totalSlots'] ?? 10;
    List joined = match['joinedPlayers'] ?? [];
    int joinedCount = joined.length;
    
    String displayLocation = match['location'] ?? match['city'] ?? match['address'] ?? 'LOCATION TBA';
    String time = match['time'] ?? 'TBA';
    String date = match['date'] ?? 'TBA';
    String fieldName = match['fieldName'] ?? 'ARENA';
    
    // 🔥 DATA EXTRACTION FOR PINPOINT
    double latitude = (match['latitude'] ?? 0.0).toDouble();
    double longitude = (match['longitude'] ?? 0.0).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black, width: 4),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))],
      ),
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
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _activeFilter == "ALL SCHEDULED" ? Colors.black : const Color(0xFF8A2BE2), 
                        border: Border.all(color: Colors.black, width: 2), 
                        borderRadius: BorderRadius.circular(6)
                      ),
                      child: Text("$date @ $time", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.white)),
                    ),
                    Text("$joinedCount / $slots BOOKED", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54)),
                  ],
                ),
                const SizedBox(height: 16),
                
                Text(fieldName.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: -1, height: 1.0)),
                const SizedBox(height: 16),
                
                // 🔥 THE HIGH-VISIBILITY LOCATION & PINPOINT TRIGGER
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F4F0),
                    border: Border.all(color: Colors.black, width: 2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on, color: Color(0xFF8A2BE2), size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("VENUE LOCATION", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: Colors.black54, letterSpacing: 1)),
                            const SizedBox(height: 2),
                            Text(displayLocation.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.black, fontSize: 14)),
                          ],
                        ),
                      ),
                      // 🔥 THE PINPOINT BUTTON
                      if (latitude != 0.0) 
                        GestureDetector(
                          onTap: () => _openMapPinpoint(latitude, longitude, fieldName),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.pin_drop, color: Color(0xFF8A2BE2), size: 20),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          GestureDetector(
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => MatchTrackerScreen(
                matchId: matchId, 
                matchTitle: fieldName
              )));
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: const BoxDecoration(
                color: Colors.black,
                border: Border(top: BorderSide(color: Colors.black, width: 4)),
                borderRadius: BorderRadius.only(bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.fact_check, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Text("OPEN GROUND CONTROL", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1)),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.coffee, size: 80, color: Colors.black12),
          const SizedBox(height: 16),
          Text(_activeFilter == "ALL SCHEDULED" ? "NO MATCHES PENDING." : "SHIFT CLEAR.", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Colors.black26, letterSpacing: -1)),
          Text(
            _activeFilter == "TODAY" ? "No matches scheduled for today." 
            : _activeFilter == "TOMORROW" ? "No matches scheduled for tomorrow." 
            : "The manifest is completely empty.", 
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black26)
          ),
        ],
      ),
    );
  }
}