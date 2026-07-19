import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/services/local_share_service.dart';

void main() {
  group('LocalShareService Encryption & Security', () {
    late LocalShareService shareService;

    setUp(() {
      shareService = LocalShareService();
    });

    test('should encrypt and decrypt using AES-256-GCM correctly', () async {
      const plaintext = '{"playlist": "my_rock_playlist", "tracks": ["t1", "t2"]}';

      final encrypted = await shareService.encryptDataForTesting(plaintext);
      expect(encrypted, isNot(equals(utf8.encode(plaintext))));
      expect(encrypted.length, greaterThan(12)); // IV (12) + ciphertext

      final decrypted = await shareService.decryptDataForTesting(encrypted);
      expect(decrypted, equals(plaintext));
    });

    test('should produce different ciphertexts for the same plaintext due to random IVs', () async {
      const plaintext = 'sensitive_data_to_encrypt';

      final encrypted1 = await shareService.encryptDataForTesting(plaintext);
      final encrypted2 = await shareService.encryptDataForTesting(plaintext);

      expect(encrypted1, isNot(equals(encrypted2)));
    });

    test('should fall back and decrypt legacy XOR encrypted data correctly', () async {
      const plaintext = '{"version": "1.0", "type": "playlist", "name": "Legacy Rock"}';

      // Recreate legacy XOR encryption exactly as it was implemented in old versions
      final legacyBytes = _legacyEncrypt(plaintext);

      // Decrypt using the new service (which should fall back to legacy XOR decryption)
      final decrypted = await shareService.decryptDataForTesting(legacyBytes);
      expect(decrypted, equals(plaintext));
    });

    test('should handle short or invalid encrypted data gracefully', () async {
      final shortData = Uint8List.fromList([1, 2, 3]);

      // When the data is extremely short or corrupt, it falls back to legacy XOR which returns some garbled text or fails
      // It should not crash the app
      final result = await shareService.decryptDataForTesting(shortData);
      expect(result, isNotNull);
    });
  });
}

/// Helper method to encrypt plaintext with the legacy XOR cipher for testing fallback.
Uint8List _legacyEncrypt(String data) {
  final bytes = utf8.encode('mudoo_share_key_2024');
  final hash = md5.convert(bytes);
  final key = hash.toString().substring(0, 16);
  final keyBytes = utf8.encode(key);
  final dataBytes = utf8.encode(data);
  final result = <int>[];

  for (int i = 0; i < dataBytes.length; i++) {
    result.add(dataBytes[i] ^ keyBytes[i % keyBytes.length]);
  }

  return Uint8List.fromList(result);
}
