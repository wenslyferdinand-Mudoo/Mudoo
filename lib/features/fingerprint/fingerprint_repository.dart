import '../../core_engine/storage/sqlite_helper.dart';
import 'audio_fingerprint.dart';

/// CRUD for audio fingerprints and recognition queue.
class FingerprintRepository {
  final SQLiteHelper _db;

  FingerprintRepository({SQLiteHelper? db}) : _db = db ?? SQLiteHelper();

  // ── Fingerprints ───────────────────────────────────────────

  /// Store a new fingerprint. Returns the new row ID.
  Future<int> saveFingerprint(AudioFingerprint fp) =>
      _db.insert('audio_fingerprints', fp.toMap());

  /// Returns fingerprint if file was already processed.
  Future<AudioFingerprint?> getByFileHash(String fileHash) async {
    final rows = await _db.query(
      'audio_fingerprints',
      where: 'file_hash = ?',
      whereArgs: [fileHash],
    );
    if (rows.isEmpty) return null;
    return AudioFingerprint.fromMap(rows.first);
  }

  Future<List<AudioFingerprint>> getUnidentified() async {
    final rows = await _db.query(
      'audio_fingerprints',
      where: 'is_identified = 0',
      orderBy: 'recorded_at ASC',
    );
    return rows.map(AudioFingerprint.fromMap).toList();
  }

  Future<void> markIdentified(
    int fingerprintId, {
    required String title,
    required String artist,
    String? album,
    String? songId,
  }) async {
    await _db.update(
      'audio_fingerprints',
      {
        'is_identified': 1,
        'identified_title': title,
        'identified_artist': artist,
        'identified_album': album,
        'song_id': songId,
      },
      where: 'id = ?',
      whereArgs: [fingerprintId],
    );
  }

  // ── Recognition Queue ──────────────────────────────────────

  Future<int> enqueue(RecognitionQueueEntry entry) =>
      _db.insert('recognition_queue', entry.toMap());

  Future<List<RecognitionQueueEntry>> getPendingQueue() async {
    final rows = await _db.query(
      'recognition_queue',
      where: "status = 'pending' AND attempts < 3",
      orderBy: 'id ASC',
    );
    return rows.map(RecognitionQueueEntry.fromMap).toList();
  }

  Future<void> updateQueueEntry(
    int id, {
    required RecognitionStatus status,
    required int attempts,
  }) async {
    await _db.update(
      'recognition_queue',
      {
        'status': status.name,
        'attempts': attempts,
        'last_attempt': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearCompleted() async {
    await _db.delete(
      'recognition_queue',
      where: "status IN ('identified', 'failed')",
    );
  }
}
