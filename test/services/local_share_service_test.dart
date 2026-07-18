import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:crypto/crypto.dart';
import 'package:mudoo/core/services/local_share_service.dart';

void main() {
  group('LocalShareService Cryptography', () {
    late LocalShareService service;

    setUp(() {
      service = LocalShareService();
    });

    test('should encrypt and decrypt using AES-256-GCM successfully', () async {
      const plaintext = '{"playlist_id": "123", "name": "Favorites"}';

      final encrypted = await service.encryptData(plaintext);
      expect(encrypted, isNotNull);
      expect(encrypted.length, greaterThan(12)); // IV (12 bytes) + ciphertext

      final decrypted = await service.decryptData(encrypted);
      expect(decrypted, equals(plaintext));
    });

    test('should produce different ciphertexts for the same plaintext due to random IV', () async {
      const plaintext = 'identical plaintext';

      final encrypted1 = await service.encryptData(plaintext);
      final encrypted2 = await service.encryptData(plaintext);

      expect(encrypted1, isNot(equals(encrypted2)));
    });

    test('should fall back to legacy XOR decryption when decrypting XOR-encrypted data', () async {
      const plaintext = '{"playlist_id": "999", "name": "Legacy Playlist"}';

      // Manually encrypt the plaintext using the legacy XOR algorithm
      final keyBytes = utf8.encode('mudoo_share_key_2024');
      final keyHash = md5.convert(keyBytes).toString().substring(0, 16);
      final keyHashBytes = utf8.encode(keyHash);

      final plaintextBytes = utf8.encode(plaintext);
      final legacyXorBytes = <int>[];
      for (int i = 0; i < plaintextBytes.length; i++) {
        legacyXorBytes.add(plaintextBytes[i] ^ keyHashBytes[i % keyHashBytes.length]);
      }
      final xorCiphertext = Uint8List.fromList(legacyXorBytes);

      // Decrypt using the new service decryptData, which should catch the AES GCM error and fallback to XOR
      final decrypted = await service.decryptData(xorCiphertext);
      expect(decrypted, equals(plaintext));
    });

    test('should handle invalid ciphertext lengths gracefully by attempting fallback or throwing/failing', () async {
      final tooShortData = Uint8List.fromList([1, 2, 3]); // less than 12 bytes
      // Since tooShortData is < 12 bytes, it should throw/propagate FormatException during decrypt GCM
      // and fallback to XOR, which might fail or throw utf8 format error since XOR on [1, 2, 3] doesn't produce valid UTF-8.
      expect(() async => await service.decryptData(tooShortData), throwsFormatException);
    });
  });
}
