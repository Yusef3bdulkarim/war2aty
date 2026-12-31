import 'dart:async';

import '../voice_line.dart';
import 'speak_fixed_line.dart';

final class RemindWithFixedLine {
  RemindWithFixedLine(
    this._speak, {
    this.quietGap = const Duration(seconds: 10),
    this.maxRepeats = 2,
  });

  final SpeakFixedLine _speak;
  final Duration quietGap;
  final int maxRepeats;

  VoiceLine? _line;
  int _repeatsLeft = 0;
  int _generation = 0;
  Timer? _quietTimer;
  bool _speaking = false;
  bool _hidden = false;

  void start(VoiceLine line, {bool repeat = true}) {
    _generation++;
    _quietTimer?.cancel();
    _line = line;
    _repeatsLeft = repeat ? maxRepeats : 0;
    unawaited(_speakThenWait(_generation));
  }

  void userActed() {
    if (_quietTimer?.isActive ?? false) _waitQuietly(_generation);
  }

  void appHidden() {
    _hidden = true;
    _quietTimer?.cancel();
  }

  void appShown() {
    if (!_hidden) return;
    _hidden = false;
    if (!_speaking) _waitQuietly(_generation);
  }

  Future<void> stop() async {
    _generation++;
    _quietTimer?.cancel();
    _line = null;
    await _speak.stop();
  }

  Future<void> _speakThenWait(int generation) async {
    final line = _line;
    if (line == null) return;
    _speaking = true;
    final result = await _speak.playToEnd(line);
    _speaking = false;
    if (generation != _generation || result.isErr) return;
    _waitQuietly(generation);
  }

  void _waitQuietly(int generation) {
    _quietTimer?.cancel();
    if (generation != _generation ||
        _line == null ||
        _hidden ||
        _repeatsLeft == 0) {
      return;
    }
    _quietTimer = Timer(quietGap, () {
      if (generation != _generation || _hidden) return;
      _repeatsLeft--;
      unawaited(_speakThenWait(generation));
    });
  }
}
