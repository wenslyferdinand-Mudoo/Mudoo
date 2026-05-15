// cspell:disable
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/play_history_service.dart';
import '../../services/unified_audio_service.dart';
import '../../models/track_entity.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_model.dart' show Song;
import '../../providers/audio_provider.dart';
import '../../ui/screens/edit_track_screen.dart';
import '../../ui/theme/theme_extensions.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/playlist_service.dart';
import '../../models/audio_track.dart' show AudioTrack;
import '../../services/sleep_timer_service.dart';

/// ============================================
/// FUTURISTIC NOW PLAYING SCREEN - MUDOO 2026
/// ============================================
/// Next-generation immersive audio player
/// Premium AI-powered music experience
/// GPU-optimized 120fps animations

// Listening modes for adaptive experience
enum ListeningMode { focus, chill, energy, sleep, workout, commute, party }

// Music mood detection for color adaptation
enum MusicMood {
  energetic,
  calm,
  romantic,
  melancholic,
  party,
  focus,
  angry,
  happy,
  sleepy,
}

// UI context for time/activity adaptation
enum UiContext {
  morning,
  afternoon,
  evening,
  night,
  workout,
  commute,
  home,
  focus,
}

// Haptic feedback patterns
enum HapticPattern { beat, melody, bass, off }

// Sleep timer options
enum SleepTimerOption {
  off,
  minutes15,
  minutes30,
  minutes45,
  minutes60,
  endOfTrack,
}

// ==================== DATA MODELS ====================

class LyricLine {
  final String text;
  final int startMs;
  final int endMs;
  final List<LyricWord> words;

  const LyricLine({
    required this.text,
    required this.startMs,
    required this.endMs,
    required this.words,
  });
}

class LyricWord {
  final String text;
  final int startMs;
  final int durationMs;

  const LyricWord({
    required this.text,
    required this.startMs,
    required this.durationMs,
  });
}

class QueueItem {
  final Song song;
  final String id;
  final bool isPlaying;

  const QueueItem({
    required this.song,
    required this.id,
    this.isPlaying = false,
  });
}

class FriendActivity {
  final String name;
  final String songTitle;
  final String artist;
  final bool isActive;
  final int minutesAgo;

  const FriendActivity({
    required this.name,
    required this.songTitle,
    required this.artist,
    required this.isActive,
    required this.minutesAgo,
  });
}

class NowPlayingScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic>? song;

  const NowPlayingScreen({super.key, this.song});

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen>
    with TickerProviderStateMixin {
  // Animation controllers
  late AnimationController _playController;
  late AnimationController _rotationController;
  late AnimationController _waveController;
  late AnimationController _breathingController;
  late AnimationController _particleController;
  late AnimationController _glowPulseController;
  late AnimationController _morphController;

  // State variables
  bool _showLyrics = false;
  bool _showListeningModes = false;
  bool _showQueue = false;
  bool _hqEnabled = false;
  bool _spatialAudioEnabled = false;
  bool _motionReduced = false;
  final bool _beatHapticsEnabled = true;
  String _lyricsText = '';
  late TextEditingController _lyricsController;
  ListeningMode _currentMode = ListeningMode.chill;
  MusicMood _detectedMood = MusicMood.calm;
  final HapticPattern _hapticPattern = HapticPattern.beat;

  // Audio-reactive visualization
  final List<double> _spectrumBands = List.filled(64, 0.0);
  final List<double> _frequencyBands = List.filled(12, 0.0);
  double _bassIntensity = 0.0;
  double _beatPhase = 0.0;
  double _playbackSpeed = 1.0;
  SleepTimerOption _sleepTimer = SleepTimerOption.off;
  Timer? _visualizerTimer;
  Timer? _beatTimer;
  // Sleep timer countdown is now sourced from SleepTimerService (background-safe)
  int? get _sleepTimerSecondsRemaining =>
      SleepTimerService.instance.remainingSeconds.value;
  late VoidCallback _sleepTimerListener;

  final ScrollController _lyricsScrollController = ScrollController();

  // Queue
  List<QueueItem> _queue = [];

  // Waveform data for progress bar
  final List<double> _waveformData = List.generate(120, (i) {
    final t = i / 120;
    return 0.3 +
        0.4 * math.sin(t * math.pi * 4) +
        0.2 * math.sin(t * math.pi * 12);
  });

  // Drag progress
  double _dragProgress = 0.0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _lyricsController = TextEditingController();
    _lyricsText = UnifiedAudioService.instance.currentTrack.value?.lyrics ?? '';

    // Listen to real audio visualizer data
    _startRealVisualizer();
    _startBeatDetection();
    _detectMoodFromMetadata();
    // Sync sleep timer state from background service
    _sleepTimerListener = () {
      if (!mounted) return;
      final svc = SleepTimerService.instance;
      setState(() {
        _sleepTimer = svc.isActive.value
            ? SleepTimerOption
                  .minutes15 // marker: timer active
            : SleepTimerOption.off;
      });
    };
    SleepTimerService.instance.isActive.addListener(_sleepTimerListener);
    // Restore UI state if timer was already active before screen opened
    if (SleepTimerService.instance.isActive.value) {
      _sleepTimer = SleepTimerOption.minutes15;
    }

    final isPlaying = UnifiedAudioService.instance.isPlaying.value;
    if (isPlaying) _startAnimations();
    _loadAccessibilityPrefs();
  }

  void _startRealVisualizer() {
    // Connect to real audio service waveform data
    final service = UnifiedAudioService.instance;
    service.waveformData.addListener(_onWaveformUpdate);
    service.bassIntensity.addListener(_onBassUpdate);
    service.beatPhase.addListener(_onBeatUpdate);
    service.isPlaying.addListener(_onPlayingStateChange);
    service.currentTrack.addListener(_onTrackChanged);
  }

  void _onWaveformUpdate() {
    if (mounted) {
      setState(() {
        final data = UnifiedAudioService.instance.waveformData.value;
        // Update 12 frequency bands from 64-band waveform
        for (int i = 0; i < 12; i++) {
          final startIdx = (i * data.length / 12).floor();
          final endIdx = ((i + 1) * data.length / 12).floor();
          var sum = 0.0;
          for (int j = startIdx; j < endIdx && j < data.length; j++) {
            sum += data[j];
          }
          _frequencyBands[i] = sum / (endIdx - startIdx);
        }
        // Copy full spectrum
        for (int i = 0; i < _spectrumBands.length && i < data.length; i++) {
          _spectrumBands[i] = data[i];
        }
      });
    }
  }

  void _onBassUpdate() {
    if (mounted) {
      setState(() {
        _bassIntensity = UnifiedAudioService.instance.bassIntensity.value;
      });
    }
  }

  void _onBeatUpdate() {
    if (mounted) {
      setState(() {
        _beatPhase = UnifiedAudioService.instance.beatPhase.value;
      });
    }
  }

  void _onPlayingStateChange() {
    if (mounted) {
      final isPlaying = UnifiedAudioService.instance.isPlaying.value;
      if (isPlaying) {
        _startAnimations();
      } else {
        _stopAnimations();
      }
    }
  }

  void _onTrackChanged() {
    if (!mounted) return;
    final track = UnifiedAudioService.instance.currentTrack.value;
    setState(() {
      _lyricsText = track?.lyrics ?? '';
    });
    // Auto-reset lyrics scroll when track changes
    if (_lyricsScrollController.hasClients) {
      _lyricsScrollController.jumpTo(0);
    }
  }

  Future<void> _loadAccessibilityPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(
          () => _motionReduced = prefs.getBool('mudoo_motion_reduced') ?? false,
        );
      }
    } catch (_) {}
  }

  void _initializeAnimations() {
    _playController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _rotationController = AnimationController(
      duration: const Duration(seconds: 12),
      vsync: this,
    );

    _waveController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    );

    _breathingController = AnimationController(
      duration: const Duration(milliseconds: 4000),
      vsync: this,
    )..repeat(reverse: true);

    _particleController = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat();

    _glowPulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _morphController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    // Sync with play state
    _playController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _rotationController.repeat();
        _waveController.repeat();
      } else if (status == AnimationStatus.dismissed) {
        _rotationController.stop();
        _waveController.stop();
      }
    });
  }

  void _startAnimations() {
    _playController.forward();
    if (!_rotationController.isAnimating) _rotationController.repeat();
    if (!_waveController.isAnimating) _waveController.repeat();
  }

  void _stopAnimations() {
    _playController.reverse();
    _rotationController.stop();
    _waveController.stop();
  }

  void _startBeatDetection() {
    _beatTimer = Timer.periodic(const Duration(milliseconds: 25), (timer) {
      if (mounted && _beatHapticsEnabled && !_motionReduced) {
        if (_bassIntensity > 0.7 && _beatPhase < 0.1) {
          _triggerBeatHaptic();
        }
      }
    });
  }

  void _triggerBeatHaptic() {
    switch (_hapticPattern) {
      case HapticPattern.beat:
        HapticService().tap();
        break;
      case HapticPattern.bass:
        if (_bassIntensity > 0.8) {
          HapticService().action();
        }
        break;
      case HapticPattern.melody:
        HapticService().light();
        break;
      case HapticPattern.off:
        break;
    }
  }

  void _updateQueueFromPlaylist() {
    final audioController = ref.read(audioControlProvider);
    final playlist = audioController.service.trackQueue;
    final currentIndex = audioController.service.currentQueueIndex;

    setState(() {
      _queue = playlist.asMap().entries.map((entry) {
        final index = entry.key;
        final track = entry.value;
        return QueueItem(
          song: track.toSong(),
          id: 'queue_$index',
          isPlaying: index == currentIndex,
        );
      }).toList();
    });
  }

  void _reorderQueue(int oldIndex, int newIndex) {
    final audioController = ref.read(audioControlProvider);
    final playlist = List<TrackEntity>.from(audioController.service.trackQueue);

    if (newIndex > oldIndex) newIndex--;
    final item = playlist.removeAt(oldIndex);
    playlist.insert(newIndex, item);

    audioController.setQueue(
      playlist,
      initialIndex: audioController.service.currentQueueIndex,
    );
    _updateQueueFromPlaylist();
    HapticService().action();
  }

  void _setPlaybackSpeed(double speed) {
    setState(() => _playbackSpeed = speed);
    final audioController = ref.read(audioControlProvider);
    audioController.setSpeed(speed);
    _showFeatureToast('Speed: ${speed}x');
  }

  void _setSleepTimer(SleepTimerOption option) {
    setState(() => _sleepTimer = option);

    if (option == SleepTimerOption.off) {
      SleepTimerService.instance.cancel();
      _showFeatureToast('Sleep timer off');
      return;
    }

    int seconds;
    switch (option) {
      case SleepTimerOption.minutes15:
        seconds = 15 * 60;
        break;
      case SleepTimerOption.minutes30:
        seconds = 30 * 60;
        break;
      case SleepTimerOption.minutes45:
        seconds = 45 * 60;
        break;
      case SleepTimerOption.minutes60:
        seconds = 60 * 60;
        break;
      case SleepTimerOption.endOfTrack:
        final audioController = ref.read(audioControlProvider);
        final duration = audioController.service.duration.value;
        final position = audioController.service.position.value;
        seconds = duration.inSeconds - position.inSeconds;
        break;
      default:
        return;
    }

    // Delegate to background-safe service
    SleepTimerService.instance.setSeconds(seconds);
    _showFeatureTimerToast();
  }

  void _showFeatureTimerToast() {
    String message;
    if (_sleepTimer == SleepTimerOption.endOfTrack) {
      message = 'Sleep timer: End of track';
    } else if (_sleepTimerSecondsRemaining != null) {
      final minutes = (_sleepTimerSecondsRemaining! / 60).ceil();
      message = 'Sleep timer: $minutes min';
    } else {
      message = 'Sleep timer off';
    }
    _showFeatureToast(message);
  }

  void _detectMoodFromMetadata() {
    final track = UnifiedAudioService.instance.currentTrack.value;

    if (track != null) {
      final genre = (track.genre ?? '').toLowerCase();
      final title = track.title.toLowerCase();

      setState(() {
        if (genre.contains('rock') ||
            genre.contains('electronic') ||
            genre.contains('dance') ||
            genre.contains('pop')) {
          _detectedMood = MusicMood.energetic;
        } else if (genre.contains('jazz') ||
            genre.contains('classical') ||
            genre.contains('ambient') ||
            genre.contains('chill')) {
          _detectedMood = MusicMood.calm;
        } else if (genre.contains('r&b') ||
            genre.contains('soul') ||
            title.contains('love')) {
          _detectedMood = MusicMood.romantic;
        } else if (genre.contains('blues') ||
            genre.contains('sad') ||
            title.contains('rain')) {
          _detectedMood = MusicMood.melancholic;
        } else if (genre.contains('hip-hop') ||
            genre.contains('rap') ||
            genre.contains('trap')) {
          _detectedMood = MusicMood.party;
        } else {
          _detectedMood = MusicMood.calm;
        }
      });
    }
  }

  @override
  void dispose() {
    // Remove UnifiedAudioService listeners
    final service = UnifiedAudioService.instance;
    service.waveformData.removeListener(_onWaveformUpdate);
    service.bassIntensity.removeListener(_onBassUpdate);
    service.beatPhase.removeListener(_onBeatUpdate);
    service.isPlaying.removeListener(_onPlayingStateChange);
    service.currentTrack.removeListener(_onTrackChanged);

    _playController.dispose();
    _rotationController.dispose();
    _waveController.dispose();
    _breathingController.dispose();
    _particleController.dispose();
    _glowPulseController.dispose();
    _morphController.dispose();
    _lyricsController.dispose();
    _lyricsScrollController.dispose();
    _visualizerTimer?.cancel();
    _beatTimer?.cancel();
    SleepTimerService.instance.isActive.removeListener(_sleepTimerListener);
    super.dispose();
  }

  String _formatDuration(int ms) {
    if (ms <= 0) return '00:00';
    final d = Duration(milliseconds: ms);
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // Get dynamic colors based on mood
  List<Color> get _moodColors {
    switch (_detectedMood) {
      case MusicMood.energetic:
        return [
          const Color(0xFFFF6B6B),
          const Color(0xFFFF8E53),
          const Color(0xFFFF6B9D),
        ];
      case MusicMood.calm:
        return [
          const Color(0xFF00D1FF),
          const Color(0xFF6C5CE7),
          const Color(0xFF00D1FF),
        ];
      case MusicMood.romantic:
        return [
          const Color(0xFFFF6B9D),
          const Color(0xFFFF8E72),
          const Color(0xFFFF6B6B),
        ];
      case MusicMood.melancholic:
        return [
          const Color(0xFF6C5CE7),
          const Color(0xFF4834D4),
          const Color(0xFF686DE0),
        ];
      case MusicMood.party:
        return [
          const Color(0xFF00D1FF),
          const Color(0xFFFF6B9D),
          const Color(0xFFFFD93D),
        ];
      case MusicMood.focus:
        return [
          const Color(0xFF00D1FF),
          const Color(0xFF00B894),
          const Color(0xFF00D1FF),
        ];
      case MusicMood.angry:
        return [
          const Color(0xFFFF0000),
          const Color(0xFF8B0000),
          const Color(0xFFFF4500),
        ];
      case MusicMood.happy:
        return [
          const Color(0xFFFFD93D),
          const Color(0xFFFF6B6B),
          const Color(0xFFFF8E53),
        ];
      case MusicMood.sleepy:
        return [
          const Color(0xFF6C5CE7),
          const Color(0xFF4834D4),
          const Color(0xFF2D3436),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final audioService = UnifiedAudioService.instance;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF0D0D1A),
              const Color(0xFF1A1A2E),
              _moodColors[1].withAlpha(30),
              const Color(0xFF16213E),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Animated background particles - Synchronisé avec état lecture
            if (!_motionReduced)
              Positioned.fill(
                child: ValueListenableBuilder<bool>(
                  valueListenable: audioService.isPlaying,
                  builder: (context, isPlaying, child) {
                    return CustomPaint(
                      painter: _ParticleFieldPainter(
                        animation: _particleController.value,
                        mood: _detectedMood,
                        isPlaying: isPlaying,
                      ),
                    );
                  },
                ),
              ),

            // Breathing ambient glow
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _breathingController,
                builder: (context, child) {
                  return Container(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.3, -0.5),
                        radius: 0.8 + (_breathingController.value * 0.2),
                        colors: [
                          _moodColors[0].withAlpha(
                            (20 + _breathingController.value * 30).round(),
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Glassmorphism overlay
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      const Color(0xFF0D0D1A).withAlpha(180),
                    ],
                  ),
                ),
              ),
            ),

            SafeArea(
              child: GestureDetector(
                onVerticalDragUpdate: (details) {
                  if (details.primaryDelta! > 20) {
                    Navigator.pop(context);
                  }
                },
                child: Column(
                  children: [
                    // Header with glassmorphism
                    _buildFuturisticHeader(l10n),

                    // Main content with real-time updates
                    Expanded(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: audioService.isPlaying,
                        builder: (context, isPlaying, child) {
                          return ValueListenableBuilder<Duration>(
                            valueListenable: audioService.position,
                            builder: (context, position, child) {
                              return ValueListenableBuilder<Duration>(
                                valueListenable: audioService.duration,
                                builder: (context, duration, child) {
                                  return ValueListenableBuilder<TrackEntity?>(
                                    valueListenable: audioService.currentTrack,
                                    builder: (context, currentTrack, child) {
                                      return ValueListenableBuilder<bool>(
                                        valueListenable:
                                            audioService.isShuffled,
                                        builder: (context, isShuffled, child) {
                                          return ValueListenableBuilder<
                                            RepeatMode
                                          >(
                                            valueListenable:
                                                audioService.repeatMode,
                                            builder: (context, repeatMode, child) {
                                              return ValueListenableBuilder<
                                                bool
                                              >(
                                                valueListenable:
                                                    audioService.isBuffering,
                                                builder: (context, isBuffering, child) {
                                                  final title =
                                                      currentTrack
                                                          ?.displayTitle ??
                                                      widget.song?['title']
                                                          as String? ??
                                                      l10n.noMusic;
                                                  final artist =
                                                      currentTrack
                                                          ?.displayArtist ??
                                                      widget.song?['artist']
                                                          as String? ??
                                                      '—';
                                                  final album =
                                                      currentTrack
                                                          ?.displayAlbum ??
                                                      '';
                                                  final genre =
                                                      currentTrack?.genre ?? '';
                                                  final qualityLabel =
                                                      currentTrack
                                                          ?.qualityLabel ??
                                                      '';

                                                  final posMs =
                                                      position.inMilliseconds;
                                                  final durMs =
                                                      duration.inMilliseconds;
                                                  final safeDur = durMs > 0
                                                      ? durMs
                                                      : 1;
                                                  final progress =
                                                      (posMs / safeDur)
                                                          .clamp(0.0, 1.0)
                                                          .toDouble();
                                                  final isFav =
                                                      currentTrack != null &&
                                                      PlayHistoryService()
                                                          .isFavorite(
                                                            currentTrack.id,
                                                          );

                                                  // Update drag progress when not dragging
                                                  if (!_isDragging) {
                                                    _dragProgress = progress;
                                                  }

                                                  // Update visualizer data
                                                  _updateVisualizerData();

                                                  return SingleChildScrollView(
                                                    physics:
                                                        const BouncingScrollPhysics(),
                                                    child: Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        // Audio-reactive visualizer core
                                                        SizedBox(
                                                          height:
                                                              MediaQuery.of(
                                                                context,
                                                              ).size.height *
                                                              0.42,
                                                          child:
                                                              _buildAudioReactiveVisualizer(
                                                                isPlaying,
                                                              ),
                                                        ),

                                                        // Enhanced track info with metadata
                                                        _buildFuturisticTrackInfo(
                                                          title,
                                                          artist,
                                                          album,
                                                          genre,
                                                          qualityLabel,
                                                          isFav,
                                                          currentTrack,
                                                        ),

                                                        // Interactive waveform progress bar
                                                        _buildWaveformProgressBar(
                                                          _dragProgress,
                                                          posMs,
                                                          durMs,
                                                        ),

                                                        // Enhanced controls with micro-interactions
                                                        _buildFuturisticControls(
                                                          isPlaying,
                                                          isShuffled,
                                                          repeatMode,
                                                        ),

                                                        // Smart features row
                                                        _buildSmartFeaturesRow(
                                                          l10n,
                                                          currentTrack,
                                                        ),

                                                        // AI recommendation preview
                                                        _buildAiRecommendationCard(
                                                          currentTrack,
                                                        ),

                                                        const SizedBox(
                                                          height: 40,
                                                        ),
                                                      ],
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Lyrics overlay
            if (_showLyrics) _buildKaraokeLyricsOverlay(),

            // Listening mode selector overlay
            if (_showListeningModes) _buildListeningModeSelector(),

            // Queue overlay
            if (_showQueue) _buildQueueOverlay(),

            // Smart contextual menu overlay - Synchronisé avec état lecture
            ValueListenableBuilder<bool>(
              valueListenable: audioService.isPlaying,
              builder: (context, isPlaying, child) {
                return _buildSmartMenuButton(isPlaying);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _updateVisualizerData() {
    // Update visualizer data from UnifiedAudioService
    final audioService = UnifiedAudioService.instance;
    final data = audioService.waveformData.value;

    // Update 12 frequency bands from 64-band waveform
    for (int i = 0; i < 12; i++) {
      final startIdx = (i * data.length / 12).floor();
      final endIdx = ((i + 1) * data.length / 12).floor();
      var sum = 0.0;
      for (int j = startIdx; j < endIdx && j < data.length; j++) {
        sum += data[j];
      }
      _frequencyBands[i] = sum / (endIdx - startIdx);
    }

    // Update spectrum bands
    for (int i = 0; i < _spectrumBands.length && i < data.length; i++) {
      _spectrumBands[i] = data[i];
    }

    // Update intensities
    _bassIntensity = audioService.bassIntensity.value;
    _beatPhase = audioService.beatPhase.value;
  }

  // Build futuristic header with glassmorphism
  Widget _buildFuturisticHeader(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back button with neumorphic effect
          _buildNeumorphicButton(
            onTap: () => Navigator.pop(context),
            icon: Icons.keyboard_arrow_down_rounded,
            size: 48,
          ),

          // Dynamic title with mood indicator
          Column(
            children: [
              Text(
                'NOW PLAYING',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: context.adaptiveMutedText,
                  letterSpacing: 3,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              // Context-aware subtitle
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _moodColors[0].withAlpha(60),
                      _moodColors[1].withAlpha(40),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _moodColors[0].withAlpha(100),
                    width: 1,
                  ),
                ),
                child: Text(
                  _getModeLabel(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: _moodColors[0],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          // Settings/more options with glassmorphism
          _buildGlassmorphicButton(
            onTap: () => _showAccessibilityOptions(),
            icon: Icons.more_vert_rounded,
            size: 48,
          ),
        ],
      ),
    );
  }

  String _getModeLabel() {
    switch (_currentMode) {
      case ListeningMode.focus:
        return 'Focus Mode';
      case ListeningMode.chill:
        return 'Chill Vibes';
      case ListeningMode.energy:
        return 'Energy Boost';
      case ListeningMode.sleep:
        return 'Sleep Mode';
      case ListeningMode.workout:
        return 'Workout Mode';
      case ListeningMode.commute:
        return 'Commute Mode';
      case ListeningMode.party:
        return 'Party Mode';
    }
  }

  // Neumorphic button with soft shadows
  Widget _buildNeumorphicButton({
    required VoidCallback onTap,
    required IconData icon,
    double size = 48,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A2A3E), Color(0xFF1E1E32)],
          ),
          borderRadius: BorderRadius.circular(size / 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(100),
              blurRadius: 10,
              offset: const Offset(4, 4),
            ),
            BoxShadow(
              color: Colors.white.withAlpha(10),
              blurRadius: 10,
              offset: const Offset(-4, -4),
            ),
          ],
        ),
        child: Icon(icon, color: context.adaptiveText, size: 24),
      ),
    );
  }

  // Glassmorphic button with blur effect
  Widget _buildGlassmorphicButton({
    required VoidCallback onTap,
    required IconData icon,
    double size = 48,
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withAlpha(isActive ? 40 : 20),
              Colors.white.withAlpha(isActive ? 20 : 10),
            ],
          ),
          borderRadius: BorderRadius.circular(size / 2),
          border: Border.all(
            color: isActive
                ? _moodColors[0].withAlpha(150)
                : Colors.white.withAlpha(30),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isActive
                  ? _moodColors[0].withAlpha(60)
                  : Colors.transparent,
              blurRadius: 15,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Icon(
          icon,
          color: isActive ? _moodColors[0] : context.adaptiveText,
          size: 24,
        ),
      ),
    );
  }

  // Audio-reactive circular visualizer
  Widget _buildAudioReactiveVisualizer(bool isPlaying) {
    return Center(
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _rotationController,
          _waveController,
          _glowPulseController,
        ]),
        builder: (context, _) {
          final t = _waveController.value;
          final pulseT = _glowPulseController.value;

          return Stack(
            alignment: Alignment.center,
            children: [
              // Outer glow ring with frequency reactivity
              if (!_motionReduced)
                Container(
                  width: 320 + (_bassIntensity * 20),
                  height: 320 + (_bassIntensity * 20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _moodColors[0].withAlpha(
                          (20 + _bassIntensity * 60 + pulseT * 20).round(),
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),

              // Frequency ring visualizer
              if (isPlaying && !_motionReduced)
                CustomPaint(
                  size: const Size(300, 300),
                  painter: _FrequencyRingPainter(
                    frequencyBands: _frequencyBands,
                    moodColors: _moodColors,
                    rotation: _rotationController.value * 2 * math.pi,
                  ),
                ),

              // Secondary reactive ring
              if (isPlaying && !_motionReduced)
                CustomPaint(
                  size: const Size(260, 260),
                  painter: _WaveformRingPainter(
                    animation: t,
                    bassIntensity: _bassIntensity,
                    moodColors: _moodColors,
                  ),
                ),

              // Glassmorphic disc container
              Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF2A2A3E).withAlpha(240),
                      const Color(0xFF1E1E32).withAlpha(240),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _moodColors[0].withAlpha(
                        (40 + _bassIntensity * 80).round(),
                      ),
                      blurRadius: 50 + (_bassIntensity * 30),
                      spreadRadius: 5 + (_bassIntensity * 10),
                    ),
                    BoxShadow(
                      color: Colors.black.withAlpha(150),
                      blurRadius: 30,
                      offset: const Offset(10, 10),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Transform.rotate(
                    angle: _rotationController.value * 2 * math.pi * 0.5,
                    child: _buildAlbumArtOrVisualizer(isPlaying),
                  ),
                ),
              ),

              // Center core with pulsing glow
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 60 + (_bassIntensity * 10),
                height: 60 + (_bassIntensity * 10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [_moodColors[0], _moodColors[1]],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _moodColors[0].withAlpha(
                        (100 + _bassIntensity * 100).round(),
                      ),
                      blurRadius: 30 + (_bassIntensity * 20),
                      spreadRadius: 5 + (_bassIntensity * 5),
                    ),
                  ],
                ),
                child: Icon(
                  isPlaying
                      ? Icons.graphic_eq_rounded
                      : Icons.music_note_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAlbumArtOrVisualizer(bool isPlaying) {
    // For now, show a dynamic visualizer instead of static album art
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: [_moodColors[1].withAlpha(100), const Color(0xFF1A1A2E)],
        ),
      ),
      child: CustomPaint(
        size: const Size(220, 220),
        painter: _InternalVisualizerPainter(
          frequencyBands: _frequencyBands,
          moodColors: _moodColors,
          isPlaying: isPlaying,
        ),
      ),
    );
  }

  // Futuristic track info display
  Widget _buildFuturisticTrackInfo(
    String title,
    String artist,
    String album,
    String genre,
    String qualityLabel,
    bool isFav,
    TrackEntity? currentTrack,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
      child: Column(
        children: [
          // Title with animated text
          Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontSize: 24,
              letterSpacing: 0.5,
              shadows: [
                Shadow(color: _moodColors[0].withAlpha(100), blurRadius: 20),
              ],
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 8),

          // Artist with accent color
          Text(
            artist,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: _moodColors[0],
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 12),

          // Metadata badges row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (album.isNotEmpty && album != 'Unknown Album')
                _buildMetadataBadge(album, Icons.album_outlined),
              if (genre.isNotEmpty) ...[
                const SizedBox(width: 8),
                _buildMetadataBadge(genre, Icons.music_note_outlined),
              ],
              if (qualityLabel.isNotEmpty) ...[
                const SizedBox(width: 8),
                _buildMetadataBadge(qualityLabel, Icons.high_quality_rounded),
              ],
            ],
          ),

          const SizedBox(height: 16),

          // Action buttons row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Like button with animation
              _buildAnimatedActionButton(
                icon: isFav
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                isActive: isFav,
                activeColor: const Color(0xFFFF6B9D),
                onTap: () async {
                  HapticService().tap();
                  if (currentTrack != null) {
                    await PlayHistoryService().toggleFavorite(currentTrack.id);
                    setState(() {});
                  }
                },
              ),

              const SizedBox(width: 20),

              // Lyrics button
              _buildAnimatedActionButton(
                icon: Icons.lyrics_rounded,
                isActive: _showLyrics,
                activeColor: _moodColors[0],
                onTap: () {
                  HapticService().tap();
                  setState(() => _showLyrics = !_showLyrics);
                },
              ),

              const SizedBox(width: 20),

              // Listening mode button
              _buildAnimatedActionButton(
                icon: Icons.spa_rounded,
                isActive: _showListeningModes,
                activeColor: _moodColors[1],
                onTap: () {
                  HapticService().tap();
                  setState(() => _showListeningModes = !_showListeningModes);
                },
              ),

              const SizedBox(width: 20),

              // Share button
              _buildAnimatedActionButton(
                icon: Icons.share_rounded,
                isActive: false,
                activeColor: _moodColors[0],
                onTap: () async {
                  HapticService().tap();
                  final track = UnifiedAudioService.instance.currentTrack.value;
                  if (track != null) {
                    await Share.share(
                      '\ud83c\udfb5 ${track.title} \u2014 ${track.artist}\n\nVia Mudoo',
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetadataBadge(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white.withAlpha(20), Colors.white.withAlpha(10)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(30), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: context.adaptiveText),
          const SizedBox(width: 4),
          Text(
            text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.adaptiveText,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedActionButton({
    required IconData icon,
    required bool isActive,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: isActive
              ? LinearGradient(
                  colors: [
                    activeColor.withAlpha(60),
                    activeColor.withAlpha(30),
                  ],
                )
              : null,
          color: isActive ? null : Colors.white.withAlpha(10),
          border: Border.all(
            color: isActive
                ? activeColor.withAlpha(150)
                : Colors.white.withAlpha(30),
            width: 1,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: activeColor.withAlpha(80),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ]
              : null,
        ),
        child: Icon(
          icon,
          color: isActive ? activeColor : context.adaptiveText,
          size: 22,
        ),
      ),
    );
  }

  // Interactive waveform progress bar
  Widget _buildWaveformProgressBar(double progress, int posMs, int durMs) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          // Waveform visualization
          GestureDetector(
            onHorizontalDragStart: (_) {
              setState(() => _isDragging = true);
              HapticService().tap();
            },
            onHorizontalDragUpdate: (details) {
              final box = context.findRenderObject() as RenderBox;
              final localPosition = box.globalToLocal(details.globalPosition);
              final width = box.size.width - 48;
              final newProgress = (localPosition.dx / width).clamp(0.0, 1.0);
              setState(() => _dragProgress = newProgress);
            },
            onHorizontalDragEnd: (_) {
              final seekMs = (_dragProgress * durMs).round();
              UnifiedAudioService.instance.seek(Duration(milliseconds: seekMs));
              setState(() => _isDragging = false);
              HapticService().tap();
            },
            onTapUp: (details) {
              final box = context.findRenderObject() as RenderBox;
              final localPosition = box.globalToLocal(details.globalPosition);
              final width = box.size.width - 48;
              final newProgress = (localPosition.dx / width).clamp(0.0, 1.0);
              final seekMs = (newProgress * durMs).round();
              UnifiedAudioService.instance.seek(Duration(milliseconds: seekMs));
              HapticService().tap();
            },
            child: Container(
              height: 60,
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: CustomPaint(
                size: const Size(double.infinity, 40),
                painter: _WaveformProgressPainter(
                  progress: progress,
                  waveformData: _waveformData,
                  moodColors: _moodColors,
                  isDragging: _isDragging,
                  bassIntensity: _bassIntensity,
                ),
              ),
            ),
          ),

          // Time indicators
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatDuration(posMs),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: context.adaptiveText,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _moodColors[0].withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '-${_formatDuration(durMs - posMs)}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: _moodColors[0],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Futuristic playback controls
  Widget _buildFuturisticControls(
    bool isPlaying,
    bool isShuffled,
    RepeatMode repeatMode,
  ) {
    final isRepeatOne = repeatMode == RepeatMode.one;
    final isRepeat = repeatMode == RepeatMode.all || isRepeatOne;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Shuffle button
          _buildControlButton(
            icon: Icons.shuffle_rounded,
            isActive: isShuffled,
            onTap: () {
              HapticService().tap();
              UnifiedAudioService.instance.toggleShuffle();
            },
          ),

          // Previous button (larger)
          _buildControlButton(
            icon: Icons.skip_previous_rounded,
            size: 32,
            onTap: () {
              HapticService().tap();
              UnifiedAudioService.instance.skipToPrevious();
            },
          ),

          // Play/Pause - Primary glowing button
          _buildPrimaryPlayButton(isPlaying),

          // Next button (larger)
          _buildControlButton(
            icon: Icons.skip_next_rounded,
            size: 32,
            onTap: () {
              HapticService().tap();
              UnifiedAudioService.instance.skipToNext();
            },
          ),

          // Repeat button
          _buildControlButton(
            icon: isRepeatOne ? Icons.repeat_one_rounded : Icons.repeat_rounded,
            isActive: isRepeat,
            onTap: () {
              HapticService().tap();
              UnifiedAudioService.instance.toggleRepeat();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    bool isActive = false,
    double size = 24,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: size == 32 ? 56 : 48,
        height: size == 32 ? 56 : 48,
        decoration: BoxDecoration(
          gradient: isActive
              ? LinearGradient(
                  colors: [
                    _moodColors[0].withAlpha(60),
                    _moodColors[0].withAlpha(30),
                  ],
                )
              : null,
          color: isActive ? null : Colors.white.withAlpha(15),
          shape: BoxShape.circle,
          border: Border.all(
            color: isActive
                ? _moodColors[0].withAlpha(150)
                : Colors.white.withAlpha(40),
            width: 1,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: _moodColors[0].withAlpha(60),
                    blurRadius: 20,
                    spreadRadius: 3,
                  ),
                ]
              : null,
        ),
        child: Icon(
          icon,
          color: isActive ? _moodColors[0] : context.adaptiveText,
          size: size,
        ),
      ),
    );
  }

  Widget _buildPrimaryPlayButton(bool isPlaying) {
    return GestureDetector(
      onTap: () {
        HapticService().action();
        UnifiedAudioService.instance.playPause();
      },
      child: AnimatedBuilder(
        animation: _glowPulseController,
        builder: (context, child) {
          return Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: [
                  _moodColors[0],
                  _moodColors[1],
                  _moodColors[2],
                  _moodColors[0],
                ],
                transform: GradientRotation(
                  _rotationController.value * 2 * math.pi,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: _moodColors[0].withAlpha(isPlaying ? 120 : 60),
                  blurRadius: isPlaying
                      ? 40 + (_glowPulseController.value * 15)
                      : 20,
                  spreadRadius: isPlaying ? 8 : 3,
                ),
                BoxShadow(
                  color: _moodColors[1].withAlpha(80),
                  blurRadius: 60,
                  spreadRadius: 10,
                ),
              ],
            ),
            child: Center(
              child: AnimatedIcon(
                icon: AnimatedIcons.play_pause,
                progress: _playController,
                color: Colors.white,
                size: 40,
              ),
            ),
          );
        },
      ),
    );
  }

  // Smart features row
  Widget _buildSmartFeaturesRow(
    AppLocalizations l10n,
    TrackEntity? currentTrack,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildSmartFeatureButton(
            icon: Icons.high_quality_rounded,
            label: _hqEnabled ? 'Hi-Res' : 'HQ',
            isActive: _hqEnabled,
            onTap: () {
              HapticService().tap();
              setState(() => _hqEnabled = !_hqEnabled);
              _showFeatureToast(
                _hqEnabled
                    ? 'Qualité haute résolution activée'
                    : 'Mode standard',
              );
            },
          ),
          _buildSmartFeatureButton(
            icon: Icons.spatial_audio_rounded,
            label: 'Spatial',
            isActive: _spatialAudioEnabled,
            onTap: () {
              HapticService().tap();
              setState(() => _spatialAudioEnabled = !_spatialAudioEnabled);
              _showFeatureToast(
                _spatialAudioEnabled ? 'Audio spatial activé' : 'Audio stéréo',
              );
            },
          ),
          _buildSmartFeatureButton(
            icon: Icons.cast_rounded,
            label: 'Cast',
            isActive: false,
            onTap: () {
              HapticService().tap();
              _showCastSheet();
            },
          ),
          _buildSmartFeatureButton(
            icon: Icons.queue_music_rounded,
            label: 'Queue',
            isActive: _showQueue,
            onTap: () {
              HapticService().tap();
              _updateQueueFromPlaylist();
              setState(() => _showQueue = !_showQueue);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSmartFeatureButton({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: isActive
                  ? LinearGradient(
                      colors: [
                        _moodColors[0].withAlpha(60),
                        _moodColors[0].withAlpha(30),
                      ],
                    )
                  : null,
              color: isActive ? null : Colors.white.withAlpha(10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isActive
                    ? _moodColors[0].withAlpha(150)
                    : Colors.white.withAlpha(30),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              color: isActive ? _moodColors[0] : context.adaptiveMutedText,
              size: 22,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isActive ? _moodColors[0] : context.adaptiveMutedText,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  void _showFeatureToast(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Theme.of(context).colorScheme.surface,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  // AI recommendation card
  Widget _buildAiRecommendationCard(TrackEntity? currentTrack) {
    if (currentTrack == null) return const SizedBox.shrink();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white.withAlpha(15), Colors.white.withAlpha(5)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _moodColors[0].withAlpha(80), width: 1),
        boxShadow: [
          BoxShadow(
            color: _moodColors[0].withAlpha(20),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 16, color: _moodColors[0]),
              const SizedBox(width: 6),
              Text(
                'AI Recommendation',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: _moodColors[0],
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: _moodColors.sublist(0, 2)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.music_note_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Up Next',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.adaptiveMutedText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Similar ${_detectedMood.name} tracks based on your taste',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withAlpha(200),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () {
                  HapticService().tap();
                  // Play next recommended
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _moodColors[0].withAlpha(80),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Karaoke-style lyrics overlay — animated, beat-synced, auto-scroll
  Widget _buildKaraokeLyricsOverlay() {
    final l10n = AppLocalizations.of(context);
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _showLyrics = false),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _moodColors[0].withAlpha(30),
                const Color(0xFF0D0D1A).withAlpha(252),
                const Color(0xFF0A0A16),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.lyrics_rounded,
                            color: _moodColors[0],
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.lyrics,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                      _buildGlassmorphicButton(
                        onTap: () => setState(() => _showLyrics = false),
                        icon: Icons.close_rounded,
                        size: 40,
                      ),
                    ],
                  ),
                ),

                // Karaoke lyrics content
                Expanded(
                  child: _lyricsText.isEmpty
                      ? _buildEmptyLyricsState()
                      : _buildAnimatedKaraokeContent(),
                ),

                // Progress hint bar
                if (_lyricsText.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                    child: ValueListenableBuilder<Duration>(
                      valueListenable: UnifiedAudioService.instance.position,
                      builder: (_, pos, __) {
                        return ValueListenableBuilder<Duration>(
                          valueListenable:
                              UnifiedAudioService.instance.duration,
                          builder: (_, dur, __) {
                            final progress = dur.inMilliseconds > 0
                                ? pos.inMilliseconds / dur.inMilliseconds
                                : 0.0;
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: progress.clamp(0.0, 1.0),
                                backgroundColor: Colors.white10,
                                valueColor: AlwaysStoppedAnimation(
                                  _moodColors[0],
                                ),
                                minHeight: 2,
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyLyricsState() {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 800),
            child: Icon(
              Icons.lyrics_outlined,
              size: 72,
              color: _moodColors[0].withAlpha(120),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            l10n.lyricsUnavailable,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.lyricsAddHint,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.white38),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedKaraokeContent() {
    final lines = _lyricsText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) return _buildEmptyLyricsState();

    return ValueListenableBuilder<Duration>(
      valueListenable: UnifiedAudioService.instance.position,
      builder: (_, pos, __) {
        return ValueListenableBuilder<Duration>(
          valueListenable: UnifiedAudioService.instance.duration,
          builder: (_, dur, __) {
            final progress = dur.inMilliseconds > 0
                ? pos.inMilliseconds / dur.inMilliseconds
                : 0.0;
            final activeIndex = (progress * lines.length).floor().clamp(
              0,
              lines.length - 1,
            );

            // Auto-scroll to active line
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (_lyricsScrollController.hasClients) {
                const lineHeight = 72.0;
                final targetOffset =
                    (activeIndex * lineHeight -
                            _lyricsScrollController.position.viewportDimension /
                                2 +
                            lineHeight / 2)
                        .clamp(
                          0.0,
                          _lyricsScrollController.position.maxScrollExtent,
                        );
                _lyricsScrollController.animateTo(
                  targetOffset,
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeInOutCubic,
                );
              }
            });

            return ListView.builder(
              controller: _lyricsScrollController,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              itemCount: lines.length,
              itemBuilder: (ctx, index) {
                final isActive = index == activeIndex;
                final isPast = index < activeIndex;
                final distance = (index - activeIndex).abs();
                final proximity = (1.0 - (distance / 5)).clamp(0.0, 1.0);

                // Beat pulse for active line
                final beatScale = isActive ? (1.0 + _beatPhase * 0.04) : 1.0;
                final beatGlow = isActive
                    ? (_bassIntensity * 0.6).clamp(0.0, 1.0)
                    : 0.0;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: EdgeInsets.symmetric(vertical: isActive ? 10 : 6),
                  child: Transform.scale(
                    scale: beatScale,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 300),
                      opacity: isActive
                          ? 1.0
                          : isPast
                          ? (0.3 + proximity * 0.25)
                          : (0.25 + proximity * 0.3),
                      child: Container(
                        padding: isActive
                            ? const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              )
                            : EdgeInsets.zero,
                        decoration: isActive
                            ? BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    _moodColors[0].withAlpha(
                                      (40 + beatGlow * 60).round(),
                                    ),
                                    _moodColors.length > 1
                                        ? _moodColors[1].withAlpha(
                                            (20 + beatGlow * 40).round(),
                                          )
                                        : _moodColors[0].withAlpha(20),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: _moodColors[0].withAlpha(
                                      (beatGlow * 80).round(),
                                    ),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ],
                              )
                            : null,
                        child: Text(
                          lines[index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isActive ? 22 : (16 + proximity * 2),
                            fontWeight: isActive
                                ? FontWeight.bold
                                : isPast
                                ? FontWeight.w400
                                : FontWeight.w300,
                            color: isActive
                                ? _moodColors[0]
                                : isPast
                                ? Colors.white38
                                : Colors.white54,
                            height: 1.4,
                            shadows: isActive
                                ? [
                                    Shadow(
                                      color: _moodColors[0].withAlpha(
                                        (beatGlow * 200).round(),
                                      ),
                                      blurRadius: 12,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // Listening mode selector overlay
  Widget _buildListeningModeSelector() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: GestureDetector(
        onTap: () {},
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF0D0D1A).withAlpha(0),
                const Color(0xFF0D0D1A),
                const Color(0xFF0D0D1A),
              ],
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Listening Mode',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _showListeningModes = false),
                      child: Icon(
                        Icons.close_rounded,
                        color: context.adaptiveMutedText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildModeOption(
                      ListeningMode.focus,
                      'Focus',
                      Icons.self_improvement_rounded,
                    ),
                    _buildModeOption(
                      ListeningMode.chill,
                      'Chill',
                      Icons.spa_rounded,
                    ),
                    _buildModeOption(
                      ListeningMode.energy,
                      'Energy',
                      Icons.bolt_rounded,
                    ),
                    _buildModeOption(
                      ListeningMode.sleep,
                      'Sleep',
                      Icons.bedtime_rounded,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeOption(ListeningMode mode, String label, IconData icon) {
    final isSelected = _currentMode == mode;
    Color modeColor;

    switch (mode) {
      case ListeningMode.focus:
        modeColor = const Color(0xFF00D1FF);
        break;
      case ListeningMode.chill:
        modeColor = const Color(0xFF00B894);
        break;
      case ListeningMode.energy:
        modeColor = const Color(0xFFFF6B6B);
        break;
      case ListeningMode.sleep:
        modeColor = const Color(0xFF6C5CE7);
        break;
      case ListeningMode.workout:
        modeColor = const Color(0xFFFF8E53);
        break;
      case ListeningMode.commute:
        modeColor = const Color(0xFFFFD93D);
        break;
      case ListeningMode.party:
        modeColor = const Color(0xFFFF6B9D);
        break;
    }

    return GestureDetector(
      onTap: () {
        HapticService().tap();
        setState(() {
          _currentMode = mode;
          _showListeningModes = false;
        });
        _showFeatureToast('$label mode activated');
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [modeColor.withAlpha(80), modeColor.withAlpha(40)],
                )
              : null,
          color: isSelected ? null : Colors.white.withAlpha(10),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? modeColor.withAlpha(200)
                : Colors.white.withAlpha(30),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? modeColor : context.adaptiveMutedText,
              size: 28,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: isSelected ? modeColor : context.adaptiveMutedText,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Queue overlay
  Widget _buildQueueOverlay() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _showQueue = false),
        child: Container(
          color: const Color(0xFF0D0D1A).withAlpha(240),
          child: SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Up Next',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      _buildGlassmorphicButton(
                        onTap: () => setState(() => _showQueue = false),
                        icon: Icons.close_rounded,
                        size: 40,
                      ),
                    ],
                  ),
                ),
                // Queue list
                Expanded(
                  child: _queue.isEmpty
                      ? _buildEmptyQueueState()
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: _queue.length,
                          onReorder: _reorderQueue,
                          itemBuilder: (context, index) {
                            final item = _queue[index];
                            return _buildQueueItem(item, index);
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyQueueState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.queue_music_outlined,
            size: 64,
            color: context.adaptiveMutedText.withAlpha(100),
          ),
          const SizedBox(height: 16),
          Text(
            'Queue is empty',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: context.adaptiveMutedText),
          ),
          const SizedBox(height: 8),
          Text(
            'Add songs to your playlist',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.adaptiveMutedText.withAlpha(150),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueItem(QueueItem item, int index) {
    final isPlaying = item.isPlaying;
    return Container(
      key: ValueKey(item.id),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        gradient: isPlaying
            ? LinearGradient(
                colors: [
                  _moodColors[0].withAlpha(40),
                  _moodColors[0].withAlpha(20),
                ],
              )
            : null,
        color: isPlaying ? null : Colors.white.withAlpha(10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPlaying
              ? _moodColors[0].withAlpha(100)
              : Colors.white.withAlpha(20),
          width: 1,
        ),
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: _moodColors.sublist(0, 2)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: isPlaying
              ? const Icon(
                  Icons.graphic_eq_rounded,
                  color: Colors.white,
                  size: 20,
                )
              : const Icon(
                  Icons.music_note_rounded,
                  color: Colors.white,
                  size: 20,
                ),
        ),
        title: Text(
          item.song.title,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Colors.white,
            fontWeight: isPlaying ? FontWeight.w600 : FontWeight.normal,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          item.song.artist,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.adaptiveMutedText),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: isPlaying
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _moodColors[0].withAlpha(60),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'PLAYING',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: _moodColors[0],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            : Icon(Icons.drag_handle_rounded, color: context.adaptiveMutedText),
      ),
    );
  }

  // Smart contextual menu button
  Widget _buildSmartMenuButton(bool isPlaying) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 80,
      right: 20,
      child: GestureDetector(
        onTap: () => _showSmartContextualMenu(isPlaying),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.white.withAlpha(30), Colors.white.withAlpha(10)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withAlpha(40), width: 1),
            boxShadow: [
              BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 10),
            ],
          ),
          child: const Icon(
            Icons.more_vert_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    );
  }

  void _showSmartContextualMenu(bool isPlaying) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A1A2E), Color(0xFF0D0D1A)],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),

              // Menu items
              _buildMenuItem(
                icon: Icons.edit_rounded,
                title: 'Edit Music Info',
                subtitle: 'Modify metadata, lyrics, and artwork',
                onTap: () {
                  Navigator.pop(context);
                  final currentTrack =
                      UnifiedAudioService.instance.currentTrack.value;
                  if (currentTrack != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditTrackScreen(
                          track: currentTrack.toSong(),
                          onSave: (updatedTrack) {
                            setState(() {});
                          },
                        ),
                      ),
                    );
                  }
                },
              ),
              _buildMenuItem(
                icon: Icons.playlist_add_rounded,
                title: 'Add to Playlist',
                subtitle: 'Save to your collection',
                onTap: () {
                  Navigator.pop(context);
                  final track = UnifiedAudioService.instance.currentTrack.value;
                  if (track != null) _showAddToPlaylistSheet(track);
                },
              ),
              _buildMenuItem(
                icon: Icons.timer_rounded,
                title: 'Sleep Timer',
                subtitle: _sleepTimer == SleepTimerOption.off
                    ? 'Stop playback after a set time'
                    : _getSleepTimerSubtitle(),
                onTap: () {
                  Navigator.pop(context);
                  _showSleepTimerPicker();
                },
              ),
              _buildMenuItem(
                icon: Icons.speed_rounded,
                title: 'Playback Speed',
                subtitle: 'Current: ${_playbackSpeed}x',
                onTap: () {
                  Navigator.pop(context);
                  _showPlaybackSpeedPicker();
                },
              ),
              _buildMenuItem(
                icon: Icons.accessibility_rounded,
                title: 'Accessibility',
                subtitle: _motionReduced
                    ? 'Motion reduced: ON'
                    : 'Motion reduced: OFF',
                onTap: () {
                  setState(() => _motionReduced = !_motionReduced);
                  Navigator.pop(context);
                  _showFeatureToast(
                    _motionReduced
                        ? 'Motion reduced mode enabled'
                        : 'Full animations restored',
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _moodColors[0].withAlpha(30),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _moodColors[0], size: 22),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: context.adaptiveMutedText),
      ),
      onTap: onTap,
    );
  }

  String _getSleepTimerSubtitle() {
    if (_sleepTimer == SleepTimerOption.endOfTrack) {
      return 'Until track ends';
    } else if (_sleepTimerSecondsRemaining != null) {
      final minutes = (_sleepTimerSecondsRemaining! / 60).ceil();
      return '$minutes min remaining';
    }
    return 'Active';
  }

  void _showSleepTimerPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A1A2E), Color(0xFF0D0D1A)],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Sleep Timer',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  _buildSleepTimerChip('Off', SleepTimerOption.off),
                  _buildSleepTimerChip('15 min', SleepTimerOption.minutes15),
                  _buildSleepTimerChip('30 min', SleepTimerOption.minutes30),
                  _buildSleepTimerChip('45 min', SleepTimerOption.minutes45),
                  _buildSleepTimerChip('60 min', SleepTimerOption.minutes60),
                  _buildSleepTimerChip(
                    'End of Track',
                    SleepTimerOption.endOfTrack,
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSleepTimerChip(String label, SleepTimerOption option) {
    final isSelected = _sleepTimer == option;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        Navigator.pop(context);
        _setSleepTimer(option);
      },
      selectedColor: _moodColors[0],
      backgroundColor: Colors.white.withAlpha(20),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : context.adaptiveMutedText,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  void _showPlaybackSpeedPicker() {
    final speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A1A2E), Color(0xFF0D0D1A)],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Playback Speed',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: speeds.map((speed) {
                  final isSelected = _playbackSpeed == speed;
                  return ChoiceChip(
                    label: Text('${speed}x'),
                    selected: isSelected,
                    onSelected: (_) {
                      Navigator.pop(context);
                      _setPlaybackSpeed(speed);
                    },
                    selectedColor: _moodColors[0],
                    backgroundColor: Colors.white.withAlpha(20),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : context.adaptiveMutedText,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddToPlaylistSheet(TrackEntity track) async {
    final playlists = await PlaylistService.loadAll();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        final accent = _moodColors[0];
        return DraggableScrollableSheet(
          initialChildSize: playlists.isEmpty ? 0.35 : 0.55,
          minChildSize: 0.25,
          maxChildSize: 0.85,
          expand: false,
          builder: (_, scrollCtrl) => Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1A1A2E), Color(0xFF0D0D1A)],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                // Handle + title
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(30),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Icon(
                            Icons.playlist_add_rounded,
                            color: accent,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Ajouter à une playlist',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(color: Colors.white12),
                    ],
                  ),
                ),
                // Scrollable list
                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.only(bottom: 16),
                    children: [
                      // «Nouvelle playlist» always first
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: accent.withAlpha(40),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.add_rounded,
                            color: accent,
                            size: 22,
                          ),
                        ),
                        title: Text(
                          'Nouvelle playlist',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: accent,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        onTap: () async {
                          Navigator.pop(sheetCtx);
                          await _createPlaylistAndAdd(track);
                        },
                      ),
                      if (playlists.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Divider(color: Colors.white12),
                        ),
                        ...playlists.map(
                          (pl) => ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.playlist_play_rounded,
                                color: Colors.white54,
                                size: 22,
                              ),
                            ),
                            title: Text(
                              pl.name,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(color: Colors.white),
                            ),
                            subtitle: Text(
                              '${pl.trackCount} titre${pl.trackCount != 1 ? "s" : ""}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.white54),
                            ),
                            onTap: () async {
                              Navigator.pop(sheetCtx);
                              await _addTrackToPlaylist(pl.id, track);
                              _showFeatureToast('Ajouté à "${pl.name}"');
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _createPlaylistAndAdd(TrackEntity track) async {
    if (!mounted) return;
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Nouvelle playlist',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Nom de la playlist',
            hintStyle: TextStyle(color: Colors.white.withAlpha(100)),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: _moodColors[0]),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: _moodColors[0], width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text(
              'Annuler',
              style: TextStyle(color: Colors.white54),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dCtx, ctrl.text.trim()),
            child: Text('Créer', style: TextStyle(color: _moodColors[0])),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name != null && name.isNotEmpty) {
      final playlist = await PlaylistService.create(name);
      await _addTrackToPlaylist(playlist.id, track);
      _showFeatureToast('Ajouté à "$name"');
    }
  }

  Future<void> _addTrackToPlaylist(String playlistId, TrackEntity track) async {
    final audioTrack = AudioTrack(
      id: track.id,
      path: track.path,
      title: track.title,
      artist: track.artist,
      album: track.album,
      durationMs: track.duration.inMilliseconds,
      genre: track.genre,
      year: track.year,
      bitrate: track.bitrate,
      fileSize: track.fileSize,
    );
    await PlaylistService.addTrack(playlistId, audioTrack);
  }

  void _showCastSheet() {
    final track = UnifiedAudioService.instance.currentTrack.value;
    final accent = _moodColors[0];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A1A2E), Color(0xFF0D0D1A)],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Icon(Icons.cast_rounded, color: accent, size: 22),
                    const SizedBox(width: 10),
                    Text(
                      'Diffuser sur un appareil',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (track != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    '${track.title} — ${track.artist}',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.white38),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Divider(color: Colors.white12),
              ),
              // Bluetooth option
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accent.withAlpha(40),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.bluetooth_rounded, color: accent, size: 22),
                ),
                title: Text(
                  'Audio Bluetooth',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  'Connecter un casque ou une enceinte',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.white38),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showFeatureToast('Bluetooth — disponible dans Paramètres');
                },
              ),
              // Share option
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.share_rounded,
                    color: Colors.white54,
                    size: 22,
                  ),
                ),
                title: Text(
                  'Partager le morceau',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  'Envoyer à une autre application',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.white38),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  if (track != null) {
                    Share.share(
                      '🎵 ${track.title} — ${track.artist}\n\nÉcoutez sur Mudoo',
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showAccessibilityOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A1A2E), Color(0xFF0D0D1A)],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              SwitchListTile(
                title: Text(
                  'Reduce Motion',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: Colors.white),
                ),
                subtitle: Text(
                  'Minimize animations for accessibility',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.adaptiveMutedText,
                  ),
                ),
                value: _motionReduced,
                activeColor: _moodColors[0],
                onChanged: (value) async {
                  setState(() => _motionReduced = value);
                  final nav = Navigator.of(context);
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('mudoo_motion_reduced', value);
                  if (mounted) nav.pop();
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// Particle field background painter
class _ParticleFieldPainter extends CustomPainter {
  final double animation;
  final MusicMood mood;
  final bool isPlaying;

  _ParticleFieldPainter({
    required this.animation,
    required this.mood,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withAlpha(isPlaying ? 30 : 15)
      ..style = PaintingStyle.fill;

    // Draw floating particles
    for (int i = 0; i < 20; i++) {
      final x = (i * 37 + animation * 50) % size.width;
      final y = (i * 53 + animation * 30) % size.height;
      final radius = 1.0 + (i % 3);
      final alpha = (20 + (i % 20)).toInt();

      paint.color = Colors.white.withAlpha(isPlaying ? alpha : alpha ~/ 2);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticleFieldPainter oldDelegate) =>
      oldDelegate.animation != animation || oldDelegate.isPlaying != isPlaying;
}

// Frequency ring visualizer
class _FrequencyRingPainter extends CustomPainter {
  final List<double> frequencyBands;
  final List<Color> moodColors;
  final double rotation;

  _FrequencyRingPainter({
    required this.frequencyBands,
    required this.moodColors,
    required this.rotation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const baseRadius = 140.0;

    for (int i = 0; i < frequencyBands.length; i++) {
      final angle = (2 * math.pi * i / frequencyBands.length) + rotation;
      final bandHeight = frequencyBands[i] * 40;
      final colorIndex = i % moodColors.length;

      final paint = Paint()
        ..color = moodColors[colorIndex].withAlpha(
          (100 + frequencyBands[i] * 100).toInt(),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;

      final startPoint = Offset(
        center.dx + (baseRadius) * math.cos(angle),
        center.dy + (baseRadius) * math.sin(angle),
      );

      final endPoint = Offset(
        center.dx + (baseRadius + bandHeight) * math.cos(angle),
        center.dy + (baseRadius + bandHeight) * math.sin(angle),
      );

      canvas.drawLine(startPoint, endPoint, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FrequencyRingPainter oldDelegate) => true;
}

// Waveform ring painter
class _WaveformRingPainter extends CustomPainter {
  final double animation;
  final double bassIntensity;
  final List<Color> moodColors;

  _WaveformRingPainter({
    required this.animation,
    required this.bassIntensity,
    required this.moodColors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const baseRadius = 120.0;
    const numPoints = 60;

    final path = Path();

    for (int i = 0; i <= numPoints; i++) {
      final angle = 2 * math.pi * i / numPoints - math.pi / 2;
      final wave = math.sin(angle * 3 + animation * 2 * math.pi);
      final radius = baseRadius + wave * 10 * (1 + bassIntensity);

      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    path.close();

    final paint = Paint()
      ..shader =
          SweepGradient(
            colors: moodColors,
            transform: GradientRotation(animation * 2 * math.pi),
          ).createShader(
            Rect.fromCenter(
              center: center,
              width: size.width,
              height: size.height,
            ),
          )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WaveformRingPainter oldDelegate) => true;
}

// Internal visualizer painter for the disc
class _InternalVisualizerPainter extends CustomPainter {
  final List<double> frequencyBands;
  final List<Color> moodColors;
  final bool isPlaying;

  _InternalVisualizerPainter({
    required this.frequencyBands,
    required this.moodColors,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const barCount = 8;
    final maxRadius = size.width / 2 - 20;

    for (int i = 0; i < barCount; i++) {
      final angle = 2 * math.pi * i / barCount - math.pi / 2;
      final bandIndex = i % frequencyBands.length;
      final barHeight = frequencyBands[bandIndex] * maxRadius * 0.6;
      final colorIndex = i % moodColors.length;

      final paint = Paint()
        ..color = moodColors[colorIndex].withAlpha(isPlaying ? 150 : 80)
        ..style = PaintingStyle.fill;

      const startRadius = 40.0;
      final endRadius = startRadius + barHeight;

      final startX = center.dx + startRadius * math.cos(angle);
      final startY = center.dy + startRadius * math.sin(angle);
      final endX = center.dx + endRadius * math.cos(angle);
      final endY = center.dy + endRadius * math.sin(angle);

      canvas.drawLine(
        Offset(startX, startY),
        Offset(endX, endY),
        paint
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _InternalVisualizerPainter oldDelegate) => true;
}

// Waveform progress bar painter
class _WaveformProgressPainter extends CustomPainter {
  final double progress;
  final List<double> waveformData;
  final List<Color> moodColors;
  final bool isDragging;
  final double bassIntensity;

  _WaveformProgressPainter({
    required this.progress,
    required this.waveformData,
    required this.moodColors,
    required this.isDragging,
    required this.bassIntensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final barWidth = size.width / waveformData.length;
    final maxBarHeight = size.height * 0.8;

    for (int i = 0; i < waveformData.length; i++) {
      final barProgress = i / waveformData.length;
      final isPlayed = barProgress <= progress;
      final baseHeight = waveformData[i] * maxBarHeight;
      final animatedHeight = isDragging
          ? baseHeight
          : baseHeight * (1 + (isPlayed ? bassIntensity * 0.3 : 0));

      final x = i * barWidth + barWidth / 2;
      final barHeight = animatedHeight.clamp(4.0, maxBarHeight);

      final paint = Paint()
        ..color = isPlayed
            ? moodColors[0].withAlpha(200)
            : Colors.white.withAlpha(60)
        ..style = PaintingStyle.fill;

      // Rounded bar
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, size.height / 2),
          width: barWidth * 0.6,
          height: barHeight,
        ),
        const Radius.circular(4),
      );

      canvas.drawRRect(rect, paint);
    }

    // Progress indicator dot
    final progressX = progress * size.width;
    final indicatorPaint = Paint()
      ..color = moodColors[0]
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(progressX, size.height / 2),
      isDragging ? 10 : 6,
      indicatorPaint,
    );

    // Glow effect around indicator
    if (isDragging) {
      canvas.drawCircle(
        Offset(progressX, size.height / 2),
        20,
        Paint()
          ..color = moodColors[0].withAlpha(60)
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformProgressPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isDragging != isDragging ||
      oldDelegate.bassIntensity != bassIntensity;
}
