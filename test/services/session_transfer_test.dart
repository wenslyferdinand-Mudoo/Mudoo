import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/crypto/encryptor.dart';
import 'package:mudoo/features/session_transfer/session_transfer_service.dart';

void main() {
  group('AesGcmEncryptor', () {
    test('should encrypt and decrypt correctly', () {
      final encryptor = AesGcmEncryptor('test-session-key');
      const plaintext = '{"songId": "123", "position": 456}';

      final ciphertext = encryptor.encrypt(plaintext);
      expect(ciphertext, isNot(equals(plaintext)));
      expect(ciphertext.length, greaterThan(16)); // IV (16) + ciphertext

      final decrypted = encryptor.decrypt(ciphertext);
      expect(decrypted, equals(plaintext));
    });

    test('should produce different ciphertexts for same plaintext (different IVs)', () {
      final encryptor = AesGcmEncryptor('test-session-key');
      const plaintext = 'secret message';

      final ciphertext1 = encryptor.encrypt(plaintext);
      final ciphertext2 = encryptor.encrypt(plaintext);

      expect(ciphertext1, isNot(equals(ciphertext2)));
    });

    test('should fail to decrypt with wrong key', () {
      final encryptor1 = AesGcmEncryptor('key-one');
      final encryptor2 = AesGcmEncryptor('key-two');
      const plaintext = 'secret';

      final ciphertext = encryptor1.encrypt(plaintext);
      expect(() => encryptor2.decrypt(ciphertext), throwsException);
    });

    test('should handle short keys by padding', () {
      final encryptor = AesGcmEncryptor('short');
      const plaintext = 'secret';

      final ciphertext = encryptor.encrypt(plaintext);
      final decrypted = encryptor.decrypt(ciphertext);
      expect(decrypted, equals(plaintext));
    });
  });
}
