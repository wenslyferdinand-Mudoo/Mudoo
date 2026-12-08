/// Identifies WhatsApp voice-note filenames without changing source files.
///
/// WhatsApp voice notes commonly use names such as
/// `AUD-20231206-WA0022.opus`. Keep this classifier deliberately strict:
/// regular music files and arbitrary files beginning with "AUD-" must not be
/// silently moved into the WhatsApp voice-note collection.
class WhatsAppVoiceNoteClassifier {
  WhatsAppVoiceNoteClassifier._();

  static final RegExp _voiceNoteName = RegExp(
    r'^AUD-[A-Z0-9]+-WA[0-9]+(?:\\.[A-Z0-9]+)?$',
    caseSensitive: false,
  );

  static const Set<String> _audioExtensions = {
    '.mp3',
    '.m4a',
    '.aac',
    '.flac',
    '.wav',
    '.ogg',
    '.opus',
  };

  /// Returns true when [path] has the WhatsApp voice-note naming pattern.
  ///
  /// The path is not required to be inside a WhatsApp folder because Android
  /// users may move or restore voice notes. The distinctive filename pattern
  /// is the primary signal; a supported audio extension is enforced whenever
  /// an extension is present.
  static bool isVoiceNotePath(String path) {
    final normalizedPath = path.replaceAll('\\\\', '/');
    final fileName = normalizedPath.split('/').last.trim();
    if (fileName.isEmpty || !_voiceNoteName.hasMatch(fileName)) {
      return false;
    }

    final dot = fileName.lastIndexOf('.');
    if (dot < 0) return true;

    final extension = fileName.substring(dot).toLowerCase();
    return _audioExtensions.contains(extension);
  }
}
