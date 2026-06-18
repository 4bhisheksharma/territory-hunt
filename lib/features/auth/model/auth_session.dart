import 'dart:convert';

/// Persisted authentication session stored in secure storage.
class AuthSession {
  final String uid;
  final String? idToken;
  final String? displayName;
  final String? email;
  final String? photoUrl;
  final DateTime savedAt;

  AuthSession({
    required this.uid,
    this.idToken,
    this.displayName,
    this.email,
    this.photoUrl,
    DateTime? savedAt,
  }) : savedAt = savedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'idToken': idToken,
      'displayName': displayName,
      'email': email,
      'photoUrl': photoUrl,
      'savedAt': savedAt.toIso8601String(),
    };
  }

  factory AuthSession.fromMap(Map<String, dynamic> map) {
    return AuthSession(
      uid: map['uid'] as String,
      idToken: map['idToken'] as String?,
      displayName: map['displayName'] as String?,
      email: map['email'] as String?,
      photoUrl: map['photoUrl'] as String?,
      savedAt: DateTime.tryParse(map['savedAt'] as String? ?? ''),
    );
  }

  String toJson() => jsonEncode(toMap());

  factory AuthSession.fromJson(String source) =>
      AuthSession.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
