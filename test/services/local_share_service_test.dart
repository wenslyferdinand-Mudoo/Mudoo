import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/services/local_share_service.dart';

void main() {
  group('LocalShareService Encryption & Security (AES-256-GCM)', () {
    late LocalShareService shareService;

    setUp(() {
      shareService = LocalShareService();
    });

    test('should encrypt and decrypt using AES-256-GCM correctly', () async {
      const plaintext = '{"playlist": "my_rock_playlist", "tracks": ["t1", "t2"]}';

      final encrypted = await shareService.encryptDataForTesting(plaintext);
      expect(encrypted, isNot(equals(utf8.encode(plaintext))));
      expect(encrypted.length, greaterThan(16)); // IV base64 is 16 chars, so much greater than 16 bytes

      final decrypted = await shareService.decryptDataForTesting(encrypted);
      expect(decrypted, equals(plaintext));
    });

    test('should produce different ciphertexts for the same plaintext due to random IVs', () async {
      const plaintext = 'sensitive_data_to_encrypt';

      final encrypted1 = await shareService.encryptDataForTesting(plaintext);
      final encrypted2 = await shareService.encryptDataForTesting(plaintext);

      expect(encrypted1, isNot(equals(encrypted2)));
    });

    test('should fail to decrypt corrupt or invalid data', () async {
      final shortData = Uint8List.fromList([1, 2, 3]);

      // When the data is corrupt or invalid, AES-256-GCM decryption must throw an exception
      expect(
        () => shareService.decryptDataForTesting(shortData),
        throwsA(isA<Exception>()),
      );
    });
  });
}
