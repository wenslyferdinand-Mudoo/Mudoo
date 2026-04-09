// cspell:disable
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'language_detector.dart';
import '../logger.dart';

/// ============================================================
/// LANGUAGE CACHE SERVICE — Result Caching for Performance
/// ============================================================
/// Caches language detection results to avoid re-analyzing
/// the same audio files. Uses file path hash as key.
///
/// Cache key format: language_cache_<file_hash>
/// Cache entry includes: language, confidence, timestamp
/// ============================================================

class LanguageCacheService {
  static LanguageCacheService? _instance;
  factory LanguageCacheService() => _instance ??= LanguageCacheService._();
  LanguageCacheService._();

  SharedPreferences? _prefs;
  bool _initialized = false;

  /// Cache expiration: 30 days
  static const Duration cacheExpiration = Duration(days: 30);

  /// Maximum cache entries
  static const int maxCacheEntries = 1000;

  Future<void> initialize() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    _initialized = true;
    Logger.info('LanguageCacheService initialized', 'LanguageCacheService');
  }

  /// Get cached result for audio file
  /// Returns null if not cached or expired
  Future<CachedLanguageResult?> getCachedResult(String filePath) async {
    if (!_initialized) await initialize();

    try {
      final key = _getCacheKey(filePath);
      final json = _prefs!.getString(key);

      if (json == null) return null;

      final data = jsonDecode(json) as Map<String, dynamic>;
      final cached = CachedLanguageResult.fromJson(data);

      // Check expiration
      if (cached.isExpired) {
        await _prefs!.remove(key);
        return null;
      }

      Logger.debug('Cache hit for $filePath', 'LanguageCacheService');
      return cached;
    } catch (e) {
      return null;
    }
  }

  /// Cache detection result
  Future<void> cacheResult(
    String filePath,
    LanguageDetectionResult result,
  ) async {
    if (!_initialized) await initialize();

    try {
      // Clean old entries if needed
      await _cleanupIfNeeded();

      final key = _getCacheKey(filePath);
      final cached = CachedLanguageResult(
        filePath: filePath,
        language: result.detectedLanguage,
        confidence: result.confidence,
        probabilities: result.probabilities,
        cachedAt: DateTime.now(),
      );

      await _prefs!.setString(key, jsonEncode(cached.toJson()));

      // Update index
      await _addToIndex(filePath);

      Logger.debug(
        'Cached result for $filePath: ${result.detectedLanguage}',
        'LanguageCacheService',
      );
    } catch (e, st) {
      Logger.error('Failed to cache result', 'LanguageCacheService', e, st);
    }
  }

  /// Invalidate cache for specific file
  Future<void> invalidate(String filePath) async {
    if (!_initialized) await initialize();

    try {
      final key = _getCacheKey(filePath);
      await _prefs!.remove(key);
      await _removeFromIndex(filePath);
      Logger.debug('Invalidated cache for $filePath', 'LanguageCacheService');
    } catch (e) {
      // Ignore errors
    }
  }

  /// Clear all cached results
  Future<void> clearAll() async {
    if (!_initialized) await initialize();

    try {
      final index = _getIndex();
      for (final path in index) {
        final key = _getCacheKey(path);
        await _prefs!.remove(key);
      }
      await _prefs!.remove('language_cache_index');
      Logger.info('Cleared all language cache', 'LanguageCacheService');
    } catch (e, st) {
      Logger.error('Failed to clear cache', 'LanguageCacheService', e, st);
    }
  }

  /// Get cache statistics
  Future<CacheStats> getStats() async {
    if (!_initialized) await initialize();

    try {
      final index = _getIndex();
      var validEntries = 0;
      var expiredEntries = 0;

      for (final path in index) {
        final result = await getCachedResult(path);
        if (result != null) {
          validEntries++;
        } else {
          expiredEntries++;
        }
      }

      return CacheStats(
        totalEntries: index.length,
        validEntries: validEntries,
        expiredEntries: expiredEntries,
        hitRate: _calculateHitRate(),
      );
    } catch (e) {
      return CacheStats.empty();
    }
  }

  /// Generate cache key from file path
  String _getCacheKey(String filePath) {
    final hash = filePath.hashCode.toRadixString(16);
    return 'lang_cache_$hash';
  }

  /// Get list of cached file paths
  List<String> _getIndex() {
    final indexJson = _prefs!.getString('language_cache_index');
    if (indexJson == null) return [];
    try {
      return List<String>.from(jsonDecode(indexJson) as List);
    } catch (_) {
      return [];
    }
  }

  /// Add file path to index
  Future<void> _addToIndex(String filePath) async {
    final index = _getIndex();
    if (!index.contains(filePath)) {
      index.add(filePath);
      await _prefs!.setString('language_cache_index', jsonEncode(index));
    }
  }

  /// Remove file path from index
  Future<void> _removeFromIndex(String filePath) async {
    final index = _getIndex();
    index.remove(filePath);
    await _prefs!.setString('language_cache_index', jsonEncode(index));
  }

  /// Clean up old entries if cache is too large
  Future<void> _cleanupIfNeeded() async {
    final index = _getIndex();
    if (index.length < maxCacheEntries) return;

    // Remove oldest entries
    final toRemove = index.length - maxCacheEntries + 100;
    final sorted = <CachedLanguageResult>[];

    for (final path in index) {
      final result = await getCachedResult(path);
      if (result != null) {
        sorted.add(result);
      }
    }

    sorted.sort((a, b) => a.cachedAt.compareTo(b.cachedAt));

    for (var i = 0; i < toRemove && i < sorted.length; i++) {
      await invalidate(sorted[i].filePath);
    }

    Logger.info(
      'Cleaned up $toRemove old cache entries',
      'LanguageCacheService',
    );
  }

  double _calculateHitRate() {
    // Simplified hit rate calculation
    return 0.0;
  }

  bool get isInitialized => _initialized;
}

/// Cached language detection result
class CachedLanguageResult {
  final String filePath;
  final String language;
  final double confidence;
  final Map<String, double> probabilities;
  final DateTime cachedAt;

  CachedLanguageResult({
    required this.filePath,
    required this.language,
    required this.confidence,
    required this.probabilities,
    required this.cachedAt,
  });

  factory CachedLanguageResult.fromJson(Map<String, dynamic> json) {
    return CachedLanguageResult(
      filePath: json['filePath'] as String,
      language: json['language'] as String,
      confidence: json['confidence'] as double,
      probabilities: Map<String, double>.from(json['probabilities'] as Map),
      cachedAt: DateTime.parse(json['cachedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'filePath': filePath,
    'language': language,
    'confidence': confidence,
    'probabilities': probabilities,
    'cachedAt': cachedAt.toIso8601String(),
  };

  bool get isExpired {
    return DateTime.now().difference(cachedAt) >
        LanguageCacheService.cacheExpiration;
  }

  /// Convert to detection result
  LanguageDetectionResult toDetectionResult() {
    return LanguageDetectionResult(
      detectedLanguage: language,
      probabilities: probabilities,
      confidence: confidence,
      isConfident: confidence >= 0.65,
      processingTime: Duration.zero,
    );
  }
}

/// Cache statistics
class CacheStats {
  final int totalEntries;
  final int validEntries;
  final int expiredEntries;
  final double hitRate;

  CacheStats({
    required this.totalEntries,
    required this.validEntries,
    required this.expiredEntries,
    required this.hitRate,
  });

  factory CacheStats.empty() {
    return CacheStats(
      totalEntries: 0,
      validEntries: 0,
      expiredEntries: 0,
      hitRate: 0.0,
    );
  }

  double get efficiency => totalEntries > 0 ? validEntries / totalEntries : 0.0;
}
