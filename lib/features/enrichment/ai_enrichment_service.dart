// cspell:disable
import 'dart:async';
import 'dart:convert';

import '../../core/logger.dart';
import '../../core/services/gemma_inference_service.dart';
import 'models/track_enrichment.dart';

/// ================================================================
/// AI ENRICHMENT SERVICE — Gemma-powered track analysis
///
/// Produces:
///   - Mood (Worship / Motivational / Romantic / Sad / Relax /
///           Party / Inspirational / Focus / Workout / Chill)
///   - Smart tags (Female Vocal, Acoustic, Gospel, Afrobeat, …)
///   - AI summary ≤ 150 words
///
/// Falls back gracefully when Gemma is not loaded.
/// Timeout: 5 seconds max.
/// ================================================================
class AIEnrichmentService {
  static final AIEnrichmentService _instance =
      AIEnrichmentService._internal();
  factory AIEnrichmentService() => _instance;
  AIEnrichmentService._internal();

  static const _timeout = Duration(seconds: 5);

  static const _validMoods = [
    'Worship',
    'Motivational',
    'Romantic',
    'Sad',
    'Relax',
    'Party',
    'Inspirational',
    'Focus',
    'Workout',
    'Chill',
  ];

  // ── Public API ────────────────────────────────────────────

  Future<AIInsights?> analyzeTrack({
    required String title,
    required String artist,
    String? genre,
    String? album,
  }) async {
    try {
      final result = await GemmaInferenceService()
          .infer(_buildPrompt(title, artist, genre, album))
          .timeout(_timeout);
      return _parseInsights(result.text);
    } on TimeoutException {
      Logger.error('AIEnrichmentService: Gemma timeout for "$title"');
      return null;
    } on StateError {
      // Gemma model not loaded — silently skip
      return null;
    } catch (e) {
      Logger.error('AIEnrichmentService.analyzeTrack("$title"): $e');
      return null;
    }
  }

  // ── Prompt ────────────────────────────────────────────────

  String _buildPrompt(
    String title,
    String artist,
    String? genre,
    String? album,
  ) {
    final context = StringBuffer('Track: "$title" by $artist');
    if (album != null && album.isNotEmpty) context.write(' (album: "$album")');
    if (genre != null && genre.isNotEmpty) context.write(' [genre: $genre]');

    return '''
$context

Respond ONLY with a single JSON object, no markdown, no explanation:
{"mood":"<${_validMoods.join('|')}>","tags":["<tag1>","<tag2>","<tag3>"],"summary":"<1-3 sentences about ambiance, style, ideal listening context>"}''';
  }

  // ── Parser ────────────────────────────────────────────────

  AIInsights? _parseInsights(String text) {
    if (text.trim().isEmpty) return null;

    // Extract first JSON block
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start != -1 && end > start) {
      try {
        final json = jsonDecode(text.substring(start, end + 1))
            as Map<String, dynamic>;
        final mood = json['mood'] as String?;
        final rawTags = json['tags'] as List<dynamic>? ?? [];
        final summary = json['summary'] as String?;

        return AIInsights(
          mood: _validateMood(mood),
          tags: rawTags.cast<String>(),
          summary: summary != null && summary.length > 150
              ? '${summary.substring(0, 147)}…'
              : summary,
        );
      } catch (_) {}
    }

    // Fallback: extract mood from plain text
    final lower = text.toLowerCase();
    String? mood;
    for (final m in _validMoods) {
      if (lower.contains(m.toLowerCase())) {
        mood = m;
        break;
      }
    }

    final summary = text.length > 150 ? '${text.substring(0, 147)}…' : text;
    return AIInsights(mood: mood, tags: const [], summary: summary);
  }

  String? _validateMood(String? raw) {
    if (raw == null) return null;
    return _validMoods.firstWhere(
      (m) => m.toLowerCase() == raw.toLowerCase(),
      orElse: () => '',
    ).nullIfEmpty;
  }
}

extension _NullIfEmpty on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}
