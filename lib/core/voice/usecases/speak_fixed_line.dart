import '../../../features/voice/domain/entities/narrator_voice.dart';
import '../../error/app_failure.dart';
import '../../result/result.dart';
import '../fixed_line_player.dart';
import '../voice_line.dart';
import 'get_narrator_voice.dart';

/// Speaks one of the bundled fixed UI lines (F37-T20).
///
/// This is what every screen in the pivot calls to say its own message out
/// loud. It reaches **no** engine: the line is an asset that was generated once
/// and shipped, which is the only way a message about having no connection can
/// be heard by someone with no connection.
///
/// **There is no device-TTS fallback, on purpose.** Falling back would
/// re-introduce the dependency the assets exist to remove, and a missing asset
/// is not a runtime condition to degrade from — `voice_line_test.dart` asserts
/// id ↔ asset parity in both directions, so a line that is absent from the
/// bundle cannot be released. A failure here is therefore a silent no-op from
/// the screen's point of view: it is reported, and the screen carries on.
///
/// **It does not coordinate with a paper being read.** A fixed line and a paper
/// reading are never both wanted, but which one wins is the screen's question,
/// not this use case's — F39 and F40 own that. What this guarantees is that two
/// fixed *lines* never overlap.
final class SpeakFixedLine {
  SpeakFixedLine(this._player, this._getNarratorVoice);

  final FixedLinePlayer _player;
  final GetNarratorVoice _getNarratorVoice;
  int _latestRequest = 0;

  /// Starts [line] and returns once it is playing, not once it has finished.
  Future<Result<void, AppFailure>> call(VoiceLine line) =>
      _speak(line, _player.play);

  Future<Result<void, AppFailure>> playToEnd(
    VoiceLine line, {
    NarratorVoice? voice,
  }) => _speak(line, _player.playToEnd, voice: voice);

  Future<void> pause() => _player.pause(owner: this);

  Future<void> resume() => _player.resume(owner: this);

  Future<void> stop() {
    _latestRequest++;
    return _player.stop(owner: this);
  }

  Future<Result<void, AppFailure>> _speak(
    VoiceLine line,
    Future<Result<void, AppFailure>> Function(
      String assetPath, {
      required Object owner,
    })
    play, {
    NarratorVoice? voice,
  }) async {
    final request = ++_latestRequest;
    final speaker = voice ?? await _getNarratorVoice();
    if (request != _latestRequest) return const Ok(null);
    return play(line.assetPathIn(speaker), owner: this);
  }
}
