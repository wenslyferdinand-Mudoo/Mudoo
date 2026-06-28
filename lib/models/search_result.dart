import 'audio_track.dart';
import 'playlist_model.dart';

/// Grouped search results for unified search across all data types.
class SearchResults {
  final List<AudioTrack> songs;
  final List<String> artists;
  final List<String> albums;
  final List<String> genres;
  final List<Playlist> playlists;

  const SearchResults({
    this.songs = const [],
    this.artists = const [],
    this.albums = const [],
    this.genres = const [],
    this.playlists = const [],
  });

  bool get isEmpty =>
      songs.isEmpty &&
      artists.isEmpty &&
      albums.isEmpty &&
      genres.isEmpty &&
      playlists.isEmpty;

  int get totalCount =>
      songs.length + artists.length + albums.length + genres.length + playlists.length;

  static const empty = SearchResults();
}
