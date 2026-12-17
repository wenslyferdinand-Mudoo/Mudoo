import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Utilitaires divers pour l'application Mudoo
/// Contient des fonctions helpers pour différentes opérations
class AppUtils {
  
  /// Formater la durée en millisecondes en format MM:SS
  static String formatDuration(int milliseconds) {
    final duration = Duration(milliseconds: milliseconds);
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  
  /// Formater la durée en millisecondes en format HH:MM:SS
  static String formatDurationWithHours(int milliseconds) {
    final duration = Duration(milliseconds: milliseconds);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  
  /// Obtenir une couleur basée sur le genre musical
  static Color getGenreColor(String genre) {
    switch (genre.toLowerCase()) {
      case 'rock':
        return const Color(0xFFE74C3C);
      case 'pop':
        return const Color(0xFFE91E63);
      case 'jazz':
        return const Color(0xFF3498DB);
      case 'classical':
        return const Color(0xFF9B59B6);
      case 'electronic':
        return const Color(0xFF00BCD4);
      case 'hip-hop':
      case 'rap':
        return const Color(0xFFFF9800);
      case 'country':
        return const Color(0xFF4CAF50);
      case 'reggae':
        return const Color(0xFF8BC34A);
      default:
        return const Color(0xFF6C5CE7);
    }
  }
  
  /// Obtenir une icône basée sur le genre musical
  static IconData getGenreIcon(String genre) {
    switch (genre.toLowerCase()) {
      case 'rock':
        return Icons.music_note;
      case 'pop':
        return Icons.mic;
      case 'jazz':
        return Icons.music_note;
      case 'classical':
        return Icons.piano;
      case 'electronic':
        return Icons.headphones;
      case 'hip-hop':
      case 'rap':
        return Icons.graphic_eq;
      case 'country':
        return Icons.landscape;
      case 'reggae':
        return Icons.waves;
      default:
        return Icons.music_note;
    }
  }
  
  /// Sauvegarder une préférence utilisateur
  static Future<void> savePreference(String key, dynamic value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value is String) {
        await prefs.setString(key, value);
      } else if (value is int) {
        await prefs.setInt(key, value);
      } else if (value is bool) {
        await prefs.setBool(key, value);
      } else if (value is double) {
        await prefs.setDouble(key, value);
      } else if (value is List<String>) {
        await prefs.setStringList(key, value);
      }
    } catch (e) {
      debugPrint('Erreur lors de la sauvegarde de la préférence $key: $e');
    }
  }
  
  /// Charger une préférence utilisateur
  static Future<T?> loadPreference<T>(String key, T defaultValue) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      if (T == String) {
        return prefs.getString(key) as T? ?? defaultValue;
      } else if (T == int) {
        return prefs.getInt(key) as T? ?? defaultValue;
      } else if (T == bool) {
        return prefs.getBool(key) as T? ?? defaultValue;
      } else if (T == double) {
        return prefs.getDouble(key) as T? ?? defaultValue;
      } else if (T == List<String>) {
        return prefs.getStringList(key) as T? ?? defaultValue;
      }
    } catch (e) {
      debugPrint('Erreur lors du chargement de la préférence $key: $e');
    }
    return defaultValue;
  }
  
  /// Afficher un snackbar avec un message
  static void showSnackBar(BuildContext context, String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
  
  /// Valider une adresse email
  static bool isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }
  
  /// Obtenir une couleur basée sur la note (étoiles)
  static Color getRatingColor(double rating) {
    if (rating >= 4.5) {
      return const Color(0xFF4CAF50); // Vert
    } else if (rating >= 3.5) {
      return const Color(0xFFFF9800); // Orange
    } else if (rating >= 2.5) {
      return const Color(0xFFFFC107); // Jaune
    } else {
      return const Color(0xFFF44336); // Rouge
    }
  }
  
  /// Créer un dégradé basé sur l'heure de la journée
  static List<Color> getTimeBasedGradient() {
    final hour = DateTime.now().hour;
    
    if (hour >= 6 && hour < 12) {
      // Matin
      return [const Color(0xFF6C5CE7), const Color(0xFFA29BFE)];
    } else if (hour >= 12 && hour < 18) {
      // Après-midi
      return [const Color(0xFF00BCD4), const Color(0xFF4FC3F7)];
    } else if (hour >= 18 && hour < 21) {
      // Soir
      return [const Color(0xFFFF6B6B), const Color(0xFF4ECDC4)];
    } else {
      // Nuit
      return [const Color(0xFF2C3E50), const Color(0xFF34495E)];
    }
  }
  
  /// Tronquer un texte avec des ellipses
  static String truncateText(String text, int maxLength) {
    if (text.length <= maxLength) {
      return text;
    }
    return '${text.substring(0, maxLength)}...';
  }
  
  /// Obtenir la taille formatée d'un fichier
  static String formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
  }
  
  /// Générer une couleur aléatoire mais cohérente basée sur un string
  static Color generateColorFromString(String seed) {
    int hash = 0;
    for (int i = 0; i < seed.length; i++) {
      hash = seed.codeUnitAt(i) + ((hash << 5) - hash);
    }
    
    final hue = (hash % 360).toDouble();
    return HSLColor.fromAHSL(1.0, hue / 360, 0.7, 0.6).toColor();
  }
}
