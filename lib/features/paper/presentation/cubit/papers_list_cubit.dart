import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/papers/saved_paper.dart';
import '../../../../core/papers/usecases/record_paper_reading.dart';
import '../../../../core/papers/usecases/watch_papers.dart';
import '../../../../core/result/result.dart';
import '../../../../core/voice/usecases/speak_fixed_line.dart';
import '../../../../core/voice/voice_line.dart';
import '../../../voice/domain/entities/voice_read_outcome.dart';
import '../../domain/usecases/group_papers_by_date.dart';
import 'papers_list_state.dart';

final class PapersListCubit extends Cubit<PapersListState> {
  PapersListCubit(
    this._watchPapers,
    this._groupPapersByDate,
    this._recordPaperReading,
    this._speakFixedLine, {
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now,
       super(const PapersListLoading());

  final WatchPapers _watchPapers;
  final GroupPapersByDate _groupPapersByDate;
  final RecordPaperReading _recordPaperReading;
  final SpeakFixedLine _speakFixedLine;
  final DateTime Function() _now;

  StreamSubscription<void>? _subscription;
  List<SavedPaper>? _papers;
  bool _isOnScreen = false;
  bool _emptyLineOwed = false;
  bool _hasJustDeleted = false;

  void start() {
    if (_subscription != null) return;
    _subscription = _watchPapers().listen(_onResult);
  }

  Future<void> retry() async {
    await _subscription?.cancel();
    if (isClosed) return;
    _subscription = null;
    emit(const PapersListLoading());
    _emptyLineOwed = _isOnScreen;
    start();
  }

  void shown() {
    _isOnScreen = true;
    _emptyLineOwed = !_hasJustDeleted;
    _hasJustDeleted = false;
    _show();
  }

  void hidden() {
    _isOnScreen = false;
    unawaited(_speakFixedLine.stop());
  }

  void returnedFromDeletedPaper() => _hasJustDeleted = true;

  Future<void> recordReading(String paperId, VoiceReadOutcome outcome) =>
      _recordPaperReading(id: paperId, outcome: outcome);

  void _onResult(Result<List<SavedPaper>, AppFailure> result) {
    if (isClosed) return;
    result.when(
      ok: (papers) {
        _papers = papers;
        _show();
      },
      err: (failure) {
        _papers = null;
        emit(PapersListFailed(failure));
      },
    );
  }

  void _show() {
    final papers = _papers;
    if (papers == null) return;
    if (papers.isEmpty) {
      emit(const PapersListEmpty());
      _sayEmptyIfOwed();
      return;
    }
    _emptyLineOwed = false;
    final now = _now();
    emit(
      PapersListReady(
        papers: _groupPapersByDate(papers, now: now),
        now: now,
      ),
    );
  }

  void _sayEmptyIfOwed() {
    if (!_isOnScreen || !_emptyLineOwed) return;
    _emptyLineOwed = false;
    unawaited(_speakFixedLine(VoiceLine.docsEmpty));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _speakFixedLine.stop();
    return super.close();
  }
}
