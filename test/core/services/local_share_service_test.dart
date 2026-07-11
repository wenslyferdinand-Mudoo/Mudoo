import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/services/local_share_service.dart';
import 'dart:convert';

void main() {
  group('LocalShareService Encryption', () {
    final service = LocalShareService();

    test('should encrypt and decrypt using new AES-GCM format', () async {
      const plaintext = '{"test": "data"}';

      final encrypted = await service.encryptData(plaintext);

      // Verify Header: 'MUDO' (4d 55 44 4f)
      expect(encrypted[0], 0x4D);
      expect(encrypted[1], 0x55);
      expect(encrypted[2], 0x44);
      expect(encrypted[3], 0x4F);

      // Verify Version: 0x02
      expect(encrypted[4], 0x02);

      final decrypted = await service.decryptData(encrypted);
      expect(decrypted, plaintext);
    });

    test('should maintain backward compatibility with legacy XOR format (with header)', () async {
      const plaintext = 'legacy data';
      final key = await service.getOrCreateKey();
      final keyBytes = utf8.encode(key);
      final dataBytes = utf8.encode(plaintext);

      final xorBytes = List<int>.generate(dataBytes.length, (i) => dataBytes[i] ^ keyBytes[i % keyBytes.length]);

      final legacyWithHeader = Uint8List.fromList([
        0x4D, 0x55, 0x44, 0x4F, // MUDO
        0x01, // Version XOR
        ...xorBytes
      ]);

      final decrypted = await service.decryptData(legacyWithHeader);
      expect(decrypted, plaintext);
    });

    test('should maintain backward compatibility with raw legacy XOR format (no header)', () async {
      const plaintext = 'raw legacy data';
      final key = await service.getOrCreateKey();
      final keyBytes = utf8.encode(key);
      final dataBytes = utf8.encode(plaintext);

      final rawXor = Uint8List.fromList(List<int>.generate(dataBytes.length, (i) => dataBytes[i] ^ keyBytes[i % keyBytes.length]));

      final decrypted = await service.decryptData(rawXor);
      expect(decrypted, plaintext);
    });
   group('Binary Format Details', () {
    test('Magic Header should be "MUDO"', () {
      // Access via dynamic to test private constant if needed, but we already tested it via encryption
    });

    test('Version 0x02 should be AES-GCM', () async {
        const plaintext = 'test';
        final encrypted = await service.encryptData(plaintext);
        expect(encrypted[4], 0x02);
    });
  });
  });
}
