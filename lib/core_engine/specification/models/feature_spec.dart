/// A feature specification — defines connectivity and processing requirements.
class FeatureSpec {
  final String name;
  final bool requiresInternet;
  final bool localProcessing;
  final bool enabled;

  const FeatureSpec({
    required this.name,
    required this.requiresInternet,
    required this.localProcessing,
    this.enabled = true,
  });

  @override
  String toString() =>
      '$name [internet=$requiresInternet, local=$localProcessing]';
}

/// Official Mudoo feature specification catalog — all features must be offline-first.
class MudooFeatureSpecs {
  static const musicPlayback = FeatureSpec(
    name: 'Music Playback',
    requiresInternet: false,
    localProcessing: true,
  );
  static const libraryScan = FeatureSpec(
    name: 'Library Scan',
    requiresInternet: false,
    localProcessing: true,
  );
  static const aiPlaylist = FeatureSpec(
    name: 'AI Playlist',
    requiresInternet: false,
    localProcessing: true,
  );
  static const analytics = FeatureSpec(
    name: 'Analytics',
    requiresInternet: false,
    localProcessing: true,
  );
  static const musicDnaAnalysis = FeatureSpec(
    name: 'Music DNA Analysis',
    requiresInternet: false,
    localProcessing: true,
  );
  static const moodDetection = FeatureSpec(
    name: 'Mood Detection',
    requiresInternet: false,
    localProcessing: true,
  );
  static const listeningPrediction = FeatureSpec(
    name: 'Listening Prediction',
    requiresInternet: false,
    localProcessing: true,
  );
  static const selfOptimization = FeatureSpec(
    name: 'Self Optimization',
    requiresInternet: false,
    localProcessing: true,
  );

  static const all = [
    musicPlayback,
    libraryScan,
    aiPlaylist,
    analytics,
    musicDnaAnalysis,
    moodDetection,
    listeningPrediction,
    selfOptimization,
  ];
}
