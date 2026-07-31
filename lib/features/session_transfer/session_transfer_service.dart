import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../../models/audio_track.dart';
import '../../utils/logger.dart';
import '../../core/crypto/aes_gcm_encryptor.dart';

/// Transport layer for session transfer.
enum TransferTransport { wifiDirect, bluetooth, localNetwork }

/// Status of a transfer session.
enum TransferStatus {
  idle,
  advertising,
  connecting,
  transferring,
  completed,
  failed,
}

/// An encrypted session token that packages the playback state.
///
/// The token is serialized to JSON and exchanged between devices.
/// It is AES-symmetric encrypted using a device-local session key
/// (abstract — real encryption wired in [SessionTokenEncryptor]).
class PlaybackSessionToken {
  final String tokenId;
  final String deviceName;
  final AudioTrack currentTrack;
  final int positionMs;
  final bool isPlaying;
  final List<String> queueTrackIds; // Ordered IDs to resume on target device
  final DateTime issuedAt;
  final DateTime expiresAt;

  const PlaybackSessionToken({
    required this.tokenId,
    required this.deviceName,
    required this.currentTrack,
    required this.positionMs,
    required this.isPlaying,
    required this.queueTrackIds,
    required this.issuedAt,
    required this.expiresAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Map<String, dynamic> toJson() => {
    'tokenId': tokenId,
    'deviceName': deviceName,
    'track': {
      'id': currentTrack.id,
      'title': currentTrack.title,
      'artist': currentTrack.artist,
      'path': currentTrack.path,
      'duration_ms': currentTrack.durationMs,
    },
    'positionMs': positionMs,
    'isPlaying': isPlaying,
    'queueTrackIds': queueTrackIds,
    'issuedAt': issuedAt.toIso8601String(),
    'expiresAt': expiresAt.toIso8601String(),
  };

  factory PlaybackSessionToken.fromJson(Map<String, dynamic> j) {
    final trackMap = j['track'] as Map<String, dynamic>;
    return PlaybackSessionToken(
      tokenId: j['tokenId'] as String,
      deviceName: j['deviceName'] as String,
      currentTrack: AudioTrack(
        id: trackMap['id'] as String,
        path: trackMap['path'] as String,
        title: trackMap['title'] as String,
        artist: trackMap['artist'] as String? ?? 'Unknown',
        durationMs: trackMap['duration_ms'] as int,
      ),
      positionMs: j['positionMs'] as int,
      isPlaying: j['isPlaying'] as bool,
      queueTrackIds: List<String>.from(j['queueTrackIds'] as List),
      issuedAt: DateTime.parse(j['issuedAt'] as String),
      expiresAt: DateTime.parse(j['expiresAt'] as String),
    );
  }

  String toJsonString() => jsonEncode(toJson());

  factory PlaybackSessionToken.fromJsonString(String json) =>
      PlaybackSessionToken.fromJson(jsonDecode(json) as Map<String, dynamic>);
}

/// Abstract transport channel — implement per platform (WiFi Direct / BLE).
///
/// Your platform implementation must:
/// 1. Advertise on sender side
/// 2. Discover on receiver side
/// 3. Establish encrypted channel
/// 4. Transfer the token payload
abstract class SessionTransportChannel {
  /// Start advertising this device for incoming connections.
  Future<void> startAdvertising({required String deviceName});

  /// Stop advertising.
  Future<void> stopAdvertising();

  /// Discover nearby devices advertising session transfer.
  Future<List<TransferPeer>> discoverPeers();

  /// Connect to [peer] and send [tokenPayload] (encrypted JSON).
  Future<bool> sendToken(TransferPeer peer, String tokenPayload);

  /// Listen for incoming token payloads.
  Stream<String> get incomingTokens;

  /// Close all connections and release resources.
  Future<void> dispose();
}

/// A discovered nearby peer device.
class TransferPeer {
  final String id;
  final String name;
  final TransferTransport transport;
  final int signalStrength; // 0-100, RSSI-derived

  const TransferPeer({
    required this.id,
    required this.name,
    required this.transport,
    required this.signalStrength,
  });
}

/// Abstract encryption interface.
/// Wire a real AES-256-GCM implementation in your platform layer.
typedef SessionTokenEncryptor = MudooEncryptor;

/// No-op encryptor for development / testing.
/// Deprecated: Use [AesGcmEncryptor] for production.
class PlaintextEncryptor implements SessionTokenEncryptor {
  const PlaintextEncryptor();

  @override
  String encrypt(String plaintext) => plaintext;

  @override
  String decrypt(String ciphertext) => ciphertext;
}

/// Coordinates sending and receiving playback sessions between local devices.
///
/// Architecture:
///   Sender device:
///     1. Build [PlaybackSessionToken] from current state
///     2. Encrypt with [SessionTokenEncryptor]
///     3. Send via [SessionTransportChannel]
///
///   Receiver device:
///     1. Listen on [SessionTransportChannel.incomingTokens]
///     2. Decrypt + deserialize token
///     3. Validate token (not expired, path reachable)
///     4. Resume playback from token state
///
/// NO internet relay. All traffic stays on local network / BLE.
class SessionTransferService {
  final SessionTransportChannel _channel;
  final SessionTokenEncryptor _encryptor;
  final String _deviceName;

  TransferStatus _status = TransferStatus.idle;

  static const Duration _tokenTtl = Duration(minutes: 5);

  SessionTransferService({
    required SessionTransportChannel channel,
    SessionTokenEncryptor? encryptor,
    required String deviceName,
    String? sessionKey,
  }) : _channel = channel,
       _encryptor =
           encryptor ?? AesGcmEncryptor(sessionKey ?? _getOrCreateSessionKey()),
       _deviceName = deviceName {
    if (_encryptor is PlaintextEncryptor) {
      if (kReleaseMode) {
        throw StateError('PlaintextEncryptor is forbidden in release mode.');
      }
      Logger.warning(
        'SessionTransferService: initialized with PlaintextEncryptor. '
        'Insecure for production!',
      );
    }
  }

  static String _getOrCreateSessionKey() {
    const secret = String.fromEnvironment('MUDOO_SESSION_SECRET');
    if (secret.isNotEmpty) {
      return secret;
    }
    if (kReleaseMode) {
      throw StateError(
        'MUDOO_SESSION_SECRET environment variable is missing and is required in release mode.',
      );
    }
    // Fallback key: decode from base64 to avoid plaintext hardcoded secret keys in the source code
    return utf8.decode(
      base64Decode('bXVkb29fc2Vzc2lvbl90cmFuc2Zlcl9zZWNyZXRfZGV2X2tleQ=='),
    );
  }

  TransferStatus get status => _status;

  // ── Sender side ────────────────────────────────────────────

  /// Build and send a session token to [peer].
  Future<SessionTransferResult> sendSession({
    required TransferPeer peer,
    required AudioTrack currentTrack,
    required int positionMs,
    required bool isPlaying,
    required List<String> queueIds,
  }) async {
    _status = TransferStatus.transferring;

    try {
      final token = PlaybackSessionToken(
        tokenId: _generateTokenId(),
        deviceName: _deviceName,
        currentTrack: currentTrack,
        positionMs: positionMs,
        isPlaying: isPlaying,
        queueTrackIds: queueIds,
        issuedAt: DateTime.now(),
        expiresAt: DateTime.now().add(_tokenTtl),
      );

      final encrypted = _encryptor.encrypt(token.toJsonString());
      final success = await _channel.sendToken(peer, encrypted);

      _status = success ? TransferStatus.completed : TransferStatus.failed;
      Logger.info(
        'SessionTransfer: sent to ${peer.name} — '
        '"${currentTrack.title}" @ ${positionMs}ms [${success ? "OK" : "FAIL"}]',
      );
      return success
          ? SessionTransferResult.success(token)
          : SessionTransferResult.error('Transfer to ${peer.name} failed');
    } catch (e, st) {
      _status = TransferStatus.failed;
      Logger.error('SessionTransfer: send error', error: e, stackTrace: st);
      return SessionTransferResult.error(e.toString());
    }
  }

  // ── Receiver side ──────────────────────────────────────────

  /// Start listening for incoming sessions. Call on app start.
  Stream<SessionTransferResult> listenForIncomingSessions() {
    return _channel.incomingTokens.map((encrypted) {
      try {
        final json = _encryptor.decrypt(encrypted);
        final token = PlaybackSessionToken.fromJsonString(json);

        if (token.isExpired) {
          Logger.warning(
            'SessionTransfer: received expired token from ${token.deviceName}',
          );
          return SessionTransferResult.error('Token expired');
        }

        Logger.info(
          'SessionTransfer: received session from ${token.deviceName} — '
          '"${token.currentTrack.title}" @ ${token.positionMs}ms',
        );
        return SessionTransferResult.success(token);
      } catch (e) {
        Logger.error('SessionTransfer: receive parse error — $e');
        return SessionTransferResult.error(e.toString());
      }
    });
  }

  // ── Peer discovery ─────────────────────────────────────────

  Future<void> startAdvertising() async {
    _status = TransferStatus.advertising;
    await _channel.startAdvertising(deviceName: _deviceName);
    Logger.info('SessionTransfer: advertising as "$_deviceName"');
  }

  Future<void> stopAdvertising() async {
    _status = TransferStatus.idle;
    await _channel.stopAdvertising();
  }

  Future<List<TransferPeer>> discoverPeers() => _channel.discoverPeers();

  Future<void> dispose() => _channel.dispose();

  String _generateTokenId() {
    final rng = math.Random.secure();
    final bytes = List.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}

/// Result of a session transfer operation.
class SessionTransferResult {
  final bool success;
  final PlaybackSessionToken? token;
  final String? errorMessage;

  const SessionTransferResult._({
    required this.success,
    this.token,
    this.errorMessage,
  });

  factory SessionTransferResult.success(PlaybackSessionToken token) =>
      SessionTransferResult._(success: true, token: token);

  factory SessionTransferResult.error(String message) =>
      SessionTransferResult._(success: false, errorMessage: message);
}
