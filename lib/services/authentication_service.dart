import '../data/profile_repository.dart';
import '../data/supabase_client.dart';
import '../models/user_model.dart';

/// Supabase-backed replacement for the old Firebase AuthService.
/// Same public API (registerPlayer / registerFieldOwner / login /
/// getCurrentUser / signOut) plus updateProfile for what used to be
/// FirebaseFirestore `users/{uid}.update(...)` calls.
///
/// NOTE: the profile row itself is created by the `on_auth_user_created`
/// trigger in supabase/schema.sql, so sign-up works even before the client
/// reads anything back.
class AuthService {
  static Future<JomBolaUser?> registerPlayer({
    required String email,
    required String password,
  }) {
    return _register(email, password, 'player', true);
  }

  static Future<JomBolaUser?> registerFieldOwner({
    required String email,
    required String password,
  }) {
    return _register(email, password, 'field_owner', false);
  }

  static Future<JomBolaUser?> _register(
    String email,
    String password,
    String role,
    bool isApproved,
  ) async {
    final res = await supabase.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'role': role, 'is_approved': isApproved},
    );
    if (res.user == null) {
      throw Exception('REGISTRATION FAILED — please try again.');
    }
    if (res.session == null) {
      throw Exception(
        'Email confirmation is enabled in Supabase. Confirm your email or disable '
        'Auth > Providers > Email > Confirm email for the demo.',
      );
    }
    return _profileFor(
      res.user!.id,
      fallbackEmail: email.trim(),
      fallbackRole: role,
      fallbackApproved: isApproved,
    );
  }

  /// Signs in and returns the user's profile (role included for routing).
  static Future<JomBolaUser?> login(String email, String password) async {
    final res = await supabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    if (res.user == null) return null;
    final profile = await _profileFor(
      res.user!.id,
      fallbackEmail: res.user!.email ?? email.trim(),
    );
    if (profile != null &&
        (profile.isBanned || profile.accountStatus == 'suspended')) {
      await supabase.auth.signOut();
      throw Exception('ACCOUNT SUSPENDED — CONTACT HQ.');
    }
    return profile;
  }

  /// Session restore on app relaunch (used by the splash screen).
  static Future<JomBolaUser?> getCurrentUser() async {
    final user = supabase.auth.currentUser;
    if (user == null) return null;
    final profile = await _profileFor(user.id, fallbackEmail: user.email ?? '');
    if (profile != null &&
        (profile.isBanned || profile.accountStatus == 'suspended')) {
      await supabase.auth.signOut();
      return null;
    }
    return profile;
  }

  static Future<void> signOut() async {
    await supabase.auth.signOut();
  }

  /// Replaces `FirebaseFirestore.instance.collection('users').doc(uid).update(...)`.
  static Future<void> updateProfile(String uid, Map<String, dynamic> data) {
    return ProfileRepository.updateUser(uid, data);
  }

  static Future<JomBolaUser?> _profileFor(
    String uid, {
    required String fallbackEmail,
    String fallbackRole = 'player',
    bool fallbackApproved = true,
  }) async {
    var profile = await ProfileRepository.getUser(uid);
    if (profile == null) {
      // Trigger-missing safety net (e.g. a user created before the schema).
      await supabase.from('profiles').upsert({
        'id': uid,
        'email': fallbackEmail,
        'role': fallbackRole,
        'is_approved': fallbackApproved,
      });
      profile = await ProfileRepository.getUser(uid);
    }
    return profile;
  }
}
