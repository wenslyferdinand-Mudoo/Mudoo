import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/features/enrichment/enrichment_applier_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Cover Art Download Network Security Tests', () {
    late EnrichmentApplierService applierService;

    setUp(() {
      applierService = EnrichmentApplierService();
    });

    test('should reject non-HTTPS URLs for cover downloads', () async {
      final result = await applierService.downloadCover(
        'track123',
        'http://example.com/cover.jpg',
      );

      expect(result, isNull);
    });

    test('should reject plain text or malformed URLs for cover downloads', () async {
      final result = await applierService.downloadCover(
        'track123',
        'not_a_valid_url',
      );

      expect(result, isNull);
    });

    test('should reject FTP or Javascript scheme URLs for cover downloads', () async {
      final ftpResult = await applierService.downloadCover(
        'track123',
        'ftp://example.com/cover.jpg',
      );
      final jsResult = await applierService.downloadCover(
        'track123',
        'javascript:alert(1)',
      );

      expect(ftpResult, isNull);
      expect(jsResult, isNull);
    });
  });
}
