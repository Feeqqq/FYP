import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';

class OwnerStatsScreen extends StatelessWidget {
  final JomBolaUser user;

  const OwnerStatsScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("ARENA ANALYTICS.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4.0), child: Container(color: const Color(0xFF39B54A), height: 4.0)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // 🔥 THE DATA ENGINE: Fetch only matches owned by this specific user
        stream: FirebaseFirestore.instance.collection('matches').where('ownerId', isEqualTo: user.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("RADAR INTERFERENCE.", style: TextStyle(fontWeight: FontWeight.w900)));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.black));

          var matches = snapshot.data?.docs ?? [];

          // --- THE MATHEMATICS ENGINE ---
          double totalRevenue = 0.0;
          int totalPlayersHosted = 0;
          int totalCapacityOffered = 0;
          int matchesHosted = matches.length;

          for (var doc in matches) {
            var data = doc.data() as Map<String, dynamic>;
            
            // Extract raw data safely
            double price = (data['pricePerPlayer'] ?? 0.0).toDouble();
            List joinedPlayers = data['joinedPlayers'] ?? [];
            int slots = data['totalSlots'] ?? 0;

            // Calculate metrics
            totalRevenue += (price * joinedPlayers.length);
            totalPlayersHosted += joinedPlayers.length;
            totalCapacityOffered += slots;
          }

          // Calculate Fill Rate (Occupancy Percentage)
          double fillRate = totalCapacityOffered > 0 ? (totalPlayersHosted / totalCapacityOffered) * 100 : 0.0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("FINANCIAL\nOVERVIEW.", style: TextStyle(fontSize: 45, fontWeight: FontWeight.w900, letterSpacing: -2, height: 1.0, color: Colors.black)),
                const SizedBox(height: 8),
                const Text("LIVE TELEMETRY FROM YOUR ARENAS.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black54, letterSpacing: 1)),
                const SizedBox(height: 32),

                // 🔥 1. THE DOPAMINE CARD (GROSS REVENUE)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF39B54A), // Money Green
                    border: Border.all(color: Colors.black, width: 4),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(8, 8))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("GROSS VOLUME (RM)", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.black, letterSpacing: 1)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(4)),
                            child: const Text("ALL TIME", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.white)),
                          )
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        totalRevenue.toStringAsFixed(2), 
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 56, letterSpacing: -2, height: 1.0, color: Colors.black)
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // 🔥 2. THE TACTICAL GRID
                const Text("PERFORMANCE METRICS", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.black38, letterSpacing: 1)),
                const SizedBox(height: 16),
                
                Row(
                  children: [
                    Expanded(child: _buildMetricCard("TOTAL MATCHES", matchesHosted.toString(), Icons.sports_soccer, Colors.white)),
                    const SizedBox(width: 16),
                    Expanded(child: _buildMetricCard("PLAYERS DEPLOYED", totalPlayersHosted.toString(), Icons.group, const Color(0xFFFFD700))),
                  ],
                ),
                const SizedBox(height: 16),
                
                // 🔥 3. THE OPTIMIZATION METRIC
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.black, width: 4),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: const Color(0xFF4169E1), border: Border.all(color: Colors.black, width: 3), shape: BoxShape.circle),
                        child: const Icon(Icons.pie_chart, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("AVERAGE FILL RATE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54, letterSpacing: 1)),
                            const SizedBox(height: 4),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text("${fillRate.toStringAsFixed(1)}%", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 32, letterSpacing: -1, height: 1.0)),
                                const SizedBox(width: 8),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4.0),
                                  child: Text("($totalPlayersHosted / $totalCapacityOffered slots)", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black38)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                
                const SizedBox(height: 48), // Bottom padding
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color bgColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border.all(color: Colors.black, width: 4),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.black, size: 28),
          const SizedBox(height: 16),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 36, letterSpacing: -1, height: 1.0, color: Colors.black)),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black54, letterSpacing: 1)),
        ],
      ),
    );
  }
}