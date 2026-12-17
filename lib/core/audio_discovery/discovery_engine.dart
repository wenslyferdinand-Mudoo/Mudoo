// cspell:disable
import 'dart:async';
import '../../services/music_scanner_service.dart';
import '../../core/services/permission_service.dart';
import 'audio_indexer.dart';
import 'sync_orchestrator.dart';
import '../logger.dart';

/// ============================================================
/// AUDIO DISCOVERY ENGINE — Mudoo Universal Audio Discovery
/// ============================================================
///
/// Architecture: Central orchestrator for all audio discovery
/// - Encapsulates existing MusicScannerService & MediaScannerService
/// - Adds language analysis queue integration
/// - Provides unified API for full/incremental/smart scans
/// - Emits stream for UI synchronization
///
/// Usage:
///   await DiscoveryEngine().initialize();
///   await DiscoveryEngine().startFullScan();
/// ============================================================

/// Discovery states
enum DiscoveryState { idle, scanning, indexing, analyzing, completed, error }

/// Discovery progress event
class DiscoveryProgress {
  final DiscoveryState state;
  final int totalFiles;
  final int processedFiles;
  final int indexedFiles;
  final int languageAnalyzed;
  final String? currentFile;
  final String status;
  final double percentage;
  final Map<String, int> filesBySource;

  const DiscoveryProgress({
    required this.state,
    this.totalFiles = 0,
    this.processedFiles = 0,
    this.indexedFiles = 0,
    this.languageAnalyzed = 0,
    this.currentFile,
    required this.status,
    this.percentage = 0.0,
    this.filesBySource = const {},
  });

  DiscoveryProgress copyWith({
    DiscoveryState? state,
    int? totalFiles,
    int? processedFiles,
    int? indexedFiles,
    int? languageAnalyzed,
    String? currentFile,
    String? status,
    double? percentage,
    Map<String, int>? filesBySource,
  }) {
    return DiscoveryProgress(
      state: state ?? this.state,
      totalFiles: totalFiles ?? this.totalFiles,
      processedFiles: processedFiles ?? this.processedFiles,
      indexedFiles: indexedFiles ?? this.indexedFiles,
      languageAnalyzed: languageAnalyzed ?? this.languageAnalyzed,
      currentFile: currentFile ?? this.currentFile,
      status: status ?? this.status,
      percentage: percentage ?? this.percentage,
      filesBySource: filesBySource ?? this.filesBySource,
    );
  }
}

/// Audio source locations
class AudioSources {
  static const List<String> systemPaths = [
    'Music',
    'Podcasts',
    'Audiobooks',
    'Download',
    'Downloads',
    'Documents',
    'DCIM',
    'Recordings',
    'Audio',
  ];

  static const List<String> appPaths = [
    'WhatsApp/Media/WhatsApp Audio',
    'WhatsApp/Media/WhatsApp Voice Notes',
    'WhatsApp Business/Media/WhatsApp Audio',
    'Telegram/Telegram Audio',
    'Telegram/Telegram Documents',
    'Bluetooth',
    'VidMate',
    'YouTube',
    'SoundDownloader',
    'TikTok',
  ];

  static const List<String> oemRecordings = [
    'Samsung/Voice Recorder',
    'MIUI/sound_recorder',
    'Huawei/Sounds',
    'OPPO/Recordings',
    'Realme/Recordings',
    'Vivo/recordings',
    ' recordings',
    'VoiceRecorder',
    'SoundRecorder',
  ];

  static const List<String> allExtensions = [
    '.mp3',
    '.wav',
    '.aac',
    '.m4a',
    '.flac',
    '.ogg',
    '.opus',
    '.wma',
    '.amr',
    '.awb',
  ];
}

/// ============================================================
/// DISCOVERY ENGINE — Singleton Central Controller
/// ============================================================
class DiscoveryEngine {
  static DiscoveryEngine? _instance;
  factory DiscoveryEngine() => _instance ??= DiscoveryEngine._();
  DiscoveryEngine._();

  // Services
  final _musicScanner = MusicScannerService();
  final _indexer = AudioIndexer();
  final _syncOrchestrator = SyncOrchestrator();

  // State
  final _progressController = StreamController<DiscoveryProgress>.broadcast();
  Stream<DiscoveryProgress> get progressStream => _progressController.stream;

  DiscoveryState _currentState = DiscoveryState.idle;
  DiscoveryState get currentState => _currentState;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  bool _isScanning = false;
  bool get isScanning => _isScanning;

  // Streams
  StreamSubscription? _musicScanSub;

  /// ============================================================
  /// INITIALIZATION
  /// ============================================================

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      Logger.info('[DiscoveryEngine] Initializing...');

      // Initialize indexer
      await _indexer.initialize();

      // Initialize sync orchestrator for continuous monitoring
      await _syncOrchestrator.initialize();

      _isInitialized = true;
      Logger.info('[DiscoveryEngine] Initialized successfully');
    } catch (e, stack) {
      Logger.error(
        '[DiscoveryEngine] Initialization failed',
        'DiscoveryEngine',
        e,
        stack,
      );
      _emit(DiscoveryState.error, status: 'Initialization failed: $e');
    }
  }

  /// ============================================================
  /// FULL DEVICE SCAN
  /// ============================================================

  Future<List<AudioFileIndex>> startFullScan() async {
    if (_isScanning) {
      Logger.warning('[DiscoveryEngine] Scan already in progress');
      return [];
    }

    if (!await _checkPermissions()) {
      _emit(DiscoveryState.error, status: 'Storage permissions required');
      return [];
    }

    _isScanning = true;
    _currentState = DiscoveryState.scanning;

    try {
      Logger.info('[DiscoveryEngine] Starting full device scan...');
      _emit(
        DiscoveryState.scanning,
        status: 'Scanning device for audio files...',
      );

      // Use existing MusicScannerService for comprehensive scan
      final stopwatch = Stopwatch()..start();

      // Listen to music scanner progress
      _musicScanSub = _musicScanner.progressStream.listen(
        (progress) => _onMusicScanProgress(progress),
        onError: (e) => Logger.error(
          '[DiscoveryEngine] Music scan error',
          'DiscoveryEngine',
          e,
        ),
      );

      // Start comprehensive scan
      final tracks = await _musicScanner.scanAllAudio();

      await _musicScanSub?.cancel();
      _musicScanSub = null;

      stopwatch.stop();

      Logger.info(
        '[DiscoveryEngine] Full scan completed: ${tracks.length} tracks in ${stopwatch.elapsed}',
      );

      // Index all discovered files
      _currentState = DiscoveryState.indexing;
      _emit(DiscoveryState.indexing, status: 'Indexing discovered files...');

      final indexed = await _indexer.indexTracks(tracks);

      // Start language analysis queue
      _currentState = DiscoveryState.analyzing;
      _emit(DiscoveryState.analyzing, status: 'Analyzing audio languages...');
      await _indexer.analyzeLanguages();

      _currentState = DiscoveryState.completed;
      _emit(
        DiscoveryState.completed,
        status: 'Discovery complete: ${indexed.length} files indexed',
        totalFiles: tracks.length,
        indexedFiles: indexed.length,
      );

      return indexed;
    } catch (e, stack) {
      Logger.error(
        '[DiscoveryEngine] Full scan failed',
        'DiscoveryEngine',
        e,
        stack,
      );
      _currentState = DiscoveryState.error;
      _emit(DiscoveryState.error, status: 'Scan failed: $e');
      return [];
    } finally {
      _isScanning = false;
    }
  }

  /// ============================================================
  /// INCREMENTAL SCAN
  /// ============================================================

  Future<List<AudioFileIndex>> startIncrementalScan() async {
    if (_isScanning) return [];

    _isScanning = true;
    _currentState = DiscoveryState.scanning;

    try {
      Logger.info('[DiscoveryEngine] Starting incremental scan...');
      _emit(DiscoveryState.scanning, status: 'Checking for new audio files...');

      // Get last scan timestamp
      final lastScan = await _indexer.getLastScanTimestamp();

      // Scan only files modified since last scan - fallback to full scan for now
      final allTracks = await _musicScanner.scanAllAudio();
      final newTracks = lastScan != null
          ? allTracks
                .where(
                  (t) =>
                      t.lastModified != null &&
                      t.lastModified!.isAfter(lastScan),
                )
                .toList()
          : allTracks;

      if (newTracks.isEmpty) {
        _emit(DiscoveryState.completed, status: 'No new audio files found');
        return [];
      }

      // Index new files
      _currentState = DiscoveryState.indexing;
      final indexed = await _indexer.indexTracks(newTracks);

      // Analyze languages
      _currentState = DiscoveryState.analyzing;
      await _indexer.analyzeLanguages();

      _currentState = DiscoveryState.completed;
      _emit(
        DiscoveryState.completed,
        status: 'Added ${indexed.length} new files',
        totalFiles: newTracks.length,
        indexedFiles: indexed.length,
      );

      return indexed;
    } catch (e, stack) {
      Logger.error(
        '[DiscoveryEngine] Incremental scan failed',
        'DiscoveryEngine',
        e,
        stack,
      );
      _currentState = DiscoveryState.error;
      return [];
    } finally {
      _isScanning = false;
    }
  }

  /// ============================================================
  /// SMART SCAN (Quick Mode)
  /// ============================================================

  Future<List<AudioFileIndex>> startSmartScan() async {
    if (_isScanning) return [];

    _isScanning = true;

    try {
      Logger.info('[DiscoveryEngine] Starting smart scan...');
      _emit(DiscoveryState.scanning, status: 'Smart scanning...');

      // Quick scan: filter by common directories
      final allTracks = await _musicScanner.scanAllAudio();
      final tracks = allTracks.where((t) {
        final path = t.path.toLowerCase();
        return path.contains('/music/') ||
            path.contains('/download') ||
            path.contains('/audio/') ||
            path.contains('/whatsapp/');
      }).toList();

      if (tracks.isEmpty) {
        _emit(DiscoveryState.completed, status: 'No audio files in quick scan');
        return [];
      }

      // Index without deep analysis
      final indexed = await _indexer.indexTracks(tracks, quickMode: true);

      _currentState = DiscoveryState.completed;
      _emit(
        DiscoveryState.completed,
        status: 'Quick scan: ${indexed.length} files',
        totalFiles: tracks.length,
        indexedFiles: indexed.length,
      );

      return indexed;
    } catch (e, stack) {
      Logger.error(
        '[DiscoveryEngine] Smart scan failed',
        'DiscoveryEngine',
        e,
        stack,
      );
      return [];
    } finally {
      _isScanning = false;
    }
  }

  /// ============================================================
  /// CONTINUOUS SYNC
  /// ============================================================

  void startContinuousSync() {
    Logger.info('[DiscoveryEngine] Starting continuous sync...');
    _syncOrchestrator.startMonitoring(
      onNewFiles: (paths) async {
        Logger.info('[DiscoveryEngine] New files detected: ${paths.length}');
        await startIncrementalScan();
      },
      onDeletedFiles: (paths) async {
        Logger.info('[DiscoveryEngine] Files deleted: ${paths.length}');
        await _indexer.removeByPaths(paths);
      },
    );
  }

  void stopContinuousSync() {
    Logger.info('[DiscoveryEngine] Stopping continuous sync...');
    _syncOrchestrator.stopMonitoring();
  }

  /// ============================================================
  /// GETTERS
  /// ============================================================

  Future<List<AudioFileIndex>> getAllIndexedFiles() async {
    return _indexer.getAllFiles();
  }

  Future<List<AudioFileIndex>> getFilesByLanguage(String language) async {
    return _indexer.getFilesByLanguage(language);
  }

  Future<Map<String, int>> getLanguageDistribution() async {
    return _indexer.getLanguageDistribution();
  }

  Future<AudioFileIndex?> getFileByPath(String path) async {
    return _indexer.getFileByPath(path);
  }

  /// ============================================================
  /// PRIVATE HELPERS
  /// ============================================================

  Future<bool> _checkPermissions() async {
    final permissionService = PermissionService();
    final result = await permissionService.requestAllPermissions();
    return result.canScanMusic;
  }

  void _onMusicScanProgress(dynamic progress) {
    // Bridge music scanner progress to discovery progress
    _progressController.add(
      DiscoveryProgress(
        state: _currentState,
        status: progress.message?.toString() ?? 'Scanning...',
        percentage: (progress.percentage as num?)?.toDouble() ?? 0.0,
        totalFiles: (progress.totalFiles as num?)?.toInt() ?? 0,
        processedFiles: (progress.processedFiles as num?)?.toInt() ?? 0,
      ),
    );
  }

  void _emit(
    DiscoveryState state, {
    String status = '',
    int totalFiles = 0,
    int processedFiles = 0,
    int indexedFiles = 0,
    int languageAnalyzed = 0,
  }) {
    final percentage = totalFiles > 0
        ? (processedFiles / totalFiles * 100)
        : 0.0;

    _progressController.add(
      DiscoveryProgress(
        state: state,
        status: status,
        totalFiles: totalFiles,
        processedFiles: processedFiles,
        indexedFiles: indexedFiles,
        languageAnalyzed: languageAnalyzed,
        percentage: percentage,
      ),
    );
  }

  void dispose() {
    _musicScanSub?.cancel();
    _progressController.close();
    _syncOrchestrator.dispose();
  }
}
