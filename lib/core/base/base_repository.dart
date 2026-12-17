// cspell:disable
// ============================================================
// BASE REPOSITORY — Abstract contract for all data sources
// Implementations live in data/repositories/
// ============================================================

/// Marker interface for all repository implementations.
/// Concrete repos implement domain interfaces (I*Repository),
/// not this base directly — this serves as type-level documentation.
abstract class BaseRepository {
  const BaseRepository();
}

/// Mixin that adds cache invalidation contract to any repository.
mixin CacheableRepository {
  /// Invalidate all cached data in this repository.
  Future<void> invalidateCache();

  /// Whether the repository currently has valid cached data.
  bool get hasCachedData;
}

/// Mixin for repositories that support offline-first behaviour.
mixin OfflineFirstRepository {
  /// Returns true if this operation can be served from local storage.
  bool canServeOffline(String operationId);

  /// Queue a write operation for deferred sync when online.
  Future<void> queueForSync(Map<String, dynamic> operation);
}
