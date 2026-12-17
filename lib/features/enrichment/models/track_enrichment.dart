// cspell:disable
import 'dart:convert';

// ================================================================
// MUDOO SMART MUSIC INTELLIGENCE — Data Models
// ================================================================

// ── Enums ─────────────────────────────────────────────────────

enum EnrichmentStatus {
  pending,       // never processed
  processing,    // in flight
  recognized,    // successfully identified
  failed,        // error during processing
  unrecognized,  // no match found in any provider
  skipped,       // user or setting disabled
}

enum EnrichmentSource { acrcloud, acoustid, musicbrainz, manual }

// ── RecognitionResult ─────────────────────────────────────────

class RecognitionResult {
  final String? title;
  final String? artist;
  final String? album;
  final String? albumArtist;
  final String? genre;
  final int? year;
  final String? releaseDate;
  final String? composer;
  final String? label;
  final String? language;
  final int? durationMs;
  final int? trackNumber;
  final String? isrc;
  final String? country;
  final bool? explicit;
  final double? popularity;
  final String? coverUrl;
  final String? musicbrainzId;
  final double confidence;
  final EnrichmentSource source;

  const RecognitionResult({
    this.title,
    this.artist,
    this.album,
    this.albumArtist,
    this.genre,
    this.year,
    this.releaseDate,
    this.composer,
    this.label,
    this.language,
    this.durationMs,
    this.trackNumber,
    this.isrc,
    this.country,
    this.explicit,
    this.popularity,
    this.coverUrl,
    this.musicbrainzId,
    this.confidence = 0.0,
    this.source = EnrichmentSource.musicbrainz,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'artist': artist,
        'album': album,
        'album_artist': albumArtist,
        'genre': genre,
        'year': year,
        'release_date': releaseDate,
        'composer': composer,
        'label': label,
        'language': language,
        'duration_ms': durationMs,
        'track_number': trackNumber,
        'isrc': isrc,
        'country': country,
        'explicit': explicit,
        'popularity': popularity,
        'cover_url': coverUrl,
        'musicbrainz_id': musicbrainzId,
        'confidence': confidence,
        'source': source.name,
      };

  factory RecognitionResult.fromJson(Map<String, dynamic> json) =>
      RecognitionResult(
        title: json['title'] as String?,
        artist: json['artist'] as String?,
        album: json['album'] as String?,
        albumArtist: json['album_artist'] as String?,
        genre: json['genre'] as String?,
        year: json['year'] as int?,
        releaseDate: json['release_date'] as String?,
        composer: json['composer'] as String?,
        label: json['label'] as String?,
        language: json['language'] as String?,
        durationMs: json['duration_ms'] as int?,
        trackNumber: json['track_number'] as int?,
        isrc: json['isrc'] as String?,
        country: json['country'] as String?,
        explicit: json['explicit'] as bool?,
        popularity: (json['popularity'] as num?)?.toDouble(),
        coverUrl: json['cover_url'] as String?,
        musicbrainzId: json['musicbrainz_id'] as String?,
        confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
        source: EnrichmentSource.values.firstWhere(
          (e) => e.name == json['source'],
          orElse: () => EnrichmentSource.musicbrainz,
        ),
      );
}

// ── AIInsights ────────────────────────────────────────────────

class AIInsights {
  final String? mood;
  final List<String> tags;
  final String? summary;

  const AIInsights({this.mood, this.tags = const [], this.summary});

  Map<String, dynamic> toJson() => {
        'mood': mood,
        'tags': tags,
        'summary': summary,
      };

  factory AIInsights.fromJson(Map<String, dynamic> json) => AIInsights(
        mood: json['mood'] as String?,
        tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? [],
        summary: json['summary'] as String?,
      );
}

// ── TrackEnrichment ───────────────────────────────────────────

class TrackEnrichment {
  final String trackId;
  final String? trackUri;
  final String? fingerprint;
  final double? confidence;
  final EnrichmentSource? source;
  final DateTime? recognizedAt;
  final bool autoFilled;
  final AIInsights? aiInsights;
  final RecognitionResult? suggestedMetadata;
  final EnrichmentStatus status;

  const TrackEnrichment({
    required this.trackId,
    this.trackUri,
    this.fingerprint,
    this.confidence,
    this.source,
    this.recognizedAt,
    this.autoFilled = false,
    this.aiInsights,
    this.suggestedMetadata,
    this.status = EnrichmentStatus.pending,
  });

  TrackEnrichment copyWith({
    String? trackUri,
    String? fingerprint,
    double? confidence,
    EnrichmentSource? source,
    DateTime? recognizedAt,
    bool? autoFilled,
    AIInsights? aiInsights,
    RecognitionResult? suggestedMetadata,
    EnrichmentStatus? status,
  }) =>
      TrackEnrichment(
        trackId: trackId,
        trackUri: trackUri ?? this.trackUri,
        fingerprint: fingerprint ?? this.fingerprint,
        confidence: confidence ?? this.confidence,
        source: source ?? this.source,
        recognizedAt: recognizedAt ?? this.recognizedAt,
        autoFilled: autoFilled ?? this.autoFilled,
        aiInsights: aiInsights ?? this.aiInsights,
        suggestedMetadata: suggestedMetadata ?? this.suggestedMetadata,
        status: status ?? this.status,
      );

  Map<String, dynamic> toMap() => {
        'track_id': trackId,
        'track_uri': trackUri,
        'fingerprint': fingerprint,
        'confidence': confidence,
        'source': source?.name,
        'recognized_at': recognizedAt?.millisecondsSinceEpoch,
        'auto_filled': autoFilled ? 1 : 0,
        'mood': aiInsights?.mood,
        'tags': jsonEncode(aiInsights?.tags ?? <String>[]),
        'ai_summary': aiInsights?.summary,
        'metadata_json': suggestedMetadata != null
            ? jsonEncode(suggestedMetadata!.toJson())
            : null,
        'status': status.name,
      };

  factory TrackEnrichment.fromMap(Map<String, dynamic> map) {
    RecognitionResult? meta;
    final metaJson = map['metadata_json'] as String?;
    if (metaJson != null && metaJson.isNotEmpty) {
      try {
        meta = RecognitionResult.fromJson(
          jsonDecode(metaJson) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    AIInsights? ai;
    final mood = map['mood'] as String?;
    final tagsStr = map['tags'] as String?;
    final summary = map['ai_summary'] as String?;
    if (mood != null || tagsStr != null || summary != null) {
      List<String> tags = [];
      if (tagsStr != null && tagsStr.isNotEmpty) {
        try {
          tags = (jsonDecode(tagsStr) as List<dynamic>).cast<String>();
        } catch (_) {}
      }
      ai = AIInsights(mood: mood, tags: tags, summary: summary);
    }

    return TrackEnrichment(
      trackId: map['track_id'] as String,
      trackUri: map['track_uri'] as String?,
      fingerprint: map['fingerprint'] as String?,
      confidence: (map['confidence'] as num?)?.toDouble(),
      source: (map['source'] as String?) != null
          ? EnrichmentSource.values.firstWhere(
              (e) => e.name == map['source'],
              orElse: () => EnrichmentSource.musicbrainz,
            )
          : null,
      recognizedAt: map['recognized_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['recognized_at'] as int)
          : null,
      autoFilled: (map['auto_filled'] as int? ?? 0) == 1,
      aiInsights: ai,
      suggestedMetadata: meta,
      status: EnrichmentStatus.values.firstWhere(
        (e) => e.name == (map['status'] as String? ?? 'pending'),
        orElse: () => EnrichmentStatus.pending,
      ),
    );
  }
}

// ── EnrichmentProgress ────────────────────────────────────────

class EnrichmentProgress {
  final int total;
  final int processed;
  final int identified;
  final int coversDownloaded;
  final int failed;
  final bool isRunning;
  final bool isPaused;

  const EnrichmentProgress({
    this.total = 0,
    this.processed = 0,
    this.identified = 0,
    this.coversDownloaded = 0,
    this.failed = 0,
    this.isRunning = false,
    this.isPaused = false,
  });

  EnrichmentProgress copyWith({
    int? total,
    int? processed,
    int? identified,
    int? coversDownloaded,
    int? failed,
    bool? isRunning,
    bool? isPaused,
  }) =>
      EnrichmentProgress(
        total: total ?? this.total,
        processed: processed ?? this.processed,
        identified: identified ?? this.identified,
        coversDownloaded: coversDownloaded ?? this.coversDownloaded,
        failed: failed ?? this.failed,
        isRunning: isRunning ?? this.isRunning,
        isPaused: isPaused ?? this.isPaused,
      );

  double get progressFraction => total == 0 ? 0.0 : processed / total;

  bool get isDone => !isRunning && total > 0 && processed >= total;
}
