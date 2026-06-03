import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:convert';
import '../../models/user_model.dart';

class BoardingPassScreen extends StatelessWidget {
  final String matchId;
  final Map<String, dynamic> matchData;
  final JomBolaUser user;

  const BoardingPassScreen({super.key, required this.matchId, required this.matchData, required this.user});

  @override
  Widget build(BuildContext context) {
    // 🔥 THE SECURITY PAYLOAD: This is what the owner's camera actually reads
    String securePayload = jsonEncode({
      'matchId': matchId,
      'email': user.email,
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("BOARDING PASS", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.black, width: 4),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(12, 12))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // TICKET HEADER
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    color: Color(0xFF39B54A), // VIP Green
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(18), topRight: Radius.circular(18)),
                    border: Border(bottom: BorderSide(color: Colors.black, width: 4)),
                  ),
                  child: Column(
                    children: [
                      Text((matchData['fieldName'] ?? "ARENA").toUpperCase(), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 32, letterSpacing: -1, color: Colors.black, height: 1.0)),
                      const SizedBox(height: 8),
                      Text(matchData['time'] ?? "TBA", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Colors.black54)),
                    ],
                  ),
                ),
                
                // THE QR PAYLOAD
                Container(
                  padding: const EdgeInsets.all(32),
                  child: QrImageView(
                    data: securePayload, // Injects the JSON into the pixels
                    version: QrVersions.auto,
                    size: 250.0,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Colors.black),
                    dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Colors.black),
                  ),
                ),

                // PLAYER IDENTITY
                const Divider(color: Colors.black, thickness: 4, height: 0),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(color: Colors.black, borderRadius: BorderRadius.only(bottomLeft: Radius.circular(18), bottomRight: Radius.circular(18))),
                  child: Column(
                    children: [
                      Text(user.email.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.white)),
                      const SizedBox(height: 4),
                      const Text("PRESENT TO JOMBOLA STAFF", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white54, letterSpacing: 2)),
                    ],
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}