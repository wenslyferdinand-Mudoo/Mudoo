import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as encrypt_pkg;
import '../../utils/logger.dart';

/// Abstract encryption interface.
abstract class SessionTokenEncryptor {
  String encrypt(String plaintext);
  String decrypt(String ciphertext);
}

/// No-op encryptor for development / testing.
/// Deprecated: Use [AesGcmEncryptor] for production.
class PlaintextEncryptor implements SessionTokenEncryptor {
  const PlaintextEncryptor();

  @override
  String encrypt(String plaintext) => plaintext;

  @override
  String decrypt(String ciphertext) => ciphertext;
}

/// Secure AES-256-GCM encryptor for session tokens and local sharing.
///
/// Uses a 256-bit key and 96-bit (12-byte) IV.
/// The IV is prepended to the ciphertext for transport.
class AesGcmEncryptor implements SessionTokenEncryptor {
  final encrypt_pkg.Key key;

  /// Creates an encryptor using a SHA-256 hash of [keyString] as the AES-256 key.
  AesGcmEncryptor(String keyString)
      : key = encrypt_pkg.Key(
          Uint8List.fromList(sha256.convert(utf8.encode(keyString)).bytes),
        );

  @override
  String encrypt(String plaintext) {
    // 12 bytes is the standard IV size for GCM
    final iv = encrypt_pkg.IV.fromSecureRandom(12);
    final encrypter = encrypt_pkg.Encrypter(
      encrypt_pkg.AES(key, mode: encrypt_pkg.AESMode.gcm),
    );
    final encrypted = encrypter.encrypt(plaintext, iv: iv);

    // Prepend IV (base64, 16 chars) to ciphertext
    return iv.base64 + encrypted.base64;
  }

  @override
  String decrypt(String ciphertext) {
    try {
      if (ciphertext.length < 16) {
        throw const FormatException('Invalid ciphertext: too short');
      }

      // Extract 12-byte IV (16 base64 chars)
      final ivBase64 = ciphertext.substring(0, 16);
      final encryptedBase64 = ciphertext.substring(16);

      final iv = encrypt_pkg.IV.fromBase64(ivBase64);
      final encrypter = encrypt_pkg.Encrypter(
        encrypt_pkg.AES(key, mode: encrypt_pkg.AESMode.gcm),
      );

      return encrypter.decrypt64(encryptedBase64, iv: iv);
    } catch (e) {
      Logger.error('AesGcmEncryptor: decryption failed', error: e);
      rethrow;
    }
  }
}
