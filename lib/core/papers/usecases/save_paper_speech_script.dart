import '../../../features/voice/domain/entities/speech_script.dart';
import '../../error/app_failure.dart';
import '../../result/result.dart';
import '../papers_repository.dart';

final class SavePaperSpeechScript {
  const SavePaperSpeechScript(this._repository);

  final PapersRepository _repository;

  Future<Result<void, AppFailure>> call({
    required String id,
    required SpeechScript script,
  }) => _repository.saveSpeechScript(id: id, script: script);
}
