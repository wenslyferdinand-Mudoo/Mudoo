import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/services/local_share_service.dart';

void main() {
  group('LocalShareService Encryption', () {
    final service = LocalShareService();

    test('should encrypt and decrypt using AES-GCM (current)', () async {
      const plaintext = '{"test": "data", "id": 123}';

      final encrypted = await service.encryptData(plaintext);

      // Verify magic header 'MUDO' (4 bytes) + version (1 byte)
      expect(encrypted.sublist(0, 4), equals([0x4D, 0x55, 0x44, 0x4F]));
      expect(encrypted[4], equals(0x02)); // versionAesGcm

      final decrypted = await service.decryptData(encrypted);
      expect(decrypted, equals(plaintext));
    });

    test('should decrypt legacy XOR format', () async {
      const plaintext = 'legacy secret data';
      // Manual legacy key derivation for test
      final bytes = utf8.encode('mudoo_share_key_2024');
      final hash = md5.convert(bytes);
      final key = hash.toString().substring(0, 16);

      final keyBytes = utf8.encode(key);
      final plainBytes = utf8.encode(plaintext);

      final xorBytes = List<int>.generate(plainBytes.length, (i) {
        return plainBytes[i] ^ keyBytes[i % keyBytes.length];
      });

      final decrypted = await service.decryptData(Uint8List.fromList(xorBytes));
      expect(decrypted, equals(plaintext));
    });

    test('should decrypt legacy XOR format with version byte 0x01', () async {
      const plaintext = 'legacy secret data with version';
      // Manual legacy key derivation for test
      final bytes = utf8.encode('mudoo_share_key_2024');
      final hash = md5.convert(bytes);
      final key = hash.toString().substring(0, 16);

      final keyBytes = utf8.encode(key);
      final plainBytes = utf8.encode(plaintext);

      final xorBytes = List<int>.generate(plainBytes.length, (i) {
        return plainBytes[i] ^ keyBytes[i % keyBytes.length];
      });

      final dataWithHeader = BytesBuilder();
      dataWithHeader.add([0x4D, 0x55, 0x44, 0x4F]); // MUDO
      dataWithHeader.addByte(0x01); // versionXor
      dataWithHeader.add(xorBytes);

      final decrypted = await service.decryptData(dataWithHeader.toBytes());
      expect(decrypted, equals(plaintext));
    });

    test('should fail gracefully on invalid data', () async {
      final invalidData = Uint8List.fromList([0, 1, 2, 3, 4, 5]);
      // XOR decryption might just return garbage, but it shouldn't crash if encoding matches
      // but let's check it doesn't crash.
      final result = await service.decryptData(invalidData);
      expect(result, isNotNull);
    });
  });
}
