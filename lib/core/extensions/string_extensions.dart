// cspell:disable
/// ============================================================
/// STRING EXTENSIONS — Utility helpers for audio metadata
/// ============================================================
extension StringUtils on String {
  /// True if the string is null-equivalent (empty after trim).
  bool get isBlank => trim().isEmpty;

  /// Capitalise the first letter, leave the rest unchanged.
  String get capitalised {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }

  /// Title-case: capitalise every word.
  String get titleCase => split(' ').map((w) => w.capitalised).join(' ');

  /// Truncate to [maxLength] chars and append [ellipsis].
  String truncate(int maxLength, {String ellipsis = '…'}) {
    if (length <= maxLength) return this;
    return '${substring(0, maxLength)}$ellipsis';
  }

  /// Remove leading/trailing double-quotes.
  String get unquoted => replaceAll('"', '');

  /// True if this string represents a valid audio file extension.
  bool get isAudioExtension {
    const exts = <String>[
      '.mp3',
      '.flac',
      '.m4a',
      '.aac',
      '.ogg',
      '.opus',
      '.wav',
      '.wma',
    ];
    return exts.contains(toLowerCase());
  }

  /// Extract the filename (without extension) from a full path.
  String get fileBaseName {
    final name = split('/').last.split(r'\').last;
    final dot = name.lastIndexOf('.');
    return dot >= 0 ? name.substring(0, dot) : name;
  }

  /// True if this string looks like an http(s) URL.
  bool get isUrl => startsWith('http://') || startsWith('https://');
}

extension NullableStringUtils on String? {
  /// Returns this value or [fallback] if null or blank.
  String orDefault(String fallback) {
    final v = this;
    return (v == null || v.trim().isEmpty) ? fallback : v;
  }

  /// True when the nullable string is null or empty.
  bool get isNullOrBlank {
    final v = this;
    return v == null || v.trim().isEmpty;
  }
}
