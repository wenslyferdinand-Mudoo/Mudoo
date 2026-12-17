import 'dart:math';

/// Helper utilities for Mudoo.
class Helpers {
  /// Format duration as mm:ss or hh:mm:ss
  static String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Format file size to human readable
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// Check if current time is night (22:00 - 06:00)
  static bool isNightTime() {
    final hour = DateTime.now().hour;
    return hour >= 22 || hour < 6;
  }

  /// Check if current time is morning (06:00 - 10:00)
  static bool isMorningTime() {
    final hour = DateTime.now().hour;
    return hour >= 6 && hour < 10;
  }

  /// Check if current time is commute time
  static bool isCommuteTime() {
    final hour = DateTime.now().hour;
    final weekday = DateTime.now().weekday;
    if (weekday > 5) return false; // Weekend
    return (hour >= 7 && hour <= 9) || (hour >= 17 && hour <= 19);
  }

  /// Clamp value between min and max
  static T clamp<T extends num>(T value, T min, T max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  /// Generate random ID
  static String generateId() {
    return '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(10000)}';
  }

  /// Normalize string for comparison
  static String normalize(String input) {
    return input.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Calculate similarity between two strings (0.0 - 1.0)
  static double stringSimilarity(String a, String b) {
    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;

    final aNorm = normalize(a);
    final bNorm = normalize(b);

    if (aNorm == bNorm) return 1.0;

    // Simple Levenshtein distance ratio
    final distance = _levenshteinDistance(aNorm, bNorm);
    final maxLength = aNorm.length > bNorm.length ? aNorm.length : bNorm.length;
    return 1.0 - (distance / maxLength);
  }

  static int _levenshteinDistance(String a, String b) {
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final matrix = List.generate(
      a.length + 1,
      (i) => List.generate(b.length + 1, (j) => 0),
    );

    for (int i = 0; i <= a.length; i++) {
      matrix[i][0] = i;
    }
    for (int j = 0; j <= b.length; j++) {
      matrix[0][j] = j;
    }

    for (int i = 1; i <= a.length; i++) {
      for (int j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        matrix[i][j] = [
          matrix[i - 1][j] + 1, // deletion
          matrix[i][j - 1] + 1, // insertion
          matrix[i - 1][j - 1] + cost, // substitution
        ].reduce((min, val) => val < min ? val : min);
      }
    }

    return matrix[a.length][b.length];
  }
}
