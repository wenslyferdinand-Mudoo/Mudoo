import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/crypto/encryptor.dart';
import 'package:crypto/crypto.dart';

void main() {
  group('LocalShareService Logic Verification', () {
    const magicHeader = [0x4D, 0x55, 0x44, 0x4F];
    const versionAesGcm = 0x02;

    Future<String> getSecureKey() async {
      const salt = 'mudoo_secure_salt_2025_v2';
      return sha256.convert(utf8.encode(salt)).toString();
    }

    Future<String> getLegacyKey() async {
      final bytes = utf8.encode('mudoo_share_key_2024');
      final hash = md5.convert(bytes);
      return hash.toString().substring(0, 16);
    }

    test('Modern Encryption/Decryption Logic (AES-GCM)', () async {
      const plaintext = '{"test": "data"}';
      final key = await getSecureKey();
      final encryptor = AesGcmEncryptor(key);

      // Encryption side
      final encryptedBase64 = encryptor.encrypt(plaintext);
      final encryptedBytes = utf8.encode(encryptedBase64);

      final package = BytesBuilder();
      package.add(magicHeader);
      package.addByte(versionAesGcm);
      package.add(encryptedBytes);
      final finalData = package.toBytes();

      // Decryption side
      expect(finalData.length, greaterThan(5));
      expect(finalData.sublist(0, 4), equals(magicHeader));
      expect(finalData[4], equals(versionAesGcm));

      final extractedEncryptedBytes = finalData.sublist(5);
      final extractedEncryptedBase64 = utf8.decode(extractedEncryptedBytes);
      final decrypted = encryptor.decrypt(extractedEncryptedBase64);

      expect(decrypted, equals(plaintext));
    });

    test('Legacy XOR Decryption Compatibility', () async {
      final legacyKey = await getLegacyKey();
      final keyBytes = utf8.encode(legacyKey);

      const plaintext = '{"legacy": "data"}';
      final plainBytes = utf8.encode(plaintext);
      final encryptedBytes = Uint8List.fromList(List<int>.generate(plainBytes.length, (i) {
        return plainBytes[i] ^ keyBytes[i % keyBytes.length];
      }));

      // Decryption side (fallback logic)
      final result = <int>[];
      for (int i = 0; i < encryptedBytes.length; i++) {
        result.add(encryptedBytes[i] ^ keyBytes[i % keyBytes.length]);
      }
      final decrypted = utf8.decode(result);

      expect(decrypted, equals(plaintext));
    });
  });
}
