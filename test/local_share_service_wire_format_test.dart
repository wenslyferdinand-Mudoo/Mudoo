import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/services/local_share_service.dart';
import 'package:mudoo/core/security/secure_key_provider.dart';

/// =====================================================
/// LOCAL SHARE — WIRE FORMAT TESTS (8.2.b / 8.2.c)
/// =====================================================
///
/// Unlike `test/local_share_service_crypto_test.dart` (which exercises the
/// underlying AES-256-GCM primitives directly), these tests exercise the
/// EXACT private wire-format code in `LocalShareService._encryptData` /
/// `_decryptData` — the magic-byte header, nonce placement, slicing, and
/// error handling — via the `@visibleForTesting` wrappers
/// `encryptForTesting` / `decryptForTesting`.
///
/// `exportTrackToFile` / `importFromFile` are intentionally NOT used here:
/// they require a live `MudooDatabase` (sqflite) and `path_provider`
/// platform channel, neither of which are available in a plain
/// `flutter test` unit-test environment without mocking infrastructure
/// this project does not otherwise use. The wire-format logic they rely on
/// for encryption/decryption is fully covered here regardless.
void main() {
  final service = LocalShareService();

  setUp(() {
    SecureKeyProvider.resetForTesting();
  });

  group('Wire format round-trip', () {
    test('encrypts and decrypts back to the original plaintext', () async {
      const plaintext = '{"type":"track","title":"Test Song","artist":"X"}';

      final encrypted = await service.encryptForTesting(plaintext);
      final decrypted = await service.decryptForTesting(encrypted);

      expect(decrypted, equals(plaintext));
    });

    test('output starts with the "MUD2" format magic', () async {
      final encrypted = await service.encryptForTesting('hello');
      final magic = String.fromCharCodes(encrypted.sublist(0, 4));

      expect(magic, equals('MUD2'));
    });

    test('two encryptions of the same plaintext differ (random nonce)', () async {
      const plaintext = 'identical content';

      final encrypted1 = await service.encryptForTesting(plaintext);
      final encrypted2 = await service.encryptForTesting(plaintext);

      expect(encrypted1, isNot(equals(encrypted2)));
    });

    test('handles empty string plaintext', () async {
      final encrypted = await service.encryptForTesting('');
      final decrypted = await service.decryptForTesting(encrypted);

      expect(decrypted, equals(''));
    });

    test('handles large plaintext (multi-KB JSON payload)', () async {
      final plaintext = '{"tracks":[${List.filled(500, '"track_id_x"').join(',')}]}';

      final encrypted = await service.encryptForTesting(plaintext);
      final decrypted = await service.decryptForTesting(encrypted);

      expect(decrypted, equals(plaintext));
    });
  });

  group('Corrupted / malformed payload handling (8.2.c)', () {
    test('throws FormatException when the magic header is missing entirely', () async {
      final garbage = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);

      expect(
        () => service.decryptForTesting(garbage),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws FormatException when the magic header is wrong', () async {
      final encrypted = await service.encryptForTesting('valid payload');
      final corruptedMagic = Uint8List.fromList(encrypted);
      corruptedMagic[0] = 0x00; // break "MUD2" -> invalid magic

      expect(
        () => service.decryptForTesting(corruptedMagic),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws FormatException on a payload shorter than the header', () async {
      final tooShort = Uint8List.fromList([1, 2, 3]);

      expect(
        () => service.decryptForTesting(tooShort),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws FormatException on a completely empty payload', () async {
      expect(
        () => service.decryptForTesting(Uint8List(0)),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects a payload truncated right after the header (no ciphertext/tag)', () async {
      final encrypted = await service.encryptForTesting('valid payload');
      // Keep magic(4) + nonce(12) = 16 bytes, drop everything else.
      final truncated = Uint8List.fromList(encrypted.sublist(0, 16));

      // Valid magic + nonce, but no ciphertext/tag to authenticate against.
      // Must fail closed (throw), never return corrupted/empty plaintext
      // silently.
      expect(
        () => service.decryptForTesting(truncated),
        throwsA(anything),
      );
    });

    test('rejects a payload with a tampered GCM tag (last bytes flipped)', () async {
      final encrypted = await service.encryptForTesting('do not tamper');
      final tampered = Uint8List.fromList(encrypted);
      tampered[tampered.length - 1] ^= 0xFF; // flip bits in the auth tag

      expect(
        () => service.decryptForTesting(tampered),
        throwsA(anything),
      );
    });

    test('rejects random garbage of plausible length without crashing uncontrolled', () async {
      // 40 random-ish bytes: passes the length check but is not a real
      // AES-GCM ciphertext produced with the right key — must throw
      // cleanly, not return garbage as if it were valid plaintext.
      final fakeMagic = 'MUD2'.codeUnits;
      final garbage = Uint8List.fromList([
        ...fakeMagic,
        ...List.generate(36, (i) => (i * 7) % 256),
      ]);

      expect(
        () => service.decryptForTesting(garbage),
        throwsA(anything),
      );
    });
  });
}
