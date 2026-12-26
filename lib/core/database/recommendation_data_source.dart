// cspell:disable
import 'package:sqflite/sqflite.dart';

/// =====================================================
/// RECOMMENDATION DATA SOURCE
/// Minimal read contract consumed by RecommendationEngine.
///
/// Production implementation: MudooDatabase.
/// Test implementation: in-memory fake (no SQLite required).
/// =====================================================
abstract class RecommendationDataSource {
  /// Raw database handle used for heuristic aggregate queries.
  Future<Database> get database;

  /// Fetch a single track row by its string id.
  Future<Map<String, dynamic>?> getTrack(String id);

  /// Fetch track rows with optional ordering and paging.
  Future<List<Map<String, dynamic>>> getAllTracks({
    String? orderBy,
    int? limit,
    int? offset,
  });
}
