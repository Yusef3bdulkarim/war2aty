import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/voice/voice_playback_state.dart';
import 'package:war2aty/features/paper/presentation/models/paper_voice_progress.dart';
import 'package:war2aty/features/voice/domain/entities/spoken_card_span.dart';
import 'package:war2aty/features/voice/domain/entities/voice_engine.dart';
import 'package:war2aty/features/voice/domain/entities/voice_read_outcome.dart';

const _spans = [
  SpokenCardSpan(
    segmentId: 'explain',
    start: Duration.zero,
    end: Duration(seconds: 10),
    exact: true,
  ),
  SpokenCardSpan(
    segmentId: 'todo',
    start: Duration(seconds: 10),
    end: Duration(seconds: 20),
    exact: true,
  ),
];

VoicePlaybackStreaming _firstCardReaching({
  required int endSeconds,
  required int positionSeconds,
}) => VoicePlaybackStreaming(
  engine: VoiceEngine.onDevice,
  segmentId: 'explain',
  position: Duration(seconds: positionSeconds),
  spans: [
    SpokenCardSpan(
      segmentId: 'explain',
      start: Duration.zero,
      end: Duration(seconds: endSeconds),
      exact: true,
    ),
  ],
);

void main() {
  test('no card is speaking once a replay reaches its end', () {
    final progress = PaperVoiceProgress.of(
      const VoicePlaybackFile(
        duration: Duration(seconds: 20),
        position: Duration(seconds: 20),
        segmentId: 'todo',
        spans: _spans,
        isPaused: true,
      ),
    );

    expect(progress, const PaperVoiceProgress());
  });

  test('the card stays marked while a replay is paused midway', () {
    final progress = PaperVoiceProgress.of(
      const VoicePlaybackFile(
        duration: Duration(seconds: 20),
        position: Duration(seconds: 15),
        segmentId: 'todo',
        spans: _spans,
        isPaused: true,
      ),
    );

    expect(progress.activeId, 'todo');
  });

  group('PaperVoiceProgress following a first read', () {
    final halfway = PaperVoiceProgress.of(
      _firstCardReaching(endSeconds: 10, positionSeconds: 5),
    );

    test('holds the fill when the card grows under it', () {
      final grown = PaperVoiceProgress.following(
        halfway,
        _firstCardReaching(endSeconds: 20, positionSeconds: 6),
      );

      expect(grown.fillFraction, 0.5);
    });

    test('moves on once the reading passes the held fill', () {
      final later = PaperVoiceProgress.following(
        halfway,
        _firstCardReaching(endSeconds: 20, positionSeconds: 15),
      );

      expect(later.fillFraction, 0.75);
    });

    test('a replay may go back, because the user can seek', () {
      final sought = PaperVoiceProgress.following(
        halfway,
        const VoicePlaybackFile(
          duration: Duration(seconds: 20),
          position: Duration(seconds: 1),
          segmentId: 'explain',
          spans: _spans,
        ),
      );

      expect(sought.fillFraction, 0.1);
    });
  });

  group('PaperVoiceProgress', () {
    test('is empty while nothing is playing', () {
      expect(
        PaperVoiceProgress.of(const VoicePlaybackIdle()),
        const PaperVoiceProgress(),
      );
      expect(
        PaperVoiceProgress.of(const VoicePlaybackPreparing()),
        const PaperVoiceProgress(),
      );
    });

    test('is empty once the first reading has finished', () {
      expect(
        PaperVoiceProgress.of(
          VoicePlaybackReadFinished(
            VoiceReadOutcome(
              engine: VoiceEngine.geminiLive,
              duration: const Duration(seconds: 20),
              verified: true,
              audioSaved: true,
              spans: _spans,
            ),
          ),
        ),
        const PaperVoiceProgress(),
      );
    });

    test('has no active card before a position lands in one', () {
      expect(
        PaperVoiceProgress.of(
          const VoicePlaybackStreaming(engine: VoiceEngine.geminiLive),
        ),
        const PaperVoiceProgress(),
      );
    });

    test('fills the active card by how far the voice is through its span', () {
      final progress = PaperVoiceProgress.of(
        const VoicePlaybackStreaming(
          engine: VoiceEngine.geminiLive,
          position: Duration(seconds: 15),
          segmentId: 'todo',
          spans: _spans,
        ),
      );

      expect(progress.activeId, 'todo');
      expect(progress.fillFraction, 0.5);
    });

    test('does the same in the saved reading', () {
      final progress = PaperVoiceProgress.of(
        const VoicePlaybackFile(
          duration: Duration(seconds: 20),
          position: Duration(seconds: 2),
          segmentId: 'explain',
          spans: _spans,
        ),
      );

      expect(progress.activeId, 'explain');
      expect(progress.fillFraction, 0.2);
    });

    test('fills the card completely when the position is past its '
        'span, as in a gap between cards', () {
      final progress = PaperVoiceProgress.of(
        const VoicePlaybackStreaming(
          engine: VoiceEngine.deviceTts,
          position: Duration(seconds: 30),
          segmentId: 'todo',
          spans: _spans,
        ),
      );

      expect(progress.activeId, 'todo');
      expect(progress.fillFraction, 1);
    });

    test('keeps the card with no fill when its span is unknown', () {
      final progress = PaperVoiceProgress.of(
        const VoicePlaybackStreaming(
          engine: VoiceEngine.deviceTts,
          position: Duration(seconds: 3),
          segmentId: 'todo',
        ),
      );

      expect(progress.activeId, 'todo');
      expect(progress.fillFraction, 0);
    });
  });
}
