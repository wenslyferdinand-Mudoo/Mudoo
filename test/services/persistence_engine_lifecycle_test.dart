import 'package:flutter_test/flutter_test.dart';

import 'package:mudoo/services/app_event_service.dart';
import 'package:mudoo/services/persistence_engine.dart';

void main() {
  setUp(() async {
    await PersistenceEngine.instance.dispose();
    if (AppEventService.instance.isInitialized) {
      AppEventService.instance.dispose();
    }
  });

  tearDown(() async {
    await PersistenceEngine.instance.dispose();
    if (AppEventService.instance.isInitialized) {
      AppEventService.instance.dispose();
    }
  });

  test('remains retryable while AppEventService is unavailable', () {
    PersistenceEngine.instance.initialize();

    expect(PersistenceEngine.instance.isInitialized, isFalse);
  });
}
