import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';
// import 'package:timeago/timeago.dart' as timeago; // Highly recommend adding this package later!

class NotificationsScreen extends StatefulWidget {
  final JomBolaUser user;

  const NotificationsScreen({super.key, required this.user});

  @override
  _NotificationsScreenState createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {

  // 🔥 ACTION: Mark a single notification as read
  Future<void> _markAsRead(String docId) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.user.uid) // Ensure your user model has 'uid'
        .collection('notifications')
        .doc(docId)
        .update({'isRead': true});
  }

  // 🔥 ACTION: Mark ALL as read (Great UX)
  Future<void> _markAllAsRead() async {
    var unreadDocs = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.user.uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .get();

    WriteBatch batch = FirebaseFirestore.instance.batch();
    for (var doc in unreadDocs.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("RADAR.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all, color: Color(0xFF39B54A)),
            tooltip: "Mark all as read",
            onPressed: _markAllAsRead,
          )
        ],
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4.0), child: Container(color: const Color(0xFFFF6B00), height: 4.0)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(widget.user.uid)
            .collection('notifications')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("COMMUNICATION OFFLINE."));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.black));

          var notifications = snapshot.data?.docs ?? [];

          if (notifications.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(24),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              var data = notifications[index].data() as Map<String, dynamic>;
              String docId = notifications[index].id;
              return _buildNotificationCard(data, docId);
            },
          );
        },
      ),
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> data, String docId) {
    bool isRead = data['isRead'] ?? false;
    String type = data['type'] ?? 'SYSTEM'; // MATCH, PAYMENT, SYSTEM, ALERT
    String title = data['title'] ?? 'Incoming Transmission';
    String message = data['message'] ?? '';
    
    // Dynamic styling based on notification type
    Color accentColor = Colors.black;
    IconData icon = Icons.notifications;

    if (type == 'MATCH') { accentColor = const Color(0xFF39B54A); icon = Icons.sports_soccer; }
    else if (type == 'PAYMENT') { accentColor = const Color(0xFF4169E1); icon = Icons.receipt_long; }
    else if (type == 'ALERT') { accentColor = Colors.redAccent; icon = Icons.warning_amber_rounded; }
    else if (type == 'SYSTEM') { accentColor = const Color(0xFFFFD700); icon = Icons.memory; }

    return GestureDetector(
      onTap: () {
        if (!isRead) _markAsRead(docId);
        // FUTURE: Add deep-linking here (e.g., if type == 'MATCH', navigate to GameDetailsScreen)
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: isRead ? Colors.white70 : Colors.white,
          border: Border.all(color: Colors.black, width: isRead ? 2 : 4),
          borderRadius: BorderRadius.circular(12),
          boxShadow: isRead ? [] : [BoxShadow(color: accentColor, offset: const Offset(4, 4))],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The Color Bar & Icon
            Container(
              width: 60,
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                color: isRead ? Colors.black12 : accentColor,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), bottomLeft: Radius.circular(8)),
                border: Border(right: BorderSide(color: Colors.black, width: isRead ? 2 : 4)),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: isRead ? Colors.black38 : (type == 'SYSTEM' ? Colors.black : Colors.white), size: 28),
            ),
            
            // The Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(title.toUpperCase(), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: -0.5, color: isRead ? Colors.black54 : Colors.black)),
                        ),
                        if (!isRead)
                          Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(message, style: TextStyle(fontWeight: isRead ? FontWeight.normal : FontWeight.bold, fontSize: 13, color: isRead ? Colors.black54 : Colors.black87)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.radar, size: 80, color: Colors.black12),
          const SizedBox(height: 16),
          const Text("RADAR CLEAR.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Colors.black26, letterSpacing: -1)),
          const Text("No new incoming transmissions.", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black26)),
        ],
      ),
    );
  }
}