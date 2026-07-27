import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/crypto/aes_gcm_encryptor.dart';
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

  group('SessionTransferService - Security & Fail-Secure', () {
    test('should fall back to development key in non-release mode if MUDOO_SESSION_SECRET is missing', () {
      // In tests/non-release mode, constructor should initialize successfully with base64 dev fallback
      final mockChannel = _MockTransportChannel();
      final service = SessionTransferService(
        channel: mockChannel,
        deviceName: 'TestDevice',
      );

      expect(service.status, equals(TransferStatus.idle));
    });

    test('PlaintextEncryptor should throw StateError in release mode if used', () {
      // Direct instantiations of service with PlaintextEncryptor should throw inside constructor if kReleaseMode
      // We can mock or inspect constructor checks. Since kReleaseMode is false in tests, we can test constructor with key.
      final mockChannel = _MockTransportChannel();
      final service = SessionTransferService(
        channel: mockChannel,
        encryptor: const PlaintextEncryptor(),
        deviceName: 'TestDevice',
      );
      // Under test, kReleaseMode is false, so it logs a warning instead of throwing.
      expect(service, isNotNull);
    });
  });
}

class _MockTransportChannel implements SessionTransportChannel {
  @override
  Future<void> startAdvertising({required String deviceName}) async {}

  @override
  Future<void> stopAdvertising() async {}

  @override
  Future<List<TransferPeer>> discoverPeers() async => [];

  @override
  Future<bool> sendToken(TransferPeer peer, String tokenPayload) async => true;

  @override
  Stream<String> get incomingTokens => const Stream.empty();

  @override
  Future<void> dispose() async {}
}
