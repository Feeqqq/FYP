// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';

// // --- YOUR APP IMPORTS ---
// import '../../models/user_model.dart';
// import '../login_screen.dart';

// class AdminHomeScreen extends StatelessWidget {
//   final JomBolaUser user;

//   const AdminHomeScreen({required this.user});

//   // 🔥 THE POWER TO APPROVE
//   Future<void> _approveField(BuildContext context, String docId) async {
//     // 1. CAPTURE THE MESSENGER BEFORE THE AWAIT! (Fixes the crash)
//     final messenger = ScaffoldMessenger.of(context);
    
//     try {
//       await FirebaseFirestore.instance.collection('fields').doc(docId).update({
//         'isApproved': true,
//       });
      
//       // 2. USE THE CAPTURED MESSENGER
//       messenger.showSnackBar(
//         const SnackBar(content: Text("ARENA APPROVED AND LIVE!"), backgroundColor: Color(0xFF50D37F))
//       );
//     } catch (e) {
//       messenger.showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent));
//     }
//   }

//   // 🗑️ THE POWER TO REJECT
//   Future<void> _rejectField(BuildContext context, String docId) async {
//     // 1. CAPTURE THE MESSENGER BEFORE THE AWAIT! (Fixes the crash)
//     final messenger = ScaffoldMessenger.of(context);
    
//     try {
//       await FirebaseFirestore.instance.collection('fields').doc(docId).delete();
      
//       // 2. USE THE CAPTURED MESSENGER
//       messenger.showSnackBar(
//         const SnackBar(content: Text("ARENA REJECTED & DELETED."), backgroundColor: Colors.redAccent)
//       );
//     } catch (e) {
//       messenger.showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent));
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFFF4F4F0),
//       appBar: AppBar(
//         backgroundColor: const Color(0xFF3A86FF), // ADMIN ROYAL BLUE
//         title: const Text("GOD MODE.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: -1, color: Colors.white)),
//         centerTitle: false,
//         elevation: 0,
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.logout, color: Colors.white, size: 30),
//             tooltip: "Eject",
//             onPressed: () async {
//               print("🚨 INITIATING EJECT SEQUENCE... 🚨"); // Check your debug console!
              
//               try {
//                 // 1. Sign out of Firebase
//                 await FirebaseAuth.instance.signOut();
//                 print("🚨 FIREBASE SIGNOUT SUCCESSFUL 🚨");
                
//                 // 2. Safely navigate back to Login
//                 if (!context.mounted) return;
//                 Navigator.of(context).pushAndRemoveUntil(
//                   MaterialPageRoute(builder: (context) => LoginScreen()), 
//                   (Route<dynamic> route) => false,
//                 );
//               } catch (e) {
//                 print("🚨 LOGOUT ERROR: $e 🚨");
//                 if (context.mounted) {
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     SnackBar(content: Text("LOGOUT FAILED: $e"), backgroundColor: Colors.redAccent)
//                   );
//                 }
//               }
//             },
//           )
//         ],
//         bottom: PreferredSize(preferredSize: const Size.fromHeight(4.0), child: Container(color: Colors.black, height: 4.0)),
//       ),
      
//       body: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Padding(
//             padding: EdgeInsets.only(top: 24, left: 24, right: 24, bottom: 8),
//             child: Text("PENDING ARENAS", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: -0.5)),
//           ),
          
//           Expanded(
//             child: StreamBuilder<QuerySnapshot>(
//               // 🔥 ONLY LISTEN TO UNAPPROVED FIELDS
//               stream: FirebaseFirestore.instance.collection('fields').where('isApproved', isEqualTo: false).snapshots(),
//               builder: (context, snapshot) {
                
//                 if (snapshot.hasError) return Center(child: Text("DB ERROR:\n${snapshot.error}", style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.redAccent)));
//                 if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black, strokeWidth: 4));
                
//                 var docs = snapshot.data!.docs;
//                 if (docs.isEmpty) {
//                   return const Center(
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center, 
//                       children: [
//                         Icon(Icons.verified_user, size: 80, color: Colors.black26), 
//                         SizedBox(height: 15), 
//                         Text("INBOX ZERO. NO PENDING ARENAS.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black45))
//                       ]
//                     )
//                   );
//                 }

//                 return ListView.builder(
//                   padding: const EdgeInsets.all(20),
//                   itemCount: docs.length,
//                   itemBuilder: (context, index) {
//                     var data = docs[index].data() as Map<String, dynamic>;
//                     String docId = docs[index].id;
//                     List facilities = data['facilities'] ?? [];

//                     return Container(
//                       margin: const EdgeInsets.only(bottom: 20),
//                       padding: const EdgeInsets.all(20),
//                       decoration: BoxDecoration(
//                         color: Colors.white, 
//                         border: Border.all(color: Colors.black, width: 4), 
//                         borderRadius: BorderRadius.circular(16), 
//                         boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))]
//                       ),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text((data['fieldName'] ?? "UNKNOWN").toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, height: 1.0, letterSpacing: -0.5)),
//                           const SizedBox(height: 8),
//                           Row(
//                             children: [
//                               const Icon(Icons.location_on, size: 16, color: Colors.black54),
//                               const SizedBox(width: 4),
//                               Expanded(child: Text(data['location'] ?? "No location", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black54))),
//                             ],
//                           ),
//                           const SizedBox(height: 16),
                          
//                           Wrap(
//                             spacing: 8,
//                             runSpacing: 8,
//                             children: facilities.map((f) => Container(
//                               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//                               decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(6)),
//                               child: Text(f.toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 0.5)),
//                             )).toList(),
//                           ),
                          
//                           const SizedBox(height: 24),
//                           const Divider(color: Colors.black, thickness: 2, height: 1),
//                           const SizedBox(height: 16),

//                           Row(
//                             children: [
//                               Expanded(
//                                 child: GestureDetector(
//                                   onTap: () => _rejectField(context, docId),
//                                   child: Container(
//                                     padding: const EdgeInsets.symmetric(vertical: 16),
//                                     decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.redAccent, width: 3), borderRadius: BorderRadius.circular(8)),
//                                     alignment: Alignment.center,
//                                     child: const Text("REJECT", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.redAccent)),
//                                   ),
//                                 ),
//                               ),
//                               const SizedBox(width: 12),
//                               Expanded(
//                                 child: GestureDetector(
//                                   onTap: () => _approveField(context, docId),
//                                   child: Container(
//                                     padding: const EdgeInsets.symmetric(vertical: 16),
//                                     decoration: BoxDecoration(color: const Color(0xFF50D37F), border: Border.all(color: Colors.black, width: 3), borderRadius: BorderRadius.circular(8), boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(3, 3))]),
//                                     alignment: Alignment.center,
//                                     child: const Text("APPROVE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black)),
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           )
//                         ],
//                       ),
//                     );
//                   },
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }