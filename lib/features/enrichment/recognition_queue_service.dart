// cspell:disable
import 'dart:async';
import 'dart:collection';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../../core/logger.dart';
import '../../core/services/gemma_inference_service.dart';
import '../../data/repositories/track_enrichment_repository.dart';
import '../../models/audio_track.dart';
import '../../models/enrichment_settings.dart';
import 'ai_enrichment_service.dart';
import 'enrichment_applier_service.dart';
import 'models/track_enrichment.dart';
import 'music_recognition_service.dart';

/// ================================================================
/// RECOGNITION QUEUE SERVICE
///
/// Orchestrates the Smart Music Intelligence pipeline:
///   1. Audio fingerprint (Isolate, ≤ 5 s)
///   2. Music recognition (ACRCloud → MusicBrainz, ≤ 10 s)
///   3. Cover download (≤ 10 s)
///   4. Metadata apply (DatabaseService)
///   5. AI enrichment (Gemma, ≤ 5 s)
///   6. Persist in track_enrichment table
///
/// Queue: max [_maxConcurrent] parallel jobs via _Semaphore.
/// Controls: pause / resume / cancel.
/// Progress: ValueNotifier<EnrichmentProgress> (no global setState).
/// ================================================================
class RecognitionQueueService {
  static final RecognitionQueueService _instance =
      RecognitionQueueService._internal();
  factory RecognitionQueueService() => _instance;
  RecognitionQueueService._internal();

  static const _maxConcurrent = 5;

  final _recognition  = MusicRecognitionService();
  final _applier      = EnrichmentApplierService();
  final _ai           = AIEnrichmentService();
  final _repo         = TrackEnrichmentRepository();
  final _semaphore    = _Semaphore(_maxConcurrent);

  /// Reactive progress — observe via ValueListenableBuilder.
  final progress = ValueNotifier<EnrichmentProgress>(
    const EnrichmentProgress(),
  );

  bool _running   = false;
  bool _paused    = false;
  bool _cancelled = false;

  bool get isRunning => _running;
  bool get isPaused  => _paused;

  // ── Init ──────────────────────────────────────────────────

  Future<void> initialize() async {
    await _repo.initialize();
  }

  // ── Controls ──────────────────────────────────────────────

  void pause() {
    _paused = true;
    progress.value = progress.value.copyWith(isPaused: true);
    Logger.info('RecognitionQueueService: paused');
  }

  void resume() {
    _paused = false;
    progress.value = progress.value.copyWith(isPaused: false);
    Logger.info('RecognitionQueueService: resumed');
  }

  void cancel() {
    _cancelled = true;
    Logger.info('RecognitionQueueService: cancelled');
  }

  // ── Start ─────────────────────────────────────────────────

  /// Enqueues all tracks that have not yet been processed (or previously
  /// failed). Safe to call multiple times — idempotent.
  Future<void> startEnrichment(List<AudioTrack> tracks) async {
    if (_running && !_paused) {
      Logger.info('RecognitionQueueService: already running');
      return;
    }

    final settings = EnrichmentSettings();
    if (!settings.autoEnrichment) {
      Logger.info('RecognitionQueueService: auto-enrichment disabled');
      return;
    }
    if (!await _checkNetwork(settings)) {
      Logger.info('RecognitionQueueService: network unavailable or wifi-only restriction');
      return;
    }

    final pendingIds = _repo.getPendingIds(tracks.map((t) => t.id).toList());
    final pending =
        tracks.where((t) => pendingIds.contains(t.id)).toList();

    if (pending.isEmpty) {
      Logger.info('RecognitionQueueService: no pending tracks');
      return;
    }

    _running   = true;
    _paused    = false;
    _cancelled = false;
    progress.value = EnrichmentProgress(
      total: pending.length,
      isRunning: true,
    );

    Logger.info(
      'RecognitionQueueService: starting enrichment '
      'for ${pending.length} tracks',
    );

    try {
      // Launch all jobs concurrently, gated by semaphore
      await Future.wait(
        pending.map((t) => _processWithSemaphore(t, settings)),
      );
    } finally {
      _running = false;
      progress.value = progress.value.copyWith(isRunning: false);
      Logger.info(
        'RecognitionQueueService done — '
        'identified: ${progress.value.identified}, '
        'covers: ${progress.value.coversDownloaded}, '
        'failed: ${progress.value.failed}',
      );
    }
  }

  // ── Internal processing ───────────────────────────────────

  Future<void> _processWithSemaphore(
    AudioTrack track,
    EnrichmentSettings settings,
  ) async {
    // Honour pause (polling, low overhead)
    while (_paused && !_cancelled) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    if (_cancelled) return;

    await _semaphore.acquire();
    try {
      await _processTrack(track, settings);
    } finally {
      _semaphore.release();
    }
  }

  Future<void> _processTrack(
    AudioTrack track,
    EnrichmentSettings settings,
  ) async {
    if (_cancelled) return;
    try {
      // ── Step 1: Mark as processing ────────────────────────
      await _repo.updateStatus(track.id, EnrichmentStatus.processing);

      // ── Step 2: Fingerprint (Isolate) ─────────────────────
      final fp = await _recognition.generateFingerprint(track.path);

      // ── Step 2b: Fingerprint dedup — skip network if already known ────
      if (fp != null) {
        final duplicate = _repo.findByFingerprint(fp, excludeTrackId: track.id);
        if (duplicate != null) {
          final dupMeta = duplicate.suggestedMetadata!;
          String? localCoverPath;
          if (settings.downloadCovers && dupMeta.coverUrl != null) {
            localCoverPath = await _applier.downloadCover(
              track.id,
              dupMeta.coverUrl!,
            );
            if (localCoverPath != null) _bumpCovers();
          }
          await _applier.applyToTrack(
            track,
            dupMeta,
            localCoverPath: localCoverPath,
          );
          await _repo.saveOrUpdate(
            TrackEnrichment(
              trackId: track.id,
              trackUri: track.path,
              fingerprint: fp,
              confidence: duplicate.confidence,
              source: duplicate.source,
              recognizedAt: DateTime.now(),
              autoFilled: true,
              suggestedMetadata: dupMeta,
              status: EnrichmentStatus.recognized,
            ),
          );
          _bumpIdentified();
          Logger.info(
            'RecognitionQueueService: dedup hit for "${track.title}" '
            '(same fingerprint as ${duplicate.trackId})',
          );
          return;
        }
      }

      // ── Step 3: Recognition ───────────────────────────────
      final result = await _recognition.recognize(track);

      if (result == null) {
        await _repo.updateStatus(track.id, EnrichmentStatus.unrecognized);
        _bumpFailed();
        return;
      }

      // ── Step 4: Cover download ────────────────────────────
      String? localCoverPath;
      if (settings.downloadCovers && result.coverUrl != null) {
        localCoverPath = await _applier.downloadCover(
          track.id,
          result.coverUrl!,
        );
        if (localCoverPath != null) _bumpCovers();
      }

      // ── Step 5: Apply metadata ────────────────────────────
      await _applier.applyToTrack(
        track,
        result,
        localCoverPath: localCoverPath,
      );

      // ── Step 6: AI enrichment (Gemma — only if model loaded) ────
      AIInsights? ai;
      if (settings.gemmaAnalysis && GemmaInferenceService().isModelLoaded) {
        ai = await _ai.analyzeTrack(
          title: result.title ?? track.displayTitle,
          artist: result.artist ?? track.artist,
          genre: result.genre ?? track.genre,
          album: result.album ?? track.album,
        );
      }

      // ── Step 7: Persist ───────────────────────────────────
      await _repo.saveOrUpdate(
        TrackEnrichment(
          trackId: track.id,
          trackUri: track.path,
          fingerprint: fp,
          confidence: result.confidence,
          source: result.source,
          recognizedAt: DateTime.now(),
          autoFilled: true,
          aiInsights: ai,
          suggestedMetadata: result,
          status: EnrichmentStatus.recognized,
        ),
      );
      _bumpIdentified();
    } catch (e) {
      Logger.error(
        'RecognitionQueueService._processTrack(${track.id}): $e',
      );
      await _repo.updateStatus(track.id, EnrichmentStatus.failed);
      _bumpFailed();
    }
  }

  // ── Network check ─────────────────────────────────────────

  Future<bool> _checkNetwork(EnrichmentSettings settings) async {
    try {
      final results = await Connectivity().checkConnectivity();
      final hasWifi   = results.contains(ConnectivityResult.wifi);
      final hasMobile = results.contains(ConnectivityResult.mobile);
      if (!hasWifi && !hasMobile) return false;
      if (settings.wifiOnly && !hasWifi) return false;
      return true;
    } catch (_) {
      return true; // assume online if check fails
    }
  }

  // ── Progress helpers ──────────────────────────────────────

  void _bumpIdentified() {
    final p = progress.value;
    progress.value = p.copyWith(
      processed: p.processed + 1,
      identified: p.identified + 1,
    );
  }

  void _bumpCovers() {
    progress.value = progress.value.copyWith(
      coversDownloaded: progress.value.coversDownloaded + 1,
    );
  }

  void _bumpFailed() {
    final p = progress.value;
    progress.value = p.copyWith(
      processed: p.processed + 1,
      failed: p.failed + 1,
    );
  }
}

// ── Counting semaphore ────────────────────────────────────────────

class _Semaphore {
  _Semaphore(this._max);
  final int _max;
  int _count = 0;
  final _queue = Queue<Completer<void>>();

  Future<void> acquire() async {
    if (_count < _max) {
      _count++;
      return;
    }
    final c = Completer<void>();
    _queue.add(c);
    await c.future;
  }

  void release() {
    if (_queue.isNotEmpty) {
      _queue.removeFirst().complete();
    } else {
      _count = (_count - 1).clamp(0, _max);
    }
  }
}
