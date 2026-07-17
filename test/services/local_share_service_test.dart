import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/services/local_share_service.dart';

void main() {
  group('LocalShareService Encryption & Fallback Tests', () {
    late Directory tempDir;
    late LocalShareService service;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('mudoo_test_share');
      service = LocalShareService();
      await service.initialize();
    });

    tearDown(() async {
      await tempDir.delete(recursive: true);
    });

    // Recreate encryption using GCM to encrypt test payloads
    Future<Uint8List> encryptGcm(String data) async {
      // Key derived in LocalShareService uses String.fromEnvironment('MUDOO_INTERNAL_SECRET', defaultValue: 'mudoo_secure_key_2025')
      const secret = String.fromEnvironment('MUDOO_INTERNAL_SECRET', defaultValue: 'mudoo_secure_key_2025');
      final key = enc.Key(Uint8List.fromList(sha256.convert(utf8.encode(secret)).bytes));
      final iv = enc.IV.fromSecureRandom(12);
      final encrypted = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm)).encrypt(data, iv: iv);
      return Uint8List.fromList([...iv.bytes, ...encrypted.bytes]);
    }

    // Recreate old XOR encryption
    Uint8List encryptLegacyXor(String data) {
      final bytes = utf8.encode(data);
      final keyBytes = md5.convert(utf8.encode('mudoo_share_key_2024')).toString().substring(0, 16).codeUnits;
      final result = <int>[];
      for (int i = 0; i < bytes.length; i++) {
        result.add(bytes[i] ^ keyBytes[i % keyBytes.length]);
      }
      return Uint8List.fromList(result);
    }

    test('should successfully decrypt new AES-GCM encrypted file via importFromFile', () async {
      const payload = '{"version": "1.0", "type": "unknown", "data": {}}';
      final encryptedBytes = await encryptGcm(payload);

      final file = File('${tempDir.path}/test_gcm.mudoo');
      await file.writeAsBytes(encryptedBytes);

      final result = await service.importFromFile(file);

      expect(result.success, isFalse); // Expect false because type "unknown" is not playlist/track
      expect(result.error, equals('Unknown import type: unknown')); // Decryption succeeded!
    });

    test('should successfully fallback to legacy XOR decryption via importFromFile', () async {
      const payload = '{"version": "1.0", "type": "unknown", "data": {}}';
      final encryptedBytes = encryptLegacyXor(payload);

      final file = File('${tempDir.path}/test_xor.mudoo');
      await file.writeAsBytes(encryptedBytes);

      final result = await service.importFromFile(file);

      expect(result.success, isFalse);
      expect(result.error, equals('Unknown import type: unknown')); // Decryption fallback succeeded!
    });

    test('should handle completely corrupted file data securely', () async {
      final file = File('${tempDir.path}/corrupted.mudoo');
      await file.writeAsBytes(Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]));

      final result = await service.importFromFile(file);

      expect(result.success, isFalse);
      expect(result.error, contains('Import failed'));
    });
  });
}
