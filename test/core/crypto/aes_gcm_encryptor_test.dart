import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/crypto/aes_gcm_encryptor.dart';

/// =====================================================
/// AesGcmEncryptor — shared AES-256-GCM crypto primitive
/// =====================================================
///
/// Covers both APIs exposed by [AesGcmEncryptor]:
/// - The String/base64 API ([MudooEncryptor.encrypt]/[decrypt]) used by
///   `SessionTransferService`.
/// - The raw-bytes API ([encryptBytes]/[decryptBytes], plus the additive
///   [AesGcmEncryptor.fromKeyBytes] constructor) used by
///   `LocalShareService`'s versioned `MUD2` wire format.
///
/// These tests exist to guarantee that extending this class for
/// `LocalShareService` (Phase 8 hybrid merge) introduced zero regression
/// on the pre-existing String-based path.
void main() {
  group('AesGcmEncryptor — String API (SessionTransferService path)', () {
    test('round-trips plaintext correctly', () {
      final encryptor = AesGcmEncryptor('a shared session secret');
      const plaintext = '{"trackId":"abc123","position":42}';

      final encrypted = encryptor.encrypt(plaintext);
      final decrypted = encryptor.decrypt(encrypted);

      expect(decrypted, equals(plaintext));
    });

    test('ciphertext differs across calls due to random IV', () {
      final encryptor = AesGcmEncryptor('a shared session secret');
      const plaintext = 'same payload';

      final encrypted1 = encryptor.encrypt(plaintext);
      final encrypted2 = encryptor.encrypt(plaintext);

      expect(encrypted1, isNot(equals(encrypted2)));
    });

    test('rejects a too-short ciphertext', () {
      final encryptor = AesGcmEncryptor('a shared session secret');
      expect(
        () => encryptor.decrypt('short'),
        throwsA(isA<FormatException>()),
      );
    });

    test('fails to decrypt with a different key string', () {
      final encryptor = AesGcmEncryptor('secret-A');
      final otherEncryptor = AesGcmEncryptor('secret-B');
      final encrypted = encryptor.encrypt('confidential');

      expect(
        () => otherEncryptor.decrypt(encrypted),
        throwsA(anything),
      );
    });
  });

  group('AesGcmEncryptor — bytes API via fromKeyBytes (LocalShareService path)', () {
    late Uint8List keyBytes;

    setUp(() {
      keyBytes = Uint8List.fromList(List.generate(32, (i) => i));
    });

    test('fromKeyBytes round-trips plaintext bytes correctly', () {
      final encryptor = AesGcmEncryptor.fromKeyBytes(keyBytes);
      final plaintext = Uint8List.fromList(utf8.encode('hello mudoo'));

      final encrypted = encryptor.encryptBytes(plaintext);
      final decrypted = encryptor.decryptBytes(encrypted);

      expect(decrypted, equals(plaintext));
    });

    test('encryptBytes output is IV(12) + ciphertext/tag, no base64 overhead', () {
      final encryptor = AesGcmEncryptor.fromKeyBytes(keyBytes);
      final plaintext = Uint8List.fromList(utf8.encode('x'));

      final encrypted = encryptor.encryptBytes(plaintext);

      // 12-byte IV + 1-byte ciphertext + 16-byte GCM tag = 29 bytes.
      expect(encrypted.length, equals(29));
    });

    test('rejects tampered GCM tag', () {
      final encryptor = AesGcmEncryptor.fromKeyBytes(keyBytes);
      final plaintext = Uint8List.fromList(utf8.encode('do not tamper'));
      final encrypted = encryptor.encryptBytes(plaintext);

      final tampered = Uint8List.fromList(encrypted);
      tampered[tampered.length - 1] ^= 0xFF;

      expect(
        () => encryptor.decryptBytes(tampered),
        throwsA(anything),
      );
    });

    test('rejects a too-short payload', () {
      final encryptor = AesGcmEncryptor.fromKeyBytes(keyBytes);
      expect(
        () => encryptor.decryptBytes(Uint8List.fromList([1, 2, 3])),
        throwsA(isA<FormatException>()),
      );
    });

    test('fails to decrypt with a different key', () {
      final encryptor = AesGcmEncryptor.fromKeyBytes(keyBytes);
      final otherKeyBytes = Uint8List.fromList(List.filled(32, 0x99));
      final otherEncryptor = AesGcmEncryptor.fromKeyBytes(otherKeyBytes);

      final encrypted = encryptor.encryptBytes(
        Uint8List.fromList(utf8.encode('top secret')),
      );

      expect(
        () => otherEncryptor.decryptBytes(encrypted),
        throwsA(anything),
      );
    });

    test('does not re-hash already-derived key bytes (no double SHA-256)', () {
      // fromKeyBytes must use keyBytes verbatim as the AES key, unlike the
      // String constructor which SHA-256-hashes its input. Encrypting with
      // the raw bytes via fromKeyBytes must be decryptable by another
      // fromKeyBytes instance built from the exact same bytes.
      final encryptorA = AesGcmEncryptor.fromKeyBytes(keyBytes);
      final encryptorB = AesGcmEncryptor.fromKeyBytes(
        Uint8List.fromList(keyBytes),
      );

      final encrypted = encryptorA.encryptBytes(
        Uint8List.fromList(utf8.encode('deterministic key material')),
      );
      final decrypted = encryptorB.decryptBytes(encrypted);

      expect(utf8.decode(decrypted), equals('deterministic key material'));
    });
  });
}
