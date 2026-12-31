import 'dart:async';

import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/utils/list_equality.dart';
import '../../domain/entities/speech_script.dart';
import '../../domain/entities/voice_segment.dart';
import '../../domain/services/speech_script_source.dart';

final class SharedSpeechScriptSource implements SpeechScriptSource {
  SharedSpeechScriptSource(this._source);

  final SpeechScriptSource _source;
  _ScriptRequest? _latest;

  @override
  Future<Result<SpeechScript, AppFailure>> fetch(List<VoiceSegment> segments) {
    final latest = _latest;
    if (latest != null && listEquals(latest.segments, segments)) {
      return latest.answer;
    }

    final request = _ScriptRequest(segments, _source.fetch(segments));
    _latest = request;
    unawaited(_forgetIfFailed(request));
    return request.answer;
  }

  Future<void> _forgetIfFailed(_ScriptRequest request) async {
    var succeeded = false;
    try {
      succeeded = (await request.answer).isOk;
    } on Object {
      succeeded = false;
    }
    if (!succeeded && identical(_latest, request)) _latest = null;
  }
}

final class _ScriptRequest {
  const _ScriptRequest(this.segments, this.answer);

  final List<VoiceSegment> segments;
  final Future<Result<SpeechScript, AppFailure>> answer;
}
