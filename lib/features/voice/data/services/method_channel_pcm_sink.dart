import 'dart:async';

import 'package:flutter/services.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/pcm_format.dart';
import '../../domain/services/pcm_audio_sink.dart';

final class MethodChannelPcmSink implements PcmAudioSink {
  MethodChannelPcmSink({
    Duration pollInterval = const Duration(milliseconds: 200),
  }) : _pollInterval = pollInterval;

  static const _control = MethodChannel('com.war2aty.app/voice_audio');
  static const _pcm = BasicMessageChannel<ByteData?>(
    'com.war2aty.app/voice_audio_pcm',
    BinaryCodec(),
  );

  final Duration _pollInterval;
  final _positionController = StreamController<Duration>.broadcast(sync: true);
  Timer? _positionTimer;
  bool _sinkOpen = false;

  @override
  Stream<Duration> get position => _positionController.stream;

  @override
  Future<Result<void, AppFailure>> open(PcmFormat format) async {
    try {
      final ok = await _control.invokeMethod<bool>('open', {
        'sampleRate': format.sampleRate,
        'channels': format.channels,
        'bitsPerSample': format.bitsPerSample,
      });
      if (ok != true) return const Err(AudioPlaybackFailure());
      _sinkOpen = true;
      _startPositionPolling();
      return const Ok(null);
    } on MissingPluginException {
      return const Err(AudioPlaybackFailure());
    } on PlatformException {
      return const Err(AudioPlaybackFailure());
    }
  }

  @override
  Future<void> write(Uint8List chunk) async {
    if (!_sinkOpen) return;
    await _pcm.send(
      chunk.buffer.asByteData(chunk.offsetInBytes, chunk.lengthInBytes),
    );
  }

  @override
  Future<void> pause() async {
    try {
      await _control.invokeMethod<void>('pause');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Future<void> resume() async {
    try {
      await _control.invokeMethod<void>('resume');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Future<void> setSpeed(double multiplier) async {
    try {
      await _control.invokeMethod<void>('setSpeed', {'speed': multiplier});
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Future<Duration> stop() async {
    _sinkOpen = false;
    _stopPositionPolling();
    try {
      final us = await _control.invokeMethod<int>('stop');
      final duration = Duration(microseconds: us ?? 0);
      _positionController.add(duration);
      return duration;
    } on MissingPluginException {
      return Duration.zero;
    } on PlatformException {
      return Duration.zero;
    }
  }

  void _startPositionPolling() {
    _stopPositionPolling();
    _positionTimer = Timer.periodic(_pollInterval, (_) async {
      if (!_sinkOpen) return;
      try {
        final us = await _control.invokeMethod<int>('getPosition');
        if (us != null && _sinkOpen) {
          _positionController.add(Duration(microseconds: us));
        }
      } catch (_) {
        return;
      }
    });
  }

  void _stopPositionPolling() {
    _positionTimer?.cancel();
    _positionTimer = null;
  }
}
