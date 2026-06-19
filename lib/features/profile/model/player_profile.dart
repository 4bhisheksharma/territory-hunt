/// Player profile stored at `players/<uid>` in the Realtime Database.
class PlayerProfile {
  const PlayerProfile({
    required this.uid,
    required this.displayName,
    this.photoUrl,
    required this.colorHex,
    required this.lastActiveAt,
  });

  final String uid;
  final String displayName;
  final String? photoUrl;
  final String colorHex;
  final int lastActiveAt;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Map<String, Object?> toJson() {
    return {
      'displayName': displayName,
      if (photoUrl != null) 'photoUrl': photoUrl,
      'colorHex': colorHex,
      'lastActiveAt': lastActiveAt,
    };
  }

  static PlayerProfile? fromSnapshot(String uid, Object? raw) {
    if (raw is! Map) return null;
    final name = raw['displayName'] as String?;
    if (name == null || name.isEmpty) return null;
    return PlayerProfile(
      uid: uid,
      displayName: name,
      photoUrl: raw['photoUrl'] as String?,
      colorHex: raw['colorHex'] as String? ?? '#000000',
      lastActiveAt: _toInt(raw['lastActiveAt']) ?? 0,
    );
  }

  static int? _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }
}
