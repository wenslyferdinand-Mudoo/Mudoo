// cspell:disable

enum GemmaCapabilityLevel { none, light, gemmaE2B, gemmaE4B }

enum GemmaBenchmarkResult { fast, ok, slow, unsupported }

enum GemmaModelType {
  e2b(fileName: 'gemma-2b-it-q4_k_m.task'),
  e4b(fileName: 'gemma-4b-it-q4_k_m.task');

  const GemmaModelType({required this.fileName});
  final String fileName;

  String get channelKey => name; // 'e2b' / 'e4b'
}

class GemmaCompatibilityReport {
  final GemmaCapabilityLevel level;
  final String? recommendedModel;
  final String? warning;
  final GemmaBenchmarkResult benchmarkResult;
  final double ramTotalGb;
  final double ramAvailableGb;
  final double freeStorageGb;
  final int cpuCores;
  final String cpuAbi;
  final int androidVersion;

  const GemmaCompatibilityReport({
    required this.level,
    required this.recommendedModel,
    required this.warning,
    required this.benchmarkResult,
    required this.ramTotalGb,
    required this.ramAvailableGb,
    required this.freeStorageGb,
    required this.cpuCores,
    required this.cpuAbi,
    required this.androidVersion,
  });

  bool get canDownload => freeStorageGb >= 2.0 && level != GemmaCapabilityLevel.none;
  bool get canInfer => level != GemmaCapabilityLevel.none;

  factory GemmaCompatibilityReport.fromMap(Map<Object?, Object?> map) {
    return GemmaCompatibilityReport(
      level: _parseLevel(map['level'] as String?),
      recommendedModel: map['recommendedModel'] as String?,
      warning: map['warning'] as String?,
      benchmarkResult: _parseBenchmark(map['benchmarkResult'] as String?),
      ramTotalGb: (map['ramTotalGb'] as num?)?.toDouble() ?? 0.0,
      ramAvailableGb: (map['ramAvailableGb'] as num?)?.toDouble() ?? 0.0,
      freeStorageGb: (map['freeStorageGb'] as num?)?.toDouble() ?? 0.0,
      cpuCores: (map['cpuCores'] as int?) ?? 0,
      cpuAbi: map['cpuAbi'] as String? ?? 'unknown',
      androidVersion: (map['androidVersion'] as int?) ?? 0,
    );
  }

  static GemmaCapabilityLevel _parseLevel(String? raw) => switch (raw) {
    'LIGHT' => GemmaCapabilityLevel.light,
    'GEMMA_E2B' => GemmaCapabilityLevel.gemmaE2B,
    'GEMMA_E4B' => GemmaCapabilityLevel.gemmaE4B,
    _ => GemmaCapabilityLevel.none,
  };

  static GemmaBenchmarkResult _parseBenchmark(String? raw) => switch (raw) {
    'FAST' => GemmaBenchmarkResult.fast,
    'OK' => GemmaBenchmarkResult.ok,
    'SLOW' => GemmaBenchmarkResult.slow,
    _ => GemmaBenchmarkResult.unsupported,
  };
}

class GemmaDownloadProgress {
  final String modelFileName;
  final int bytesDownloaded;
  final int totalBytes;
  final int percent;
  final bool isComplete;
  final String? error;

  const GemmaDownloadProgress({
    required this.modelFileName,
    required this.bytesDownloaded,
    required this.totalBytes,
    required this.percent,
    required this.isComplete,
    required this.error,
  });

  factory GemmaDownloadProgress.fromMap(Map<Object?, Object?> map) {
    return GemmaDownloadProgress(
      modelFileName: map['model'] as String? ?? '',
      bytesDownloaded: (map['bytesDownloaded'] as int?) ?? 0,
      totalBytes: (map['totalBytes'] as int?) ?? 0,
      percent: (map['percent'] as int?) ?? 0,
      isComplete: map['isComplete'] as bool? ?? false,
      error: map['error'] as String?,
    );
  }
}

class GemmaAction {
  final String action;
  final Map<String, String> params;

  const GemmaAction({required this.action, required this.params});

  factory GemmaAction.fromMap(Map<Object?, Object?> map) {
    final rawParams = map['params'] as Map<Object?, Object?>?;
    return GemmaAction(
      action: map['action'] as String? ?? '',
      params: rawParams?.map(
            (k, v) => MapEntry(k.toString(), v.toString()),
          ) ??
          {},
    );
  }
}

class GemmaInferenceResult {
  final String text;
  final GemmaAction? action;
  final int latencyMs;

  const GemmaInferenceResult({
    required this.text,
    required this.action,
    required this.latencyMs,
  });

  factory GemmaInferenceResult.fromMap(Map<Object?, Object?> map) {
    final actionMap = map['action'] as Map<Object?, Object?>?;
    return GemmaInferenceResult(
      text: map['text'] as String? ?? '',
      action: actionMap != null ? GemmaAction.fromMap(actionMap) : null,
      latencyMs: (map['latencyMs'] as int?) ?? 0,
    );
  }

  bool get isFast => latencyMs < 3000;
}

class GemmaStorageInfo {
  final String modelsDir;
  final int totalUsedBytes;
  final Map<String, bool> modelPresence;

  const GemmaStorageInfo({
    required this.modelsDir,
    required this.totalUsedBytes,
    required this.modelPresence,
  });

  factory GemmaStorageInfo.fromMap(Map<Object?, Object?> map) {
    final models = map['models'] as Map<Object?, Object?>?;
    final presence = <String, bool>{};
    models?.forEach((k, v) {
      final entry = v as Map<Object?, Object?>?;
      presence[k.toString()] = entry?['present'] as bool? ?? false;
    });
    return GemmaStorageInfo(
      modelsDir: map['modelsDir'] as String? ?? '',
      totalUsedBytes: (map['totalUsedBytes'] as int?) ?? 0,
      modelPresence: presence,
    );
  }
}
