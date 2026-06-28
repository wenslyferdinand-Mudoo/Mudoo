import '../repositories/track_repository.dart';
import '../../../models/audio_track.dart';

/// Service for managing tracks, bridging the Provider and Repository layers.
class TrackService {
  final TrackRepository _repo;

  TrackService({TrackRepository? repo}) : _repo = repo ?? TrackRepository();

  Future<AudioTrack?> getTrackById(String id) => _repo.getById(id);

  Future<List<AudioTrack>> getAllTracks() => _repo.getAll();

  Future<List<AudioTrack>> searchTracks(String query) => _repo.search(query);

  Future<void> saveTracks(List<AudioTrack> tracks) => _repo.insertBatch(tracks);

  Future<int> updateTrack(AudioTrack track) => _repo.update(track);

  // Smart query access
  Future<List<AudioTrack>> getMostPlayed() => _repo.getMostPlayed();
  Future<List<AudioTrack>> getRecentlyPlayed() => _repo.getRecentlyPlayed();
  Future<List<AudioTrack>> getRecentlyAdded() => _repo.getRecentlyAdded();
  Future<List<AudioTrack>> getFavorites() => _repo.getFavorites();
}
