import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/features/fingerprint/services/audio_processor.dart';

/// Fingerprinting is disabled (it never produced data: audio_decoder's
/// MethodChannel is unusable in a compute() isolate). These tests prove the
/// disabled path costs nothing: no file access, no decoder call, no memory.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  final channelCalls = <String>[];

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('fp_disabled');
    channelCalls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('audio_decoder'), (call) async {
      channelCalls.add(call.method);
      return null;
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('audio_decoder'), null);
    if (tmp.existsSync()) await tmp.delete(recursive: true);
  });

  test('fingerprintFile returns null without touching the filesystem '
      'or the audio_decoder channel', () async {
    final f = File('${tmp.path}/song.mp3')..writeAsBytesSync(List<int>.filled(4096, 7));
    final created = <String>[];
    final result = await IOOverrides.runZoned(
      () => AudioProcessor.fingerprintFile(f.path),
      createFile: (path) {
        created.add(path);
        return File(path);
      },
    );
    expect(result, isNull);
    expect(created, isEmpty, reason: 'no File may be created for the path');
    expect(channelCalls, isEmpty, reason: 'no audio_decoder call');
  });

  test('fingerprintBatch yields no entries and reads nothing', () async {
    final paths = <String>[];
    for (var i = 0; i < 3; i++) {
      final f = File('${tmp.path}/s$i.mp3')..writeAsBytesSync(List<int>.filled(1024, i));
      paths.add(f.path);
    }
    expect(await AudioProcessor.fingerprintBatch(paths), isEmpty);
    expect(channelCalls, isEmpty);
  });

  test('a 192 MiB file is not loaded: peak RSS does not grow '
      '(isolates included)', () async {
    const mib = 1024 * 1024;
    final f = File('${tmp.path}/big.mp3');
    final sink = f.openWrite();
    final block = List<int>.generate(mib, (i) => (i ^ (i >> 8)) & 0xff);
    for (var i = 0; i < 192; i++) {
      sink.add(block);
    }
    await sink.close();
    expect(await f.length(), 192 * mib);

    final before = ProcessInfo.maxRss;
    final result = await AudioProcessor.fingerprintFile(f.path);
    final growth = ProcessInfo.maxRss - before;

    // ignore: avoid_print
    print('peak RSS growth during fingerprintFile: ${growth ~/ mib} MiB');
    expect(result, isNull);
    expect(growth, lessThan(32 * mib),
        reason: 'the whole file must not be read into memory');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
