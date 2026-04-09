// cspell:disable
import 'dart:math' as math;
import 'audio_analyzer.dart';

/// ============================================================
/// CONFIDENCE ENGINE — Language Detection Scoring
/// ============================================================
/// Validates and scores language detection results from the model.
/// Applies multiple confidence factors:
/// - Model probability threshold (default: 0.65)
/// - Audio quality metrics (SNR, voice clarity)
/// - Multi-segment consistency voting
/// ============================================================

class ConfidenceEngine {
  static ConfidenceEngine? _instance;
  factory ConfidenceEngine() => _instance ??= ConfidenceEngine._();
  ConfidenceEngine._();

  /// Minimum confidence threshold for accepting detection
  static const double minConfidenceThreshold = 0.65;
  
  /// High confidence threshold for "certain" results
  static const double highConfidenceThreshold = 0.85;
  
  /// Minimum probability difference between top 2 languages
  static const double minProbabilityGap = 0.15;

  /// Score detection result from model probabilities
  /// Returns map with 'language', 'confidence', 'isConfident'
  Map<String, dynamic> score(
    Map<String, double> probabilities, {
    AudioFeatures? features,
  }) {
    // Sort by probability
    final sorted = probabilities.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    if (sorted.isEmpty) {
      return {
        'language': 'unknown',
        'confidence': 0.0,
        'isConfident': false,
      };
    }
    
    final topLanguage = sorted.first.key;
    final topProb = sorted.first.value;
    final secondProb = sorted.length > 1 ? sorted[1].value : 0.0;
    
    // Calculate confidence score (0.0 - 1.0)
    var confidence = topProb;
    
    // Adjust based on probability gap
    final gap = topProb - secondProb;
    if (gap < minProbabilityGap) {
      // Low gap reduces confidence
      confidence *= (gap / minProbabilityGap);
    } else {
      // High gap boosts confidence slightly
      confidence = math.min(1.0, confidence * 1.05);
    }
    
    // Adjust based on audio quality if features available
    if (features != null) {
      final qualityScore = _calculateAudioQuality(features);
      confidence *= qualityScore;
    }
    
    // Determine if result is confident enough
    final isConfident = confidence >= minConfidenceThreshold && topProb >= 0.5;
    
    return {
      'language': isConfident ? topLanguage : 'unknown',
      'confidence': confidence,
      'isConfident': isConfident,
    };
  }

  /// Multi-segment voting for improved accuracy
  /// Analyzes multiple parts of audio and votes on final language
  Map<String, dynamic> vote(List<Map<String, double>> segmentProbabilities) {
    if (segmentProbabilities.isEmpty) {
      return {
        'language': 'unknown',
        'confidence': 0.0,
        'isConfident': false,
      };
    }
    
    // Accumulate weighted votes
    final votes = <String, double>{};
    for (final probs in segmentProbabilities) {
      final sorted = probs.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      
      if (sorted.isNotEmpty) {
        final topLang = sorted.first.key;
        final topProb = sorted.first.value;
        votes[topLang] = (votes[topLang] ?? 0.0) + topProb;
      }
    }
    
    // Find winner
    final winner = votes.entries.reduce((a, b) => a.value > b.value ? a : b);
    final totalVotes = votes.values.reduce((a, b) => a + b);
    final confidence = winner.value / totalVotes;
    
    final isConfident = confidence >= minConfidenceThreshold;
    
    return {
      'language': isConfident ? winner.key : 'unknown',
      'confidence': confidence,
      'isConfident': isConfident,
    };
  }

  /// Calculate audio quality score (0.0 - 1.0)
  double _calculateAudioQuality(AudioFeatures features) {
    var score = 1.0;
    
    // Check energy profile for silence/gaps
    if (features.energyProfile.isNotEmpty) {
      final avgEnergy = features.energyProfile.reduce((a, b) => a + b) / 
                        features.energyProfile.length;
      final energyVariance = _calculateVariance(features.energyProfile, avgEnergy);
      
      // Low energy indicates silence or noise
      if (avgEnergy < 0.01) {
        score *= 0.3;
      } else if (avgEnergy < 0.05) {
        score *= 0.6;
      }
      
      // High variance indicates speech (good)
      if (energyVariance > 0.1) {
        score *= 1.1; // Boost for clear speech patterns
      }
    }
    
    // Check duration (too short = unreliable)
    if (features.durationSeconds < 3.0) {
      score *= 0.7;
    } else if (features.durationSeconds < 5.0) {
      score *= 0.85;
    }
    
    // Check MFCC quality
    if (features.mfccFrames.isEmpty) {
      score *= 0.1;
    } else if (features.mfccFrames.length < 10) {
      score *= 0.5;
    }
    
    return math.min(1.0, score);
  }

  double _calculateVariance(List<double> values, double mean) {
    if (values.isEmpty) return 0.0;
    final squaredDiffs = values.map((v) => (v - mean) * (v - mean));
    return squaredDiffs.reduce((a, b) => a + b) / values.length;
  }

  /// Get confidence level label for UI display
  static String getConfidenceLabel(double confidence) {
    if (confidence >= highConfidenceThreshold) return 'high';
    if (confidence >= minConfidenceThreshold) return 'medium';
    if (confidence >= 0.4) return 'low';
    return 'unknown';
  }

  /// Get color for confidence level
  static int getConfidenceColor(double confidence) {
    if (confidence >= highConfidenceThreshold) return 0xFF00E676; // Green
    if (confidence >= minConfidenceThreshold) return 0xFFFFB74D; // Orange
    if (confidence >= 0.4) return 0xFFFF8A65; // Light red
    return 0xFFB0BEC5; // Grey
  }
}
