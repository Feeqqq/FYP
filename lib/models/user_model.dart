class JomBolaUser {
  final String uid;
  final String email;
  final String role; // 'player', 'field_owner', 'admin', 'staff'
  final bool isApproved;
  final String? businessName;
  final String? displayName;
  final String? preferredPosition;

  JomBolaUser({
    required this.uid,
    required this.email,
    required this.role,
    this.isApproved = true,
    this.businessName,
    this.displayName,
    this.preferredPosition,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'role': role,
      'isApproved': isApproved,
      if (businessName != null) 'businessName': businessName,
      if (displayName != null) 'displayName': displayName,
      if (preferredPosition != null) 'preferredPosition': preferredPosition,
    };
  }

  /// [documentId] is the profile id (= auth user id). On Supabase, rows come
  /// from ProfileRepository which injects `id` into every row map.
  factory JomBolaUser.fromMap(Map<String, dynamic> map, String documentId) {
    String rawRole = map['role']?.toString() ?? 'player';
    String safeRole = rawRole.trim().toLowerCase();

    return JomBolaUser(
      uid: documentId,
      email: map['email'] ?? '',
      role: safeRole,
      isApproved: map.containsKey('isApproved') ? map['isApproved'] : true,
      businessName: map['businessName'],
      displayName: map['displayName'],
      preferredPosition: map['preferredPosition'],
    );
  }
}
