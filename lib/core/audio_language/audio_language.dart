// cspell:disable
/// ============================================
/// AUDIO LANGUAGE INTELLIGENCE PIPELINE (ALIP)
/// ============================================
/// 
/// Barrel export for the audio language detection system.
/// 
/// Architecture:
/// - AudioAnalyzer: Extract MFCC, spectrogram features
/// - LanguageDetector: TFLite model inference
/// - ConfidenceEngine: Score and validate results
/// - LanguageRepository: Database operations
/// - LanguageCacheService: Local result caching
///
/// Usage:
///   final detector = LanguageDetector();
///   await detector.initialize();
///   final result = await detector.detectLanguage(audioPath);
///
/// Supported languages: ht (Kreyòl), en, fr, es, other
///
/// ============================================

library audio_language;

export 'audio_analyzer.dart';
export 'language_detector.dart';
export 'confidence_engine.dart';
export 'language_repository.dart';
export 'language_cache_service.dart';
