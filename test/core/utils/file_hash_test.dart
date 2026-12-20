import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/utils/file_hash.dart';

class _Collector implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}

void main() {
  late Directory tmp;

  setUp(() async => tmp = await Directory.systemTemp.createTemp('file_hash'));
  tearDown(() async {
    if (tmp.existsSync()) await tmp.delete(recursive: true);
  });

  test('md5OfFile equals the legacy md5.convert(readAsBytes) on chunk boundaries',
      () async {
    for (final size in [0, 1, 65535, 65536, 65537, 5 * 1024 * 1024 + 3]) {
      final f = File('${tmp.path}/s$size.bin');
      await f.writeAsBytes(List<int>.generate(size, (i) => (i * 31 + 7) & 0xff));
      expect(
        await FileHash.md5OfFile(f),
        md5.convert(await f.readAsBytes()).toString(),
        reason: 'size $size',
      );
    }
  });

  test('md5OfFile rejects missing files and directories', () async {
    await expectLater(
      FileHash.md5OfFile(File('${tmp.path}/absent.mp3')),
      throwsA(isA<FileSystemException>()),
    );
    await expectLater(FileHash.md5OfFile(File(tmp.path)), throwsA(anything));
  });

  test('md5OfFile hashes a readable file then throws once it is deleted',
      () async {
    final f = File('${tmp.path}/vanish.bin');
    await f.writeAsBytes(List<int>.filled(1024, 1));
    final digest = await FileHash.md5OfFile(f);
    expect(digest, md5.convert(List<int>.filled(1024, 1)).toString());
    await f.delete();
    await expectLater(FileHash.md5OfFile(f), throwsA(anything));
  });

  test('fallback is MD5 of path:size:modifiedMs, deterministic and path-bound',
      () {
    final h = FileHash.fallback(path: '/m/a.mp3', size: 42, modifiedMs: 1000);
    expect(h, md5.convert('/m/a.mp3:42:1000'.codeUnits).toString());
    expect(h, FileHash.fallback(path: '/m/a.mp3', size: 42, modifiedMs: 1000));
    expect(h, isNot(FileHash.fallback(path: '/m/b.mp3', size: 42, modifiedMs: 1000)));
    expect(h, isNot(FileHash.fallback(path: '/m/a.mp3', size: 42, modifiedMs: 1001)));
  });

  test('streaming hash keeps peak RSS far below the file size, '
      'unlike readAsBytes (same digest)', () async {
    const mib = 1024 * 1024;
    const sizeMib = 192;
    final f = File('${tmp.path}/big.bin');
    final sink = f.openWrite();
    final block = List<int>.generate(mib, (i) => (i ^ (i >> 8)) & 0xff);
    final reference = _Collector();
    final refSink = md5.startChunkedConversion(reference);
    for (var i = 0; i < sizeMib; i++) {
      sink.add(block);
      refSink.add(block);
    }
    await sink.close();
    refSink.close();
    expect(await f.length(), sizeMib * mib);

    final baseline = ProcessInfo.maxRss;
    final streamed = await FileHash.md5OfFile(f);
    final streamDelta = ProcessInfo.maxRss - baseline;

    final afterStream = ProcessInfo.maxRss;
    final legacy = md5.convert(await f.readAsBytes()).toString();
    final legacyDelta = ProcessInfo.maxRss - afterStream;

    // ignore: avoid_print
    print('peak RSS growth — streaming: ${streamDelta ~/ mib} MiB, '
        'readAsBytes: ${legacyDelta ~/ mib} MiB (file: $sizeMib MiB)');
    expect(streamed, reference.value.toString());
    expect(legacy, streamed);
    expect(streamDelta, lessThan(sizeMib ~/ 3 * mib),
        reason: 'streaming must not hold the whole file');
    expect(legacyDelta, greaterThan(streamDelta),
        reason: 'readAsBytes baseline must cost more than streaming');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
