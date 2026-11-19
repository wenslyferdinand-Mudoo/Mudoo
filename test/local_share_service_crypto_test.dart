import 'dart:typed_data';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/crypto/aes_gcm_encryptor.dart';
import 'package:mudoo/core/security/secure_key_provider.dart';

/// =====================================================
/// LOCAL SHARE — CRYPTOGRAPHIC KEY MANAGEMENT TESTS
/// =====================================================
///
/// `LocalShareService._encryptData`/`_decryptData` are private, so these
/// tests exercise the exact same primitives they are built on
/// ([SecureKeyProvider] + [AesGcmEncryptor], the shared AES-256-GCM
/// implementation also used by `SessionTransferService`) to validate the
/// security properties end-to-end without needing to widen the service's
/// public API purely for testability.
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
    late AesGcmEncryptor encryptor;

    setUp(() {
      final keyBytes = SecureKeyProvider.deriveAes256Key();
      encryptor = AesGcmEncryptor.fromKeyBytes(keyBytes);
    });

    test('round-trips plaintext correctly', () {
      const plaintext = '{"type":"track","title":"Test Song"}';

      final encrypted = encryptor.encryptBytes(
        Uint8List.fromList(utf8.encode(plaintext)),
      );
      final decryptedBytes = encryptor.decryptBytes(encrypted);

      expect(utf8.decode(decryptedBytes), equals(plaintext));
    });

    test('ciphertext never equals plaintext bytes', () {
      const plaintext = 'sensitive playlist data';

      final encrypted = encryptor.encryptBytes(
        Uint8List.fromList(utf8.encode(plaintext)),
      );

      expect(encrypted, isNot(equals(utf8.encode(plaintext))));
    });

    test('two encryptions of the same plaintext produce different ciphertext (random nonce)', () {
      const plaintext = 'same content';

      final encrypted1 = encryptor.encryptBytes(
        Uint8List.fromList(utf8.encode(plaintext)),
      );
      final encrypted2 = encryptor.encryptBytes(
        Uint8List.fromList(utf8.encode(plaintext)),
      );

      expect(encrypted1, isNot(equals(encrypted2)));
    });

    test('rejects tampered ciphertext (GCM authentication tag)', () {
      const plaintext = 'do not tamper with me';
      final encrypted = encryptor.encryptBytes(
        Uint8List.fromList(utf8.encode(plaintext)),
      );

      final tampered = Uint8List.fromList(encrypted);
      tampered[tampered.length - 1] ^= 0xFF; // flip bits in the GCM tag

      expect(
        () => encryptor.decryptBytes(tampered),
        throwsA(anything),
      );
    });

    test('fails to decrypt with the wrong key', () {
      const plaintext = 'top secret playlist';
      final encrypted = encryptor.encryptBytes(
        Uint8List.fromList(utf8.encode(plaintext)),
      );

      final wrongEncryptor = AesGcmEncryptor.fromKeyBytes(
        List.filled(32, 0x42),
      );

      expect(
        () => wrongEncryptor.decryptBytes(encrypted),
        throwsA(anything),
      );
    });
  });
}
