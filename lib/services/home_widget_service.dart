// cspell:disable
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import '../core/logger.dart';
import '../core_engine/events/event_types.dart';
import '../models/track_entity.dart';
import 'app_event_service.dart';
import 'unified_audio_service.dart';

// ============================================================
// HOME WIDGET SERVICE — Android Home Screen AppWidget Bridge
// ============================================================
// Pushes live playback state to the Android OS AppWidget
// (the widget the user pins to their home/lock screen).
//
// Architecture:
//   UnifiedAudioService value notifiers
//     ↓ (listener)
//   HomeWidgetService._pushState()
//     ↓ home_widget package
//   SharedPreferences("HomeWidgetPlugin")
//     ↓ AppWidgetManager.ACTION_APPWIDGET_UPDATE
//   MudooWidgetProvider.onUpdate() → RemoteViews update
//
// Does NOT modify UnifiedAudioService (stable — listen-only).
// ============================================================

class HomeWidgetService {
  static final HomeWidgetService _instance = HomeWidgetService._internal();
  factory HomeWidgetService() => _instance;
  HomeWidgetService._internal();

  static const String _androidName = 'MudooWidgetProvider';

  // SharedPreferences keys read by MudooWidgetProvider.kt
  static const String keyTitle = 'widget_title';
  static const String keyArtist = 'widget_artist';
  static const String keyPlaying = 'widget_is_playing';
  static const String keyPos = 'widget_progress';
  static const String keyDur = 'widget_duration';
  static const String keyCover = 'widget_cover_path';

  bool _initialized = false;
  late final VoidCallback _trackListener;
  late final VoidCallback _stateListener;
  late final VoidCallback _positionListener;
  late final VoidCallback _durationListener;
  StreamSubscription? _widgetRefreshSub;
  DateTime _lastPush = DateTime.fromMillisecondsSinceEpoch(0);

  // ── Lifecycle ──────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;
    if (!UnifiedAudioService.isInitialized) {
      Logger.error('HomeWidgetService: UnifiedAudioService not ready');
      return;
    }
    try {
      final audio = UnifiedAudioService.instance;
      _trackListener = () => _pushState(force: true).ignore();
      _stateListener = () => _pushState(force: true).ignore();
      _positionListener = () => _pushState().ignore();
      _durationListener = () => _pushState(force: true).ignore();

      audio.currentTrack.addListener(_trackListener);
      audio.isPlaying.addListener(_stateListener);
      audio.position.addListener(_positionListener);
      audio.duration.addListener(_durationListener);

      _widgetRefreshSub = AppEventService.instance
          .on(EventTypes.widgetRefresh)
          .listen((_) {
            _pushState(force: true).ignore();
          });

      _initialized = true;
      await _pushState(force: true); // push current state immediately
      Logger.info('HomeWidgetService initialized');
    } catch (e) {
      Logger.error('HomeWidgetService init error: $e');
    }
  }

  void dispose() {
    if (!_initialized) return;
    _widgetRefreshSub?.cancel();
    _widgetRefreshSub = null;

    final audio = UnifiedAudioService.instance;
    audio.currentTrack.removeListener(_trackListener);
    audio.isPlaying.removeListener(_stateListener);
    audio.position.removeListener(_positionListener);
    audio.duration.removeListener(_durationListener);
    _initialized = false;
  }

  /// Request Android launcher to pin Mudoo widget to home screen.
  ///
  /// Returns true when the pin request is successfully dispatched.
  /// On unsupported devices/launchers or any error, returns false.
  Future<bool> requestPinToHomeScreen() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }

    try {
      // Best effort: ensure latest playback state is pushed before pin.
      if (_initialized) {
        await _pushState(force: true);
      }

      final supported = await HomeWidget.isRequestPinWidgetSupported() ?? false;
      if (!supported) {
        Logger.warning('HomeWidget pin not supported by launcher');
        return false;
      }

      await HomeWidget.requestPinWidget(androidName: _androidName);
      Logger.info('HomeWidget pin request sent');
      return true;
    } catch (e) {
      Logger.error('HomeWidget pin request error: $e');
      return false;
    }
  }

  // ── Internal ───────────────────────────────────────────────

  Future<void> _pushState({bool force = false}) async {
    try {
      final now = DateTime.now();
      if (!force && now.difference(_lastPush) < const Duration(seconds: 1)) {
        return;
      }
      _lastPush = now;

      final audio = UnifiedAudioService.instance;
      final track = audio.currentTrack.value;
      final playing = audio.isPlaying.value;
      final pos = audio.position.value;
      final dur = audio.duration.value;

      await Future.wait([
        HomeWidget.saveWidgetData<String>(keyTitle, track?.title ?? ''),
        HomeWidget.saveWidgetData<String>(keyArtist, track?.artist ?? ''),
        HomeWidget.saveWidgetData<bool>(keyPlaying, playing),
        HomeWidget.saveWidgetData<int>(keyPos, pos.inSeconds),
        HomeWidget.saveWidgetData<int>(keyDur, dur.inSeconds),
        HomeWidget.saveWidgetData<String>(
          keyCover,
          _resolveCoverArtPath(track) ?? '',
        ),
      ]);
      await HomeWidget.updateWidget(androidName: _androidName);
    } catch (e) {
      Logger.error('HomeWidgetService push error: $e');
    }
  }

  String? _resolveCoverArtPath(TrackEntity? track) {
    if (track == null) return null;
    final coverPath = track.coverPath;
    if (coverPath != null && coverPath.isNotEmpty) {
      return coverPath;
    }
    final coverUrl = track.coverUrl;
    if (coverUrl == null || coverUrl.isEmpty) {
      return null;
    }
    // Remote URLs cannot be consumed directly by RemoteViews; only return local paths.
    if (coverUrl.startsWith('http')) {
      return null;
    }
    return coverUrl;
  }
}
