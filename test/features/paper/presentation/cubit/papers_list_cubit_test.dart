import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/papers/usecases/record_paper_reading.dart';
import 'package:war2aty/core/papers/usecases/watch_papers.dart';
import 'package:war2aty/core/voice/voice_line.dart';
import 'package:war2aty/features/paper/domain/usecases/group_papers_by_date.dart';
import 'package:war2aty/features/paper/presentation/cubit/papers_list_cubit.dart';
import 'package:war2aty/features/paper/presentation/cubit/papers_list_state.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';

import '../../../../support/fakes.dart';
import '../../../../support/voice_fakes.dart';

void main() {
  late FakePapersRepository papers;
  late FakeFixedLinePlayer lines;
  late DateTime now;
  late PapersListCubit cubit;

  final emptyLine = VoiceLine.docsEmpty.assetPathIn(NarratorVoice.female);

  setUp(() {
    papers = FakePapersRepository();
    lines = FakeFixedLinePlayer();
    now = DateTime.utc(2026, 12, 26, 10);
    cubit = PapersListCubit(
      WatchPapers(papers),
      const GroupPapersByDate(),
      RecordPaperReading(papers),
      speakerThrough(lines),
      clock: () => now,
    );
  });

  tearDown(() async {
    await cubit.close();
    await papers.dispose();
  });

  Future<void> open() async {
    cubit
      ..start()
      ..shown();
    await pumpEventQueue();
  }

  test('starts by loading', () {
    expect(cubit.state, isA<PapersListLoading>());
  });

  test('lists the saved papers grouped by date', () async {
    papers.emit([
      savedPaperWith(id: 'undated'),
      savedPaperWith(id: 'dated', eventDay: DateTime.utc(2026, 12, 29)),
    ]);

    await open();

    final state = cubit.state as PapersListReady;
    expect(state.papers.upcoming.single.id, 'dated');
    expect(state.papers.rest.single.id, 'undated');
  });

  test('says aloud that the list is empty when it opens', () async {
    await open();

    expect(cubit.state, isA<PapersListEmpty>());
    expect(lines.played, [emptyLine]);
  });

  test('stays silent about an empty list that is not on screen', () async {
    cubit.start();
    await pumpEventQueue();

    expect(cubit.state, isA<PapersListEmpty>());
    expect(lines.played, isEmpty);
  });

  test('does not talk over the line that confirms the last delete', () async {
    papers.emit([savedPaperWith()]);
    await open();
    cubit.hidden();
    papers.emit([]);
    await pumpEventQueue();

    cubit
      ..returnedFromDeletedPaper()
      ..shown();
    await pumpEventQueue();

    expect(lines.played, isEmpty);
  });

  test('a paper whose day has passed moves down when the list is shown '
      'again', () async {
    papers.emit([savedPaperWith(eventDay: DateTime.utc(2026, 12, 26))]);
    await open();
    cubit.hidden();

    now = DateTime.utc(2026, 12, 27, 10);
    cubit.shown();

    final state = cubit.state as PapersListReady;
    expect(state.papers.upcoming, isEmpty);
    expect(state.papers.rest, hasLength(1));
  });

  test('a failed read is shown, and trying again reads the list', () async {
    papers.emitFailure();
    await open();
    expect(cubit.state, const PapersListFailed(LocalDatabaseFailure()));

    papers.emit([savedPaperWith()]);
    await cubit.retry();
    await pumpEventQueue();

    expect(cubit.state, isA<PapersListReady>());
  });
}
