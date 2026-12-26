// cspell:disable
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
import 'package:flutter/material.dart';

/// Modèle de données utilisateur pour Mudoo
class User {
  final String id;
  final String name;
  final String email;
  final String? avatar;
  final DateTime joinDate;
  final bool isPremium;
  final UserStats stats;
  final List<Achievement> achievements;

  const User({
    required this.id,
    required this.name,
    required this.email,
    this.avatar,
    required this.joinDate,
    this.isPremium = false,
    required this.stats,
    this.achievements = const [],
  });

  // ── Serialization ────────────────────────────────────────

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    avatar: json['avatar'] as String?,
    joinDate: json['joinDate'] != null
        ? DateTime.fromMillisecondsSinceEpoch(json['joinDate'] as int)
        : DateTime.now(),
    isPremium: json['isPremium'] as bool? ?? false,
    stats: json['stats'] != null
        ? UserStats.fromJson(json['stats'] as Map<String, dynamic>)
        : UserStats.empty,
    achievements:
        (json['achievements'] as List<dynamic>?)
            ?.map((a) => Achievement.fromJson(a as Map<String, dynamic>))
            .toList() ??
        [],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'avatar': avatar,
    'joinDate': joinDate.millisecondsSinceEpoch,
    'isPremium': isPremium,
    'stats': stats.toJson(),
    'achievements': achievements.map((a) => a.toJson()).toList(),
  };

  // ── copyWith ─────────────────────────────────────────────

  User copyWith({
    String? id,
    String? name,
    String? email,
    String? avatar,
    DateTime? joinDate,
    bool? isPremium,
    UserStats? stats,
    List<Achievement>? achievements,
  }) => User(
    id: id ?? this.id,
    name: name ?? this.name,
    email: email ?? this.email,
    avatar: avatar ?? this.avatar,
    joinDate: joinDate ?? this.joinDate,
    isPremium: isPremium ?? this.isPremium,
    stats: stats ?? this.stats,
    achievements: achievements ?? this.achievements,
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is User && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'User(id: $id, name: $name, email: $email)';
}

// ── UserStats ─────────────────────────────────────────────

class UserStats {
  final int totalSongsPlayed;
  final Duration totalListeningTime;
  final String favoriteGenre;
  final List<String> topArtists;
  final int playlistsCreated;
  final int songsLiked;

  const UserStats({
    this.totalSongsPlayed = 0,
    this.totalListeningTime = Duration.zero,
    this.favoriteGenre = '',
    this.topArtists = const [],
    this.playlistsCreated = 0,
    this.songsLiked = 0,
  });

  static const UserStats empty = UserStats();

  String get formattedListeningTime {
    final h = totalListeningTime.inHours;
    final m = totalListeningTime.inMinutes.remainder(60);
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
    return '${m}m';
  }

  // ── Serialization ────────────────────────────────────────

  factory UserStats.fromJson(Map<String, dynamic> json) => UserStats(
    totalSongsPlayed: json['totalSongsPlayed'] as int? ?? 0,
    totalListeningTime: Duration(
      milliseconds: json['totalListeningTimeMs'] as int? ?? 0,
    ),
    favoriteGenre: json['favoriteGenre'] as String? ?? '',
    topArtists: (json['topArtists'] as List<dynamic>?)?.cast<String>() ?? [],
    playlistsCreated: json['playlistsCreated'] as int? ?? 0,
    songsLiked: json['songsLiked'] as int? ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'totalSongsPlayed': totalSongsPlayed,
    'totalListeningTimeMs': totalListeningTime.inMilliseconds,
    'favoriteGenre': favoriteGenre,
    'topArtists': topArtists,
    'playlistsCreated': playlistsCreated,
    'songsLiked': songsLiked,
  };

  UserStats copyWith({
    int? totalSongsPlayed,
    Duration? totalListeningTime,
    String? favoriteGenre,
    List<String>? topArtists,
    int? playlistsCreated,
    int? songsLiked,
  }) => UserStats(
    totalSongsPlayed: totalSongsPlayed ?? this.totalSongsPlayed,
    totalListeningTime: totalListeningTime ?? this.totalListeningTime,
    favoriteGenre: favoriteGenre ?? this.favoriteGenre,
    topArtists: topArtists ?? this.topArtists,
    playlistsCreated: playlistsCreated ?? this.playlistsCreated,
    songsLiked: songsLiked ?? this.songsLiked,
  );

  @override
  String toString() =>
      'UserStats(songs: $totalSongsPlayed, listening: $formattedListeningTime)';
}

// ── Achievement ───────────────────────────────────────────

/// [iconCodePoint] est le code Unicode du MaterialIcon,
/// accessible via `Icons.star.codePoint`.
class Achievement {
  final String id;
  final String title;
  final String description;
  final int iconCodePoint;
  final DateTime? unlockedAt;
  final double progress;
  final bool isUnlocked;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.iconCodePoint,
    this.unlockedAt,
    this.progress = 0.0,
    this.isUnlocked = false,
  });

  static final Map<int, IconData> _knownIcons = <int, IconData>{
    Icons.play_circle_rounded.codePoint: Icons.play_circle_rounded,
    Icons.music_note_rounded.codePoint: Icons.music_note_rounded,
    Icons.headphones_rounded.codePoint: Icons.headphones_rounded,
    Icons.favorite_rounded.codePoint: Icons.favorite_rounded,
    Icons.queue_music_rounded.codePoint: Icons.queue_music_rounded,
    Icons.timer_rounded.codePoint: Icons.timer_rounded,
    Icons.nights_stay_rounded.codePoint: Icons.nights_stay_rounded,
    Icons.star.codePoint: Icons.star,
  };

  /// Reconstruit l'IconData depuis le code point
  IconData get icon => _knownIcons[iconCodePoint] ?? Icons.star;

  // ── Serialization ────────────────────────────────────────

  factory Achievement.fromJson(Map<String, dynamic> json) => Achievement(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    iconCodePoint: json['iconCodePoint'] as int? ?? Icons.star.codePoint,
    unlockedAt: json['unlockedAt'] != null
        ? DateTime.fromMillisecondsSinceEpoch(json['unlockedAt'] as int)
        : null,
    progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
    isUnlocked: json['isUnlocked'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'iconCodePoint': iconCodePoint,
    'unlockedAt': unlockedAt?.millisecondsSinceEpoch,
    'progress': progress,
    'isUnlocked': isUnlocked,
  };

  Achievement copyWith({
    String? id,
    String? title,
    String? description,
    int? iconCodePoint,
    DateTime? unlockedAt,
    double? progress,
    bool? isUnlocked,
  }) => Achievement(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    iconCodePoint: iconCodePoint ?? this.iconCodePoint,
    unlockedAt: unlockedAt ?? this.unlockedAt,
    progress: progress ?? this.progress,
    isUnlocked: isUnlocked ?? this.isUnlocked,
  );

  Achievement unlock() =>
      copyWith(isUnlocked: true, progress: 1.0, unlockedAt: DateTime.now());

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Achievement && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'Achievement(id: $id, title: $title, isUnlocked: $isUnlocked)';
}

// ── Achievements prédéfinis Mudoo ─────────────────────────

class MudooAchievements {
  static List<Achievement> get defaults => [
    Achievement(
      id: 'first_play',
      title: 'Premier son',
      description: 'Jouer votre première musique',
      iconCodePoint: Icons.play_circle_rounded.codePoint,
    ),
    Achievement(
      id: 'ten_songs',
      title: 'Mélomane',
      description: 'Écouter 10 musiques différentes',
      iconCodePoint: Icons.music_note_rounded.codePoint,
    ),
    Achievement(
      id: 'hundred_songs',
      title: 'Audiophile',
      description: 'Écouter 100 musiques différentes',
      iconCodePoint: Icons.headphones_rounded.codePoint,
    ),
    Achievement(
      id: 'first_favorite',
      title: 'Coup de cœur',
      description: 'Ajouter une musique en favori',
      iconCodePoint: Icons.favorite_rounded.codePoint,
    ),
    Achievement(
      id: 'first_playlist',
      title: 'Curateur',
      description: 'Créer votre première playlist',
      iconCodePoint: Icons.queue_music_rounded.codePoint,
    ),
    Achievement(
      id: 'one_hour',
      title: 'Marathon musical',
      description: 'Écouter 1 heure de musique',
      iconCodePoint: Icons.timer_rounded.codePoint,
    ),
    Achievement(
      id: 'night_owl',
      title: 'Oiseau de nuit',
      description: 'Écouter de la musique après minuit',
      iconCodePoint: Icons.nights_stay_rounded.codePoint,
    ),
  ];
}
