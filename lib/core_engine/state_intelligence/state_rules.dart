import 'state_model.dart';

/// Defines adaptive rules that map user states to workflow configurations.
/// This is the heart of Mudoo's adaptive behavior system.
class StateRules {
  /// Get the list of workflows that should be active for a given state
  List<String> workflowsFor(UserState state) {
    switch (state) {
      case UserState.workout:
        return [
          'boost_shuffle',
          'high_energy_playlist',
          'auto_skip_silence',
          'cache_next_tracks',
        ];

      case UserState.nightMode:
        return [
          'reduce_animation',
          'low_battery_mode',
          'calm_playlist_preference',
          'reduce_notifications',
          'gentle_volume_curve',
        ];

      case UserState.deepListening:
        return [
          'preserve_audio_quality',
          'minimal_ui_interruptions',
          'crossfade_seamless',
          'disable_autoplay',
        ];

      case UserState.focusMode:
        return [
          'instrumental_preference',
          'no_lyrics_display',
          'continuous_playback',
          'block_notifications',
        ];

      case UserState.morningActive:
        return [
          'energetic_playlist',
          'news_briefing',
          'gradual_volume_increase',
          'quick_shuffle',
        ];

      case UserState.discoveryMode:
        return [
          'recommendation_boost',
          'genre_variety',
          'preview_new_tracks',
          'smart_shuffle',
        ];

      case UserState.favoriteLoop:
        return [
          'repeat_mode_optimize',
          'local_cache_priority',
          'quick_replay_controls',
        ];

      case UserState.commuteMode:
        return [
          'offline_cache_priority',
          'auto_resume_on_connect',
          'voice_control_ready',
          'car_mode_ui',
        ];

      case UserState.casualListening:
        return [
          'standard_playback',
          'balanced_recommendations',
          'normal_ui_responsiveness',
        ];

      case UserState.idle:
        return [
          'minimal_background_activity',
          'prepare_recommendations',
          'sync_library_metadata',
        ];
    }
  }

  /// Get resource priority configuration for a state
  ResourcePriority resourcePriorityFor(UserState state) {
    switch (state) {
      case UserState.workout:
        return ResourcePriority.high; // Keep high performance
      case UserState.deepListening:
      case UserState.focusMode:
        return ResourcePriority.high; // Audio quality priority
      case UserState.nightMode:
        return ResourcePriority.low; // Battery saving
      case UserState.idle:
        return ResourcePriority.minimal; // Minimal resources
      default:
        return ResourcePriority.normal;
    }
  }

  /// Get UI configuration adjustments for a state
  UIConfiguration uiConfigFor(UserState state) {
    switch (state) {
      case UserState.nightMode:
        return UIConfiguration(
          reduceAnimations: true,
          dimmedBrightness: true,
          minimalVisualizations: true,
        );
      case UserState.focusMode:
        return UIConfiguration(
          reduceAnimations: true,
          showMinimalControls: true,
          hideNotifications: true,
        );
      case UserState.workout:
        return UIConfiguration(
          largeControls: true,
          highContrast: true,
          gestureOptimized: true,
        );
      default:
        return UIConfiguration();
    }
  }

  /// Check if a workflow is allowed in a given state
  bool isWorkflowAllowed(String workflow, UserState state) {
    final allowed = workflowsFor(state);
    return allowed.contains(workflow);
  }

  /// Get alternative workflow suggestion
  String? getAlternative(String workflow, UserState state) {
    if (isWorkflowAllowed(workflow, state)) return null;

    // Return first allowed workflow as alternative
    final allowed = workflowsFor(state);
    return allowed.isNotEmpty ? allowed.first : null;
  }
}

/// Resource priority levels for adaptive CPU/battery management
enum ResourcePriority {
  minimal,  // Absolute minimal resources
  low,      // Reduced background activity
  normal,   // Standard resource usage
  high,     // Prioritize performance
}

/// UI configuration adjustments
class UIConfiguration {
  final bool reduceAnimations;
  final bool dimmedBrightness;
  final bool minimalVisualizations;
  final bool showMinimalControls;
  final bool hideNotifications;
  final bool largeControls;
  final bool highContrast;
  final bool gestureOptimized;

  UIConfiguration({
    this.reduceAnimations = false,
    this.dimmedBrightness = false,
    this.minimalVisualizations = false,
    this.showMinimalControls = false,
    this.hideNotifications = false,
    this.largeControls = false,
    this.highContrast = false,
    this.gestureOptimized = false,
  });
}
