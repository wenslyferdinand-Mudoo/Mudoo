import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/media_library/services/track_service.dart';

/// Provider for the TrackService instance.
final trackServiceProvider = Provider<TrackService>((ref) {
  return TrackService();
});
