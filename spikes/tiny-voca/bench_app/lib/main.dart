import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const BenchApp());

class BenchApp extends StatelessWidget {
  const BenchApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(home: BenchScreen());
}

class BenchScreen extends StatefulWidget {
  const BenchScreen({super.key});

  @override
  State<BenchScreen> createState() => _BenchScreenState();
}

class _BenchScreenState extends State<BenchScreen> {
  final List<String> _lines = [];
  bool _running = false;

  void _log(String line) {
    debugPrint('BENCH $line');
    setState(() => _lines.add(line));
  }

  double _rssMb() => ProcessInfo.currentRss / (1024 * 1024);

  Future<void> _runAll() async {
    setState(() {
      _running = true;
      _lines.clear();
    });
    final data = jsonDecode(
      await rootBundle.loadString('assets/utterances.json'),
    ) as Map<String, dynamic>;
    final sampleRate = data['sample_rate'] as int;
    final voices = (data['voices'] as Map<String, dynamic>).cast<String, int>();
    final utterances = (data['utterances'] as List)
        .cast<Map<String, dynamic>>();
    _log('rss before load ${_rssMb().toStringAsFixed(0)} MB');

    for (final threads in [1, 2, 4]) {
      final loadWatch = Stopwatch()..start();
      final session = await OnnxRuntime().createSessionFromAsset(
        'assets/model.onnx',
        options: OrtSessionOptions(
          intraOpNumThreads: threads,
          interOpNumThreads: 1,
        ),
      );
      loadWatch.stop();
      _log(
        'threads=$threads load ${loadWatch.elapsedMilliseconds} ms, '
        'rss ${_rssMb().toStringAsFixed(0)} MB',
      );

      var firstRunMs = -1;
      var totalAudioSeconds = 0.0;
      var totalRunMs = 0;
      var slowestRtf = 0.0;
      for (final entry in voices.entries) {
        for (final utterance in utterances) {
          final tokens = (utterance['tokens'] as List).cast<int>();
          final stress = (utterance['stress'] as List).cast<int>();
          final inputs = {
            'tokens': await OrtValue.fromList(Int64List.fromList(tokens), [
              1,
              tokens.length,
            ]),
            'stress': await OrtValue.fromList(Int64List.fromList(stress), [
              1,
              stress.length,
            ]),
            'voice': await OrtValue.fromList(
              Int64List.fromList([entry.value]),
              [1],
            ),
            'speed': await OrtValue.fromList(Float32List.fromList([1.0]), [1]),
          };
          final watch = Stopwatch()..start();
          final outputs = await session.run(inputs);
          watch.stop();
          final audio = outputs['audio']!;
          final seconds = audio.shape[1] / sampleRate;
          if (firstRunMs < 0) firstRunMs = watch.elapsedMilliseconds;
          totalAudioSeconds += seconds;
          totalRunMs += watch.elapsedMilliseconds;
          final rtf = watch.elapsedMilliseconds / 1000 / seconds;
          if (rtf > slowestRtf) slowestRtf = rtf;
          if (threads == 1 &&
              entry.key == 'arzcs_female' &&
              utterance['index'] == 2) {
            await _saveWav(audio, sampleRate, 'female_02.wav');
          }
          for (final value in [...inputs.values, ...outputs.values]) {
            await value.dispose();
          }
        }
      }
      _log(
        'threads=$threads first run $firstRunMs ms, '
        'audio ${totalAudioSeconds.toStringAsFixed(1)} s, '
        'compute ${(totalRunMs / 1000).toStringAsFixed(2)} s, '
        'rtf ${(totalRunMs / 1000 / totalAudioSeconds).toStringAsFixed(4)}, '
        'slowest rtf ${slowestRtf.toStringAsFixed(4)}, '
        'rss ${_rssMb().toStringAsFixed(0)} MB, '
        'max rss ${(ProcessInfo.maxRss / (1024 * 1024)).toStringAsFixed(0)} MB',
      );
      await session.close();
    }
    _log('done');
    setState(() => _running = false);
  }

  Future<void> _saveWav(OrtValue audio, int sampleRate, String name) async {
    final samples = (await audio.asList()).first as List;
    final pcm = ByteData(samples.length * 2);
    for (var i = 0; i < samples.length; i++) {
      final value = ((samples[i] as num).toDouble() * 0.9).clamp(-1.0, 1.0);
      pcm.setInt16(i * 2, (value * 32767).round(), Endian.little);
    }
    final header = ByteData(44)
      ..setUint32(0, 0x52494646, Endian.big)
      ..setUint32(4, 36 + pcm.lengthInBytes, Endian.little)
      ..setUint32(8, 0x57415645, Endian.big)
      ..setUint32(12, 0x666d7420, Endian.big)
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little)
      ..setUint16(22, 1, Endian.little)
      ..setUint32(24, sampleRate, Endian.little)
      ..setUint32(28, sampleRate * 2, Endian.little)
      ..setUint16(32, 2, Endian.little)
      ..setUint16(34, 16, Endian.little)
      ..setUint32(36, 0x64617461, Endian.big)
      ..setUint32(40, pcm.lengthInBytes, Endian.little);
    final directory = (await getExternalStorageDirectory())!;
    final file = File('${directory.path}/$name');
    await file.writeAsBytes([
      ...header.buffer.asUint8List(),
      ...pcm.buffer.asUint8List(),
    ]);
    _log('saved ${file.path}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('tiny-voca bench')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton(
            onPressed: _running ? null : _runAll,
            child: Text(_running ? 'Running…' : 'Run benchmark'),
          ),
          for (final line in _lines)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(line)),
        ],
      ),
    );
  }
}
