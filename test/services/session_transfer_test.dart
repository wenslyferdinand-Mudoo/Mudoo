import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/crypto/aes_gcm_encryptor.dart';
import 'package:mudoo/features/session_transfer/session_transfer_service.dart';
import 'package:mudoo/models/audio_track.dart';

class FakeSessionTransportChannel implements SessionTransportChannel {
  final StreamController<String> _controller =
      StreamController<String>.broadcast();
  String? lastSentPayload;
  TransferPeer? lastSentPeer;

  @override
  Stream<String> get incomingTokens => _controller.stream;

  void simulateIncomingToken(String payload) {
    _controller.add(payload);
  }

  @override
  Future<bool> sendToken(TransferPeer peer, String tokenPayload) async {
    lastSentPeer = peer;
    lastSentPayload = tokenPayload;
    return true;
  }

  @override
  Future<void> startAdvertising({required String deviceName}) async {}

  @override
  Future<void> stopAdvertising() async {}

  @override
  Future<List<TransferPeer>> discoverPeers() async => [];

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}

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

    test(
      'should produce different ciphertexts for same plaintext (different IVs)',
      () {
        final encryptor = AesGcmEncryptor('test-session-key');
        const plaintext = 'secret message';

        final ciphertext1 = encryptor.encrypt(plaintext);
        final ciphertext2 = encryptor.encrypt(plaintext);

        expect(ciphertext1, isNot(equals(ciphertext2)));
      },
    );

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

  group('SessionTransferService Security & Functionality', () {
    late FakeSessionTransportChannel channel;
    late SessionTransferService service;
    late AudioTrack track;
    late TransferPeer peer;

    setUp(() {
      channel = FakeSessionTransportChannel();
      service = SessionTransferService(
        channel: channel,
        deviceName: 'Sender Device',
      );
      track = AudioTrack(
        id: 'track_1',
        path: '/storage/track1.mp3',
        title: 'Song One',
        artist: 'Artist One',
        durationMs: 120000,
      );
      peer = const TransferPeer(
        id: 'peer_1',
        name: 'Receiver Device',
        transport: TransferTransport.wifiDirect,
        signalStrength: 80,
      );
    });

    tearDown(() async {
      await channel.dispose();
    });

    test('should encrypt session transfer package by default', () async {
      final result = await service.sendSession(
        peer: peer,
        currentTrack: track,
        positionMs: 45000,
        isPlaying: true,
        queueIds: ['track_1', 'track_2'],
      );

      expect(result.success, isTrue);
      expect(channel.lastSentPayload, isNotNull);
      // Ciphertext should not be plaintext JSON, and should be long enough to contain GCM tags/IV
      expect(channel.lastSentPayload, isNot(contains('Song One')));
    });

    test('should decrypt session transfer package successfully', () async {
      final stream = service.listenForIncomingSessions();

      final expectFuture = expectLater(
        stream,
        emits(
          predicate<SessionTransferResult>((res) {
            return res.success &&
                res.token != null &&
                res.token!.currentTrack.title == 'Song One' &&
                res.token!.positionMs == 45000;
          }),
        ),
      );

      // Build and encrypt a token to simulate incoming
      final token = PlaybackSessionToken(
        tokenId: 'token_123',
        deviceName: 'Sender Device',
        currentTrack: track,
        positionMs: 45000,
        isPlaying: true,
        queueTrackIds: ['track_1'],
        issuedAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      );

      // We didn't provide any custom encryptor, so both sender & receiver default to AesGcmEncryptor
      // with the base64-encoded development fallback key.
      final fallbackEncryptor = AesGcmEncryptor(
        'mudoo_session_transfer_v1_secure_key',
      );
      final encrypted = fallbackEncryptor.encrypt(token.toJsonString());

      channel.simulateIncomingToken(encrypted);
      await expectFuture;
    });

    test(
      'should support explicit PlaintextEncryptor if provided for testing',
      () async {
        final plaintextService = SessionTransferService(
          channel: channel,
          encryptor: const PlaintextEncryptor(),
          deviceName: 'Plaintext Sender',
        );

        final result = await plaintextService.sendSession(
          peer: peer,
          currentTrack: track,
          positionMs: 15000,
          isPlaying: false,
          queueIds: ['track_1'],
        );

        expect(result.success, isTrue);
        expect(channel.lastSentPayload, isNotNull);
        expect(channel.lastSentPayload, contains('Song One')); // Plaintext JSON contains raw data
      },
    );
  });
}
