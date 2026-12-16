// cspell:disable
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../logger.dart';

/// =====================================================
/// SECURE KEY PROVIDER
/// =====================================================
///
/// Provides the symmetric secret used by `LocalShareService` to encrypt
/// locally-shared content (`.mudoo` files / QR payloads).
///
/// SECURITY MODEL
/// -----------------------------------------------------
/// This secret is NOT a per-user or per-device secret: it MUST be
/// identical across every installation of Mudoo, because the entire
/// point of Local Share is that a `.mudoo` file (or QR code) produced
/// on device A must be decryptable on device B, with NO server and NO
/// internet connection involved. There is no way to make this secret
/// device-specific without breaking that feature.
///
/// Given that constraint, this class does not attempt to make the
/// secret physically "unextractable" from the compiled app — that is
/// cryptographically impossible for a shared symmetric secret embedded
/// in a distributed binary, whether it is a string literal or a
/// `--dart-define` value baked in at compile time. What this class DOES
/// fix is the actual vulnerability reported by Sentinel:
///   - The secret no longer lives in the Dart source code.
///   - The secret no longer lives in the Git repository / history.
///   - The secret is injected at build time via `--dart-define`, so it
///     can be rotated per release/signing key without a code change.
///   - Release builds FAIL CLOSED: if no secret was injected at build
///     time, the app refuses to encrypt/decrypt rather than silently
///     falling back to a weak, guessable default.
///
/// See `SECURITY_LOCAL_SHARE_KEY_MANAGEMENT.md` for the full writeup,
/// including the residual risk that remains for this class of feature.
class SecureKeyProvider {
  SecureKeyProvider._();

  /// Injected at build time, e.g.:
  ///   flutter build apk --dart-define=MUDOO_SHARE_SECRET=<random-secret>
  ///
  /// MUST be provided by the release build pipeline (CI/CD secret store).
  /// MUST NEVER be committed to source control or documentation.
  ///
  /// The secret MUST be a high-entropy, randomly-generated value — NOT a
  /// human-chosen passphrase. This class only hashes it once (SHA-256) to
  /// derive the AES key; it does not run a slow password-hardening KDF
  /// (PBKDF2/Argon2id/scrypt), because that is only useful to protect
  /// low-entropy, human-guessable secrets. Generate a suitable secret with:
  ///   openssl rand -hex 32
  static const String _buildTimeSecret = String.fromEnvironment(
    'MUDOO_SHARE_SECRET',
  );

  /// Minimum accepted length for [_buildTimeSecret], in characters.
  ///
  /// This is a coarse sanity check, not a true entropy measurement — it
  /// exists solely to reject obviously weak values (e.g. `"1234"` or
  /// `"password"`) that would otherwise defeat the purpose of moving the
  /// secret out of source control. A properly generated secret (e.g.
  /// `openssl rand -hex 32`, 64 hex characters) comfortably exceeds this.
  static const int _minSecretLength = 32;

  /// Used ONLY when running in a non-release build (debug/profile/test)
  /// and no build-time secret was provided. Clearly marked as insecure
  /// and structurally impossible to reach in release builds — see
  /// [_resolveRawSecret].
  static const String _debugOnlyFallbackSecret =
      'DEBUG_ONLY_INSECURE_MUDOO_SHARE_SECRET_DO_NOT_SHIP';

  static String? _cachedRawSecret;

  /// Resolves the raw configured secret, caching the result.
  ///
  /// Throws a [StateError] in release builds when:
  ///   - no secret was injected at build time, OR
  ///   - the injected secret is shorter than [_minSecretLength] characters.
  ///
  /// Both are fail-closed checks — the app will not silently run with a
  /// missing or obviously-weak secret in production.
  static String _resolveRawSecret() {
    final cached = _cachedRawSecret;
    if (cached != null) return cached;

    if (_buildTimeSecret.isNotEmpty) {
      if (_buildTimeSecret.length < _minSecretLength) {
        if (kReleaseMode) {
          throw StateError(
            'MUDOO_SHARE_SECRET is too short (${_buildTimeSecret.length} '
            'characters, minimum $_minSecretLength required). Generate a '
            'high-entropy random secret, e.g.: openssl rand -hex 32',
          );
        }
        Logger.warning(
          'MUDOO_SHARE_SECRET is shorter than the recommended '
          '$_minSecretLength characters. This is only tolerated outside '
          'release builds — generate a proper secret with, e.g.: '
          'openssl rand -hex 32',
          'SecureKeyProvider',
        );
      }
      _cachedRawSecret = _buildTimeSecret;
      return _buildTimeSecret;
    }

    if (kReleaseMode) {
      throw StateError(
        'MUDOO_SHARE_SECRET was not provided at build time. Release '
        'builds must be compiled with '
        '--dart-define=MUDOO_SHARE_SECRET=<secret> to enable Local Share '
        'encryption. Refusing to fall back to an insecure default. '
        'Generate a secret with, e.g.: openssl rand -hex 32',
      );
    }

    Logger.warning(
      'MUDOO_SHARE_SECRET not set — using debug-only fallback secret. '
      'This fallback is unreachable in release builds.',
      'SecureKeyProvider',
    );
    _cachedRawSecret = _debugOnlyFallbackSecret;
    return _debugOnlyFallbackSecret;
  }

  /// Derives a 32-byte (256-bit) AES key from the configured secret via
  /// SHA-256, so the raw secret's length/entropy never leaks directly
  /// into key material and the key is always exactly AES-256 sized.
  ///
  /// [salt] namespaces the derived key per use-case so the same build
  /// secret can safely be reused for unrelated purposes in the future
  /// without key reuse across contexts.
  static List<int> deriveAes256Key({String salt = 'mudoo.local_share.v2'}) {
    final raw = _resolveRawSecret();
    final digest = sha256.convert(utf8.encode('$raw::$salt'));
    return digest.bytes;
  }

  /// Test-only hook to reset the cached secret between test cases.
  @visibleForTesting
  static void resetForTesting() {
    _cachedRawSecret = null;
  }
}
