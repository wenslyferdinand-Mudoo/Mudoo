import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart' show rootNavigatorKey;
import '../models/track_entity.dart';
import '../ui/screens/futurist_now_playing_screen.dart';
import '../utils/logger.dart';
import 'unified_audio_service.dart';

/// ============================================================
/// INTENT HANDLER SERVICE — Android "Open With" Audio Support
/// ============================================================
/// Bridges Android ACTION_VIEW / ACTION_SEND intents to the
/// internal audio player (UnifiedAudioService.playTrack).
///
/// Flow:
///   File manager taps audio → Android sends intent to MainActivity
///   → MainActivity sends URI via MethodChannel
///   → IntentHandlerService resolves URI → builds TrackEntity
///   → UnifiedAudioService.playTrack() starts playback
///
/// Supported URI schemes:
///   file://   — absolute path on device storage
///   content:// — Storage Access Framework / media store URIs
/// ============================================================
class IntentHandlerService {
  static final IntentHandlerService _instance =
      IntentHandlerService._internal();
  factory IntentHandlerService() => _instance;
  IntentHandlerService._internal();

  // ignore: prefer_constructors_over_static_methods
  static IntentHandlerService get instance => IntentHandlerService();

  static const _channel =
      MethodChannel('com.mudoo.player/intent');

  bool _initialized = false;
  bool get isInitialized => _initialized;

  // ── Lifecycle ─────────────────────────────────────────────

  /// Call once after UnifiedAudioService is ready.
  /// Checks for a pending URI (app launched via audio file)
  /// and registers the live handler (app already running).
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    // Register handler for when app is already running (onNewIntent)
    _channel.setMethodCallHandler(_onMethodCall);

    // Check if the app was launched via an audio intent
    try {
      final initialUri = await _channel.invokeMethod<String?>('getInitialUri');
      if (initialUri != null && initialUri.isNotEmpty) {
        Logger.info('IntentHandlerService: initial URI = $initialUri');
        await _handleUri(initialUri);
      }
    } catch (e) {
      Logger.error('IntentHandlerService: getInitialUri failed: $e');
    }

    Logger.info('IntentHandlerService initialized');
  }

  // ── MethodChannel handler ─────────────────────────────────

  Future<dynamic> _onMethodCall(MethodCall call) async {
    if (call.method == 'onAudioIntent') {
      final args = call.arguments as Map?;
      final uri = args?['uri'] as String?;
      if (uri != null && uri.isNotEmpty) {
        Logger.info('IntentHandlerService: live intent URI = $uri');
        await _handleUri(uri);
      }
    }
  }

  // ── URI resolver ──────────────────────────────────────────

  Future<void> _handleUri(String rawUri) async {
    try {
      final track = _buildTrack(rawUri);
      if (!UnifiedAudioService.isInitialized) {
        Logger.warning('IntentHandlerService: UnifiedAudioService not ready');
        return;
      }
      await UnifiedAudioService.instance.playTrack(track);
      Logger.info('IntentHandlerService: playback started for "$rawUri"');
      _openNowPlayingWhenReady();
    } catch (e) {
      Logger.error('IntentHandlerService: failed to play "$rawUri": $e');
    }
  }

  /// Open the Now Playing screen once the navigator is ready.
  /// Retries on subsequent frames if the Navigator is not yet attached
  /// (e.g. when the app is still on the splash screen at intent-launch).
  void _openNowPlayingWhenReady({int attempt = 0}) {
    void tryPush() {
      final navigator = rootNavigatorKey.currentState;
      if (navigator == null) {
        if (attempt >= 20) {
          Logger.warning(
            'IntentHandlerService: navigator never ready, '
            'skipping Now Playing route',
          );
          return;
        }
        // Retry on next frame (~16ms). 20 attempts = ~320ms grace period.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _openNowPlayingWhenReady(attempt: attempt + 1);
        });
        return;
      }
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const NowPlayingScreen(),
        ),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => tryPush());
  }

  /// Build a minimal TrackEntity from a URI string.
  /// just_audio on Android supports both file:// and content:// URIs natively.
  TrackEntity _buildTrack(String rawUri) {
    // Derive a display title from the URI
    final decoded = Uri.decodeFull(rawUri);
    final fileName = decoded.split('/').last.split('?').first;
    final nameWithoutExt =
        fileName.contains('.') ? fileName.split('.').first : fileName;

    // Resolve the playback path:
    // - file:// → strip scheme, pass absolute path
    // - content:// → pass raw URI string (just_audio handles it on Android)
    final String playPath;
    if (rawUri.startsWith('file://')) {
      playPath = rawUri.replaceFirst('file://', '');
    } else {
      playPath = rawUri;
    }

    return TrackEntity(
      id: 'intent_${rawUri.hashCode}',
      path: playPath,
      title: nameWithoutExt,
      artist: 'Unknown Artist',
      album: 'Unknown Album',
      duration: Duration.zero,
    );
  }
}
