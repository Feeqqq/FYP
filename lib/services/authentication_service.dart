import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 1. REGISTER PLAYER
  Future<JomBolaUser?> registerPlayer({
    required String email,
    required String password,
  }) async {
    return _register(email, password, 'player', true);
  }

  // 2. APPLY AS FIELD OWNER
  Future<JomBolaUser?> registerFieldOwner({
    required String email,
    required String password,
  }) async {
    return _register(email, password, 'field_owner', false);
  }

  // Internal Helper
  Future<JomBolaUser?> _register(
    String email,
    String password,
    String role,
    bool isApproved,
  ) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.user != null) {
        JomBolaUser newUser = JomBolaUser(
          uid: result.user!.uid,
          email: email,
          role: role,
          isApproved: isApproved,
        );
        await _firestore
            .collection('users')
            .doc(result.user!.uid)
            .set(newUser.toMap());
        return newUser;
      }
    } catch (e) {
      // ✅ IMPROVEMENT 1: Rethrow so the UI can show specific error messages
      // e.g. "email-already-in-use", "weak-password"
      rethrow;
    }
    return null;
  }

  // 3. LOGIN
  Future<JomBolaUser?> login(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.user != null) {
        DocumentSnapshot doc = await _firestore
            .collection('users')
            .doc(result.user!.uid)
            .get();

        if (doc.exists) {
          // ✅ THE FIX — actually return the user
          return JomBolaUser.fromMap(
            doc.data() as Map<String, dynamic>,
            doc.id,
          );
        }
      }
    } catch (e) {
      // ✅ IMPROVEMENT 1: Rethrow so login_screen.dart can catch and display
      // "wrong-password", "user-not-found", etc.
      rethrow;
    }
    return null;
  }

  // ✅ IMPROVEMENT 2: Session restore on app relaunch
  // Call this from splash_screen.dart instead of always going to login
  Future<JomBolaUser?> getCurrentUser() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;

    final doc = await _firestore
        .collection('users')
        .doc(firebaseUser.uid)
        .get();

    if (doc.exists) {
      return JomBolaUser.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    }
    return null;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}