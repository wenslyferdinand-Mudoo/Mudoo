// cspell:disable
import 'dart:async';
import 'package:flutter/services.dart';
import '../models/gemma_models.dart';

/// Manages Gemma model lifecycle: download, pause/resume, delete, checksum, storage.
/// All model files stored in device internal storage (not assets).
class GemmaModelManager {
  static final GemmaModelManager _instance = GemmaModelManager._internal();
  factory GemmaModelManager() => _instance;
  GemmaModelManager._internal();

  static const _channel = MethodChannel('com.mudoo.player/gemma');
  static const _downloadEvents = EventChannel(
    'com.mudoo.player/gemma_download',
  );

  /// Stream of download progress events from native layer.
  /// Always returns a fresh broadcast stream — safe after Flutter lifecycle restarts.
  Stream<GemmaDownloadProgress> get downloadProgress => _downloadEvents
      .receiveBroadcastStream()
      .where((event) => event is Map)
      .map(
        (event) =>
            GemmaDownloadProgress.fromMap(event as Map<Object?, Object?>),
      );

  // ── Model state ──────────────────────────────────────────

  Future<bool> isModelPresent(GemmaModelType type) async {
    try {
      return await _channel.invokeMethod<bool>('isModelPresent', {
            'model': type.channelKey,
          }) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<String?> getModelPath(GemmaModelType type) async {
    try {
      return await _channel.invokeMethod<String>('getModelPath', {
        'model': type.channelKey,
      });
    } on PlatformException {
      return null;
    }
  }

  Future<GemmaStorageInfo?> getStorageInfo() async {
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'getStorageInfo',
      );
      return raw != null ? GemmaStorageInfo.fromMap(raw) : null;
    } on PlatformException {
      return null;
    }
  }

  // ── Download lifecycle ───────────────────────────────────

  /// Start downloading [type] model from [downloadUrl].
  /// Blocks if storage < 2 GB (enforced on native side).
  /// Refused on the native side when no trusted SHA-256 fingerprint is
  /// configured for the model: promotion and load are fail-closed.
  Future<void> startDownload(GemmaModelType type, String downloadUrl) async {
    try {
      await _channel.invokeMethod<void>('startDownload', {
        'model': type.channelKey,
        'url': downloadUrl,
      });
    } on PlatformException catch (e) {
      throw Exception('startDownload failed (${e.code}): ${e.message}');
    }
  }

  Future<void> pauseDownload() async {
    try {
      await _channel.invokeMethod<void>('pauseDownload');
    } on PlatformException catch (e) {
      throw Exception('pauseDownload failed: ${e.message}');
    }
  }

  Future<void> resumeDownload(GemmaModelType type, String downloadUrl) async {
    try {
      await _channel.invokeMethod<void>('resumeDownload', {
        'model': type.channelKey,
        'url': downloadUrl,
      });
    } on PlatformException catch (e) {
      throw Exception('resumeDownload failed (${e.code}): ${e.message}');
    }
  }

  Future<bool> deleteModel(GemmaModelType type) async {
    try {
      return await _channel.invokeMethod<bool>('deleteModel', {
            'model': type.channelKey,
          }) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  // ── Checksum ─────────────────────────────────────────────

  /// Returns true only when a configured SHA-256 fingerprint matches the file.
  /// An unconfigured or malformed fingerprint always returns false.
  Future<bool> verifyChecksum(GemmaModelType type) async {
    try {
      return await _channel.invokeMethod<bool>('verifyChecksum', {
            'model': type.channelKey,
          }) ??
          false;
    } on PlatformException catch (e) {
      throw Exception('verifyChecksum failed: ${e.message}');
    }
  }
}
