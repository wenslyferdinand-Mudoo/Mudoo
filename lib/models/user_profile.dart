// Typed model for the Mudoo user profile.
// Persisted in SQLite `users` table via UserProfileService.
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

  // ── Serialization ────────────────────────────────────────

  Map<String, dynamic> toMap() => {
    'id': id,
    if (name != null) 'name': name,
    if (email != null) 'email': email,
    if (avatarPath != null) 'avatar': avatarPath,
    'created_at':
        (createdAt ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000,
    'updated_at': DateTime.now().millisecondsSinceEpoch ~/ 1000,
  };

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
    id: map['id'] as String,
    name: map['name'] as String?,
    email: map['email'] as String?,
    avatarPath: map['avatar'] as String?,
    createdAt: map['created_at'] != null
        ? DateTime.fromMillisecondsSinceEpoch(
            (map['created_at'] as int) * 1000,
          )
        : null,
    updatedAt: map['updated_at'] != null
        ? DateTime.fromMillisecondsSinceEpoch(
            (map['updated_at'] as int) * 1000,
          )
        : null,
  );

  // ── Convenience ───────────────────────────────────────────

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

  String get displayName => (name?.trim().isNotEmpty == true) ? name! : 'Mudoo User';

  @override
  String toString() => 'UserProfile(id: $id, name: $displayName)';
}
