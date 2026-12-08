import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/utils/whatsapp_voice_note_classifier.dart';

void main() {
  group('WhatsAppVoiceNoteClassifier', () {
    test('recognizes the documented WhatsApp voice-note filename', () {
      expect(
        WhatsAppVoiceNoteClassifier.isVoiceNotePath(
          '/storage/emulated/0/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Audio/Private/AUD-20231206-WA0022.opus',
        ),
        isTrue,
      );
    });

    test('recognizes moved voice notes and names without extensions', () {
      expect(
        WhatsAppVoiceNoteClassifier.isVoiceNotePath(
          r'C:\Music\AUD-20240131-WA1234.m4a',
        ),
        isTrue,
      );
      expect(
        WhatsAppVoiceNoteClassifier.isVoiceNotePath(
          '/storage/emulated/0/Download/AUD-20240131-WA1234',
        ),
        isTrue,
      );
    });

    test('is case-insensitive', () {
      expect(
        WhatsAppVoiceNoteClassifier.isVoiceNotePath(
          '/WhatsApp Audio/aud-20231206-wa0022.OPUS',
        ),
        isTrue,
      );
    });

    test('rejects ordinary music filenames', () {
      expect(
        WhatsAppVoiceNoteClassifier.isVoiceNotePath('/Music/track-01.mp3'),
        isFalse,
      );
      expect(
        WhatsAppVoiceNoteClassifier.isVoiceNotePath('/Music/AUD-20231206.mp3'),
        isFalse,
      );
    });

    test('rejects malformed AUD names', () {
      expect(
        WhatsAppVoiceNoteClassifier.isVoiceNotePath('/WhatsApp Audio/AUD-.opus'),
        isFalse,
      );
      expect(
        WhatsAppVoiceNoteClassifier.isVoiceNotePath(
          '/WhatsApp Audio/AUD-20231206-WA.opus',
        ),
        isFalse,
      );
      expect(
        WhatsAppVoiceNoteClassifier.isVoiceNotePath(
          '/WhatsApp Audio/AUD-20231206-WA0022-extra.opus',
        ),
        isFalse,
      );
    });

    test('rejects unsupported extensions', () {
      expect(
        WhatsAppVoiceNoteClassifier.isVoiceNotePath(
          '/WhatsApp Audio/AUD-20231206-WA0022.txt',
        ),
        isFalse,
      );
    });

    test('handles paths ending in a filename without a directory', () {
      expect(
        WhatsAppVoiceNoteClassifier.isVoiceNotePath('AUD-20231206-WA0022.opus'),
        isTrue,
      );
    });
  });
}
