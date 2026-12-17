// cspell:disable
import 'package:flutter/services.dart';
import '../models/gemma_models.dart';
import 'gemma_compatibility_service.dart';
import 'gemma_model_manager.dart';

/// Local Gemma inference service.
/// Privacy-first: all inference runs on-device, no network calls (RULES.md).
/// Latency target: < 3 seconds per GEMMA.md PERFORMANCE spec.
class GemmaInferenceService {
  static final GemmaInferenceService _instance =
      GemmaInferenceService._internal();
  factory GemmaInferenceService() => _instance;
  GemmaInferenceService._internal();

  static const _channel = MethodChannel('com.mudoo.player/gemma');

  final _compatibility = GemmaCompatibilityService();
  final _modelManager = GemmaModelManager();

  bool _modelLoaded = false;
  GemmaModelType? _loadedType;

  bool get isModelLoaded => _modelLoaded;
  GemmaModelType? get loadedModelType => _loadedType;

  // ── Model lifecycle ──────────────────────────────────────

  /// Load [type] model into inference engine.
  /// Enforces compatibility check — blocks NONE devices automatically.
  Future<void> loadModel(GemmaModelType type, {int maxTokens = 1024}) async {
    if (_modelLoaded && _loadedType == type) return;

    final report = await _compatibility.getReport();
    if (!report.canInfer) {
      throw UnsupportedError(
        'Device cannot run Gemma (${report.level.name}). ${report.warning ?? ""}',
      );
    }

    final present = await _modelManager.isModelPresent(type);
    if (!present) {
      throw StateError(
        'Model ${type.fileName} not downloaded. Call GemmaModelManager.startDownload() first.',
      );
    }

    try {
      await _channel.invokeMethod<void>('loadModel', {
        'model': type.channelKey,
        'maxTokens': maxTokens,
      });
      _modelLoaded = true;
      _loadedType = type;
    } on PlatformException catch (e) {
      _modelLoaded = false;
      _loadedType = null;
      throw Exception('loadModel failed: ${e.message}');
    }
  }

  Future<void> unloadModel() async {
    try {
      await _channel.invokeMethod<void>('unloadModel');
    } finally {
      _modelLoaded = false;
      _loadedType = null;
    }
  }

  Future<bool> isLoadedOnNative() async {
    try {
      return await _channel.invokeMethod<bool>('isModelLoaded') ?? false;
    } on PlatformException {
      return false;
    }
  }

  // ── Inference ────────────────────────────────────────────

  /// Run inference with [prompt]. Returns response text + optional JSON action.
  /// Falls back gracefully if model is not loaded.
  Future<GemmaInferenceResult> infer(String prompt) async {
    if (prompt.trim().isEmpty) {
      throw ArgumentError('Prompt cannot be empty.');
    }
    if (!_modelLoaded) {
      throw StateError('Model not loaded. Call loadModel() first.');
    }
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'infer',
        {'prompt': prompt},
      );
      if (raw == null) throw Exception('Null response from native inference');
      return GemmaInferenceResult.fromMap(raw);
    } on PlatformException catch (e) {
      if (e.code == 'MODEL_NOT_LOADED') {
        _modelLoaded = false;
        throw StateError('Model was unloaded unexpectedly. Please reload.');
      }
      throw Exception('Inference error: ${e.message}');
    }
  }

  // ── High-level helpers ───────────────────────────────────

  /// Recommend tracks for a given context.
  /// Returns JSON action or plain text — caller handles both.
  Future<GemmaInferenceResult> recommendTracks({
    required String currentTrackTitle,
    required String currentArtist,
    required String mood,
  }) async {
    final prompt =
        'Recommend similar music to "$currentTrackTitle" by $currentArtist. '
        'Current mood: $mood. '
        'Reply with a JSON action: {"action":"play_music","filter":"<genre or mood>"}';
    return infer(prompt);
  }

  /// Generate playlist name and description from a list of genres.
  Future<GemmaInferenceResult> generatePlaylistMeta({
    required List<String> genres,
    required String mood,
  }) async {
    final prompt =
        'Create a playlist name and short description for genres: ${genres.join(", ")}. '
        'Mood: $mood. Be creative and concise. '
        'Reply with JSON: {"action":"create_playlist","name":"<name>","description":"<desc>"}';
    return infer(prompt);
  }

  /// Semantic music search — returns a filter/query suggestion.
  Future<GemmaInferenceResult> semanticSearch(String userQuery) async {
    final prompt =
        'The user wants to find music matching: "$userQuery". '
        'Reply with JSON: {"action":"search_music","query":"<refined search terms>"}';
    return infer(prompt);
  }

  /// Auto-classify a track given title and artist.
  Future<GemmaInferenceResult> classifyTrack({
    required String title,
    required String artist,
  }) async {
    final prompt =
        'Classify the music track "$title" by $artist. '
        'Reply with JSON: {"action":"classify_track","genre":"<genre>","language":"<language>","mood":"<mood>"}';
    return infer(prompt);
  }
}
