// cspell:disable
import 'dart:async';
import '../services/media_scanner_service.dart';
import '../../models/audio_track.dart';
import 'audio_indexer.dart';
import 'sync_orchestrator.dart';

enum DiscoveryState { idle, scanning, indexing, analyzing, completed, error }

class DiscoveryProgress {
  final DiscoveryState state;
  final int totalFiles;
  final int processedFiles;
  final String status;
  final double percentage;

  const DiscoveryProgress({required this.state, this.totalFiles = 0, this.processedFiles = 0, required this.status, this.percentage = 0.0});
}

class DiscoveryEngine {
  static DiscoveryEngine? _instance;
  factory DiscoveryEngine() => _instance ??= DiscoveryEngine._();
  DiscoveryEngine._();

  final _musicScanner = MediaScannerService();
  final _indexer = AudioIndexer();
  final _syncOrchestrator = SyncOrchestrator();

  final _progressController = StreamController<DiscoveryProgress>.broadcast();
  Stream<DiscoveryProgress> get progressStream => _progressController.stream;

  DiscoveryState _currentState = DiscoveryState.idle;
  bool _isScanning = false;

  Future<void> initialize() async {
    await _indexer.initialize();
    await _syncOrchestrator.initialize();
  }

  Future<List<AudioFileIndex>> startFullScan() async {
    if (_isScanning) return [];
    _isScanning = true;
    _currentState = DiscoveryState.scanning;
    try {
      final tracks = await _musicScanner.scanAllAudio();
      final indexed = await _indexer.indexTracks(tracks.map((t) => AudioTrack.fromTrackEntity(t)).toList());
      _currentState = DiscoveryState.completed;
      return indexed;
    } finally {
      _isScanning = false;
    }
  }

  void _onMusicScanProgress(ScanProgress progress) {
    _progressController.add(DiscoveryProgress(
      state: _currentState,
      status: progress.status,
      percentage: progress.progressPercentage,
      totalFiles: progress.totalFiles,
      processedFiles: progress.processedFiles,
    ));
  }

  void dispose() {
    _progressController.close();
    _syncOrchestrator.dispose();
  }
}
