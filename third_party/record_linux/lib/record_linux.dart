import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:record_platform_interface/record_platform_interface.dart';

const _fmediaBin = 'fmedia';
const _pipeProcName = 'record_linux';

class RecordLinux extends RecordPlatform {
  static void registerWith() {
    RecordPlatform.instance = RecordLinux();
  }

  RecordState _state = RecordState.stop;
  String? _path;
  StreamController<RecordState>? _stateStreamCtrl;

  @override
  Future<void> create(String recorderId) async {}

  @override
  Future<void> dispose(String recorderId) {
    _stateStreamCtrl?.close();
    return stop(recorderId);
  }

  @override
  Future<Amplitude> getAmplitude(String recorderId) {
    return Future.value(Amplitude(current: -160.0, max: -160.0));
  }

  @override
  Future<bool> hasPermission(String recorderId, {bool request = true}) {
    // Desktop Linux does not require runtime microphone permissions. The optional
    // [request] flag is ignored to keep compatibility with the contract.
    return Future.value(true);
  }

  @override
  Future<bool> isEncoderSupported(String recorderId, AudioEncoder encoder) async {
    switch (encoder) {
      case AudioEncoder.aacLc:
      case AudioEncoder.aacHe:
      case AudioEncoder.flac:
      case AudioEncoder.opus:
      case AudioEncoder.wav:
        return true;
      default:
        return false;
    }
  }

  @override
  Future<bool> isPaused(String recorderId) {
    return Future.value(_state == RecordState.pause);
  }

  @override
  Future<bool> isRecording(String recorderId) {
    return Future.value(_state == RecordState.record);
  }

  @override
  Future<void> pause(String recorderId) async {
    if (_state == RecordState.record) {
      await _callFMedia(['--globcmd=pause'], recorderId: recorderId);
      _updateState(RecordState.pause);
    }
  }

  @override
  Future<void> resume(String recorderId) async {
    if (_state == RecordState.pause) {
      await _callFMedia(['--globcmd=unpause'], recorderId: recorderId);
      _updateState(RecordState.record);
    }
  }

  @override
  Future<void> start(
    String recorderId,
    RecordConfig config, {
    required String path,
  }) async {
    await stop(recorderId);

    final file = File(path);
    if (file.existsSync()) await file.delete();

    final supported = await isEncoderSupported(recorderId, config.encoder);
    if (!supported) {
      throw Exception('${config.encoder} is not supported.');
    }

    String numChannels;
    if (config.numChannels == 6) {
      numChannels = '5.1';
    } else if (config.numChannels == 8) {
      numChannels = '7.1';
    } else if (config.numChannels == 1 || config.numChannels == 2) {
      numChannels = config.numChannels.toString();
    } else {
      throw Exception('${config.numChannels} config is not supported.');
    }

    await _callFMedia(
      [
        '--notui',
        '--background',
        '--record',
        '--out=$path',
        '--rate=${config.sampleRate}',
        '--channels=$numChannels',
        '--globcmd=listen',
        '--gain=6.0',
        if (config.device != null) '--dev-capture=${config.device!.id}',
        ..._getEncoderSettings(config.encoder, config.bitRate),
      ],
      onStarted: () {
        _path = path;
        _updateState(RecordState.record);
      },
      consumeOutput: false,
      recorderId: recorderId,
    );
  }

  @override
  Future<Stream<Uint8List>> startStream(
    String recorderId,
    RecordConfig config,
  ) async {
    // Streaming is not supported on the Linux implementation. Returning an
    // empty stream keeps the platform contract while preventing crashes.
    return const Stream.empty();
  }

  @override
  Future<String?> stop(String recorderId) async {
    final path = _path;

    await _callFMedia(['--globcmd=stop'], recorderId: recorderId);
    await _callFMedia(['--globcmd=quit'], recorderId: recorderId);

    _updateState(RecordState.stop);

    return path;
  }

  @override
  Future<void> cancel(String recorderId) async {
    final path = await stop(recorderId);

    if (path != null) {
      final file = File(path);

      if (file.existsSync()) {
        file.deleteSync();
      }
    }
  }

  @override
  Future<List<InputDevice>> listInputDevices(String recorderId) async {
    final outStreamCtrl = StreamController<List<int>>();

    final out = <String>[];
    outStreamCtrl.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((chunk) {
      out.add(chunk);
    });

    try {
      await _callFMedia(['--list-dev'],
          recorderId: '', outStreamCtrl: outStreamCtrl);

      return _listInputDevices(recorderId, out);
    } finally {
      await outStreamCtrl.close();
    }
  }

  @override
  Stream<RecordState> onStateChanged(String recorderId) {
    _stateStreamCtrl ??= StreamController(
      onCancel: () {
        _stateStreamCtrl?.close();
        _stateStreamCtrl = null;
      },
    );

    return _stateStreamCtrl!.stream;
  }

  List<String> _getEncoderSettings(AudioEncoder encoder, int bitRate) {
    switch (encoder) {
      case AudioEncoder.aacLc:
        return ['--aac-profile=LC', ..._getAacQuality(bitRate)];
      case AudioEncoder.aacHe:
        return ['--aac-profile=HEv2', ..._getAacQuality(bitRate)];
      case AudioEncoder.flac:
        return ['--flac-compression=6', '--format=int16'];
      case AudioEncoder.opus:
        final rate = (bitRate ~/ 1000).clamp(6, 510);
        return ['--opus-bitrate=$rate'];
      case AudioEncoder.wav:
        return ['--format=int16'];
      default:
        throw UnimplementedError('${encoder.name} encoder not supported');
    }
  }

  List<String> _getAacQuality(int bitRate) {
    if (bitRate <= 0) return const [];

    if (bitRate < 64000) return const ['--aac-bitrate=64'];
    if (bitRate < 96000) return const ['--aac-bitrate=96'];
    if (bitRate < 128000) return const ['--aac-bitrate=128'];
    if (bitRate < 192000) return const ['--aac-bitrate=192'];
    if (bitRate < 256000) return const ['--aac-bitrate=256'];
    return const ['--aac-bitrate=320'];
  }

  Future<void> _callFMedia(
    List<String> args, {
    required String recorderId,
    void Function()? onStarted,
    bool consumeOutput = true,
    StreamController<List<int>>? outStreamCtrl,
  }) async {
    final commandArgs = [
      '--globcmd.pipe-name=$_pipeProcName$recorderId',
      ...args,
    ];

    try {
      final process = await Process.start(_fmediaBin, commandArgs);

      if (consumeOutput) {
        final stdoutController = outStreamCtrl ?? StreamController<List<int>>();
        if (outStreamCtrl == null) {
          stdoutController.stream.listen((_) {});
        }
        final stderrController = StreamController<List<int>>();
        stderrController.stream.listen((_) {});

        await Future.wait([
          stdoutController.addStream(process.stdout),
          stderrController.addStream(process.stderr),
        ]);

        if (outStreamCtrl == null) {
          await stdoutController.close();
        }
        await stderrController.close();
      } else {
        if (outStreamCtrl != null) {
          process.stdout.listen(outStreamCtrl.add);
        } else {
          unawaited(process.stdout.drain<void>());
        }
        unawaited(process.stderr.drain<void>());
      }

      onStarted?.call();
    } catch (e) {
      debugPrint('Failed to start $_fmediaBin: $e');
    }
  }

  void _updateState(RecordState state) {
    _state = state;
    _stateStreamCtrl?.add(state);
  }

  List<InputDevice> _listInputDevices(String recorderId, List<String> out) {
    final devices = <InputDevice>[];
    final regexp = RegExp(r'^(.+):\s+(.+)');
    for (final line in out) {
      final match = regexp.firstMatch(line);
      if (match != null) {
        devices.add(InputDevice(
          id: match.group(1) ?? '',
          label: match.group(2) ?? '',
        ));
      }
    }
    return devices;
  }
}
