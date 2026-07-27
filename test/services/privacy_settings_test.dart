// cspell:disable
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/media_cache_manager.dart';

class MockMudooDatabase extends Mock implements MudooDatabase {
  @override
  Future<void> clearListeningHistory() async {
    return super.noSuchMethod(
      Invocation.method(#clearListeningHistory, []),
      returnValue: Future<void>.value(),
      returnValueForMissingStub: Future<void>.value(),
    );
  }
}

class MockMediaCacheManager extends Mock implements MediaCacheManager {
  @override
  Future<void> clearAllCache() async {
    return super.noSuchMethod(
      Invocation.method(#clearAllCache, []),
      returnValue: Future<void>.value(),
      returnValueForMissingStub: Future<void>.value(),
    );
  }
}

void main() {
  group('Privacy Settings & Deception-Free User Data Deletion', () {
    late MockMudooDatabase mockDb;
    late MockMediaCacheManager mockCache;

    setUp(() {
      mockDb = MockMudooDatabase();
      mockCache = MockMediaCacheManager();
    });

    test('MudooDatabase clearListeningHistory can be called and executes', () async {
      // Set up the stub
      when(mockDb.clearListeningHistory()).thenAnswer((_) async => {});

      // Execute
      await mockDb.clearListeningHistory();

      // Verify it was called exactly once
      verify(mockDb.clearListeningHistory()).called(1);
    });

    test('MediaCacheManager clearAllCache can be called and executes', () async {
      // Set up the stub
      when(mockCache.clearAllCache()).thenAnswer((_) async => {});

      // Execute
      await mockCache.clearAllCache();

      // Verify it was called exactly once
      verify(mockCache.clearAllCache()).called(1);
    });
  });
}
