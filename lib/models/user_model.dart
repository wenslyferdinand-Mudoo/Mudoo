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

  User({
    required this.id,
    required this.name,
    required this.email,
    this.avatar,
    required this.joinDate,
    required this.isPremium,
    required this.stats,
    required this.achievements,
  });
}

class UserStats {
  final int totalSongsPlayed;
  final Duration totalListeningTime;
  final String favoriteGenre;
  final List<String> topArtists;
  final int playlistsCreated;
  final int songsLiked;

  UserStats({
    required this.totalSongsPlayed,
    required this.totalListeningTime,
    required this.favoriteGenre,
    required this.topArtists,
    required this.playlistsCreated,
    required this.songsLiked,
  });
}

class Achievement {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final DateTime? unlockedAt;
  final double progress;
  final bool isUnlocked;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    this.unlockedAt,
    required this.progress,
    required this.isUnlocked,
  });
}
