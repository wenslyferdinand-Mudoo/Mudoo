// Typed model for the Mudoo user profile.
// Persisted locally via UserProfileService.
class UserProfile {
  final String id;
  final String? name;
  final String? email;
  final String? avatarPath;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserProfile({
    required this.id,
    this.name,
    this.email,
    this.avatarPath,
    this.createdAt,
    this.updatedAt,
  });

  // Keep ISO-8601 UTC timestamps in the JSON representation so timezone and
  // sub-second precision survive a local persistence round-trip.
  Map<String, dynamic> toMap() {
    final now = DateTime.now().toUtc();
    return {
      'id': id,
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (avatarPath != null) 'avatar': avatarPath,
      'created_at': (createdAt ?? now).toUtc().toIso8601String(),
      'updated_at': (updatedAt ?? now).toUtc().toIso8601String(),
    };
  }

  // Accept the legacy epoch-seconds representation as well as ISO-8601.
  // This keeps existing locally persisted profile JSON readable.
  static DateTime? _readDateTime(dynamic value) {
    if (value == null) return null;
    if (value is String) return DateTime.parse(value);
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value * 1000, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(
        (value * 1000).round(),
        isUtc: true,
      );
    }
    throw FormatException('Unsupported profile timestamp: ${value.runtimeType}');
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
    id: map['id'] as String,
    name: map['name'] as String?,
    email: map['email'] as String?,
    avatarPath: map['avatar'] as String?,
    createdAt: _readDateTime(map['created_at']),
    updatedAt: _readDateTime(map['updated_at']),
  );

  UserProfile copyWith({
    String? name,
    String? email,
    String? avatarPath,
  }) => UserProfile(
    id: id,
    name: name ?? this.name,
    email: email ?? this.email,
    avatarPath: avatarPath ?? this.avatarPath,
    createdAt: createdAt,
    updatedAt: DateTime.now(),
  );

  String get displayName =>
      (name?.trim().isNotEmpty == true) ? name! : 'Mudoo User';

  @override
  String toString() => 'UserProfile(id: $id, name: $displayName)';
}
