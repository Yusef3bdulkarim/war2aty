import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/papers/paper_status.dart';
import '../../../../core/papers/saved_paper.dart';
import '../../../../core/papers/usecases/delete_paper.dart';
import '../../../../core/papers/usecases/load_paper_image.dart';
import '../../../../core/papers/usecases/record_paper_reading.dart';
import '../../../../core/papers/usecases/watch_paper.dart';
import '../../../../core/result/result.dart';
import '../../../../core/voice/usecases/speak_fixed_line.dart';
import '../../../../core/voice/voice_line.dart';
import '../../../voice/domain/entities/voice_read_outcome.dart';
import 'paper_screen_state.dart';

final class PaperScreenCubit extends Cubit<PaperScreenState> {
  PaperScreenCubit(
    this._watchPaper,
    this._loadPaperImage,
    this._recordPaperReading,
    this._speakFixedLine,
    this._deletePaper, {
    required String paperId,
    required bool fresh,
  }) : _paperId = paperId,
       _fresh = fresh,
       super(const PaperScreenLoading());

  final WatchPaper _watchPaper;
  final LoadPaperImage _loadPaperImage;
  final RecordPaperReading _recordPaperReading;
  final SpeakFixedLine _speakFixedLine;
  final DeletePaper _deletePaper;
  final String _paperId;
  final bool _fresh;

  StreamSubscription<void>? _subscription;
  SavedPaper? _latestPaper;
  Uint8List? _cachedImageBytes;
  bool _loadingImage = false;
  bool _partialLineSpoken = false;

  void start() {
    if (_subscription != null) return;
    _subscription = _watchPaper(_paperId).listen(_onResult);
  }

  Future<void> recordReading(VoiceReadOutcome outcome) async {
    final result = await _recordPaperReading(id: _paperId, outcome: outcome);
    if (isClosed || result.isErr) return;
    if (!_fresh || _partialLineSpoken) return;
    if (_latestPaper?.explanation.status != PaperStatus.partial) return;
    _partialLineSpoken = true;
    unawaited(_speakFixedLine(VoiceLine.explainPartial));
  }

  Future<void> askBeforeDeleting() =>
      _speakFixedLine(VoiceLine.docsDeleteConfirm);

  Future<void> stopAsking() => _speakFixedLine.stop();

  Future<bool> delete() async {
    await _subscription?.cancel();
    _subscription = null;

    final result = await _deletePaper(_paperId);
    if (result.isErr) {
      if (!isClosed) start();
      return false;
    }
    unawaited(_speakFixedLine(VoiceLine.docsDeleteDone));
    return true;
  }

  void _onResult(Result<SavedPaper?, AppFailure> result) {
    if (isClosed) return;
    result.when(ok: _onPaper, err: _onFailure);
  }

  void _onPaper(SavedPaper? paper) {
    if (paper == null) {
      _latestPaper = null;
      _cachedImageBytes = null;
      emit(const PaperScreenNotFound());
      return;
    }

    _latestPaper = paper;
    emit(PaperScreenReady(paper: paper, imageBytes: _cachedImageBytes));

    if (paper.encryptedImagePath != null &&
        _cachedImageBytes == null &&
        !_loadingImage) {
      unawaited(_loadImage(paper.id));
    }
  }

  void _onFailure(AppFailure failure) {
    _latestPaper = null;
    _cachedImageBytes = null;
    emit(PaperScreenError(failure));
  }

  Future<void> _loadImage(String paperId) async {
    _loadingImage = true;
    final result = await _loadPaperImage(paperId);
    _loadingImage = false;
    if (isClosed) return;

    final paper = _latestPaper;
    if (paper == null || paper.id != paperId) return;

    result.when(
      ok: (bytes) {
        _cachedImageBytes = bytes;
        emit(PaperScreenReady(paper: paper, imageBytes: bytes));
      },
      err: (_) {},
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
