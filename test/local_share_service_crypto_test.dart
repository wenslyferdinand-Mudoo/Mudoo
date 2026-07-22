import 'dart:typed_data';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/security/secure_key_provider.dart';
import 'package:encrypt/encrypt.dart' as enc;

/// =====================================================
/// LOCAL SHARE — CRYPTOGRAPHIC KEY MANAGEMENT TESTS
/// =====================================================
///
/// `LocalShareService._encryptData`/`_decryptData` are private, so these
/// tests exercise the exact same primitives they are built on
/// ([SecureKeyProvider] + AES-256-GCM via the `encrypt` package) to
/// validate the security properties end-to-end without needing to
/// widen the service's public API purely for testability.
void main() {
  setUp(() {
    SecureKeyProvider.resetForTesting();
  });

  group('SecureKeyProvider', () {
    test('derives a 256-bit (32-byte) key', () {
      final key = SecureKeyProvider.deriveAes256Key();
      expect(key.length, 32);
    });

    test('is deterministic for the same salt (required for cross-device decrypt)', () {
      final key1 = SecureKeyProvider.deriveAes256Key();
      final key2 = SecureKeyProvider.deriveAes256Key();
      expect(key1, equals(key2));
    });

    test('produces different keys for different salts (namespacing)', () {
      final key1 = SecureKeyProvider.deriveAes256Key(salt: 'context-a');
      final key2 = SecureKeyProvider.deriveAes256Key(salt: 'context-b');
      expect(key1, isNot(equals(key2)));
    });

    test(
      'still derives a key when no build-time secret is set (debug-only '
      'fallback) — release-mode enforcement is verified manually, not via '
      'flutter test, because kReleaseMode is a compile-time constant',
      () {
        // In the `flutter test` environment, MUDOO_SHARE_SECRET is never
        // injected and kReleaseMode is false, so this exercises the
        // debug-only fallback path rather than the release fail-closed
        // path. See SECURITY_LOCAL_SHARE_KEY_MANAGEMENT.md / CI docs for
        // the manual release-build verification procedure (8.2.d).
        expect(() => SecureKeyProvider.deriveAes256Key(), returnsNormally);
      },
    );
  });

  group('AES-256-GCM authenticated encryption (Local Share wire format)', () {
    late enc.Encrypter encrypter;

    setUp(() {
      final keyBytes = SecureKeyProvider.deriveAes256Key();
      final key = enc.Key(Uint8List.fromList(keyBytes));
      encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
    });

    test('round-trips plaintext correctly', () {
      const plaintext = '{"type":"track","title":"Test Song"}';
      final iv = enc.IV.fromSecureRandom(12);

      final encrypted = encrypter.encryptBytes(utf8.encode(plaintext), iv: iv);
      final decryptedBytes = encrypter.decryptBytes(encrypted, iv: iv);

      expect(utf8.decode(decryptedBytes), equals(plaintext));
    });

    test('ciphertext never equals plaintext bytes', () {
      const plaintext = 'sensitive playlist data';
      final iv = enc.IV.fromSecureRandom(12);

      final encrypted = encrypter.encryptBytes(utf8.encode(plaintext), iv: iv);

      expect(encrypted.bytes, isNot(equals(utf8.encode(plaintext))));
    });

    test('two encryptions of the same plaintext produce different ciphertext (random nonce)', () {
      const plaintext = 'same content';
      final iv1 = enc.IV.fromSecureRandom(12);
      final iv2 = enc.IV.fromSecureRandom(12);

      final encrypted1 = encrypter.encryptBytes(utf8.encode(plaintext), iv: iv1);
      final encrypted2 = encrypter.encryptBytes(utf8.encode(plaintext), iv: iv2);

      expect(encrypted1.bytes, isNot(equals(encrypted2.bytes)));
    });

    test('rejects tampered ciphertext (GCM authentication tag)', () {
      const plaintext = 'do not tamper with me';
      final iv = enc.IV.fromSecureRandom(12);
      final encrypted = encrypter.encryptBytes(utf8.encode(plaintext), iv: iv);

      final tampered = Uint8List.fromList(encrypted.bytes);
      tampered[0] = tampered[0] ^ 0xFF; // flip bits in the ciphertext

      expect(
        () => encrypter.decryptBytes(enc.Encrypted(tampered), iv: iv),
        throwsA(anything),
      );
    });

    test('fails to decrypt with the wrong key', () {
      const plaintext = 'top secret playlist';
      final iv = enc.IV.fromSecureRandom(12);
      final encrypted = encrypter.encryptBytes(utf8.encode(plaintext), iv: iv);

      final wrongKey = enc.Key(Uint8List.fromList(List.filled(32, 0x42)));
      final wrongEncrypter = enc.Encrypter(enc.AES(wrongKey, mode: enc.AESMode.gcm));

      expect(
        () => wrongEncrypter.decryptBytes(encrypted, iv: iv),
        throwsA(anything),
      );
    });
  });
}
