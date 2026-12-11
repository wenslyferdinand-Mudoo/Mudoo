import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as encrypt_pkg;
import '../logger.dart';

/// Standard interface for cryptographic operations in Mudoo.
abstract class MudooEncryptor {
  String encrypt(String plaintext);
  String decrypt(String ciphertext);
}

/// Secure AES-256-GCM encryptor.
///
/// Uses a 256-bit key and 96-bit (12-byte) IV.
/// The IV is prepended to the ciphertext for transport.
///
/// Two APIs are exposed:
/// - String-based ([encrypt]/[decrypt], via [MudooEncryptor]) — base64
///   IV+ciphertext concatenation. Used by `SessionTransferService`.
/// - Byte-based ([encryptBytes]/[decryptBytes]) — raw IV+ciphertext bytes,
///   no base64 overhead. Used by `LocalShareService`'s versioned wire
///   format (magic header owned by the caller, not by this class).
class AesGcmEncryptor implements MudooEncryptor {
  final encrypt_pkg.Key key;

  /// Creates an encryptor using a SHA-256 hash of [keyString] as the AES-256 key.
  AesGcmEncryptor(String keyString)
      : key = encrypt_pkg.Key(
          Uint8List.fromList(sha256.convert(utf8.encode(keyString)).bytes),
        );

  /// Creates an encryptor from an already-derived 256-bit key.
  ///
  /// Use this when the key material has already been derived elsewhere
  /// (e.g. [SecureKeyProvider.deriveAes256Key], which is already a
  /// namespaced SHA-256 digest) — avoids re-hashing already-derived key
  /// bytes as if they were a raw passphrase string.
  AesGcmEncryptor.fromKeyBytes(List<int> keyBytes)
      : key = encrypt_pkg.Key(Uint8List.fromList(keyBytes));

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
      Logger.error('AesGcmEncryptor: decryption failed', 'CRYPTO', e);
      rethrow;
    }
  }

  /// Encrypts [plaintextBytes], returning raw `IV(12 bytes) + ciphertext+tag`
  /// bytes (no base64). The caller owns any additional wire-format framing
  /// (e.g. a magic/version header).
  Uint8List encryptBytes(Uint8List plaintextBytes) {
    final iv = encrypt_pkg.IV.fromSecureRandom(12);
    final encrypter = encrypt_pkg.Encrypter(
      encrypt_pkg.AES(key, mode: encrypt_pkg.AESMode.gcm),
    );
    final encrypted = encrypter.encryptBytes(plaintextBytes, iv: iv);
    return Uint8List.fromList([...iv.bytes, ...encrypted.bytes]);
  }

  /// Decrypts a raw `IV(12 bytes) + ciphertext+tag` blob produced by
  /// [encryptBytes]. Throws [FormatException] if too short, or an
  /// authentication exception if the GCM tag doesn't verify (tampered,
  /// corrupted, or wrong key).
  Uint8List decryptBytes(Uint8List ivAndCipherBytes) {
    const ivLength = 12;
    if (ivAndCipherBytes.length <= ivLength) {
      throw const FormatException('Invalid payload: too short');
    }

    final ivBytes = ivAndCipherBytes.sublist(0, ivLength);
    final cipherBytes = ivAndCipherBytes.sublist(ivLength);

    final iv = encrypt_pkg.IV(Uint8List.fromList(ivBytes));
    final encrypter = encrypt_pkg.Encrypter(
      encrypt_pkg.AES(key, mode: encrypt_pkg.AESMode.gcm),
    );

    final decrypted = encrypter.decryptBytes(
      encrypt_pkg.Encrypted(Uint8List.fromList(cipherBytes)),
      iv: iv,
    );
    return Uint8List.fromList(decrypted);
  }
}
