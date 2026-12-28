import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';
import '../film_brush.dart';
import '../film_motion.dart';
import '../film_picture.dart';

const Color _liftShadow = Color(0xFF0A282E);
const double _cardsLeft = 16;
const double _cardsTop = 148;
const double _headerBottom = 132;
const double _playerTop = 720;
const double _liftTime = 0.3;
const double _scrollTime = 0.35;
const double _lift = 0.034;
const double _dimming = 0.42;
const double _cardRadius = 20;
const double _segmentsWidth = 328;
const double _segmentGap = 4;
const double _segmentTop = 38;
const int _waveBars = 30;
const double _waveRight = 276;
const double _waveBarStep = 6.6;
const double _waveBottom = 767;
const Rect _playButton = Rect.fromLTWH(284, 728, 64, 64);
const double _clockTop = 768.5;

class SpokenCard {
  const SpokenCard({
    required this.top,
    required this.height,
    required this.from,
    required this.to,
    this.scroll = 0,
  });

  final double top;
  final double height;
  final double from;
  final double to;
  final double scroll;
}

class ResultPage {
  const ResultPage({
    required this.header,
    required this.cards,
    required this.cardsLit,
    required this.cardCount,
    required this.spoken,
    required this.length,
  });

  final FilmPicture header;
  final FilmPicture cards;
  final FilmPicture cardsLit;
  final int cardCount;
  final List<SpokenCard> spoken;
  final double length;

  void paint(FilmBrush brush, double since, AppColors colors) {
    final active = _activeAt(since);
    brush.within(
      Rect.fromLTRB(
        brush.screen.left,
        _headerBottom,
        brush.screen.right,
        _playerTop,
      ),
      () => brush.moved(Offset(0, -_scrollAt(since)), () {
        brush.picture(cards, const Offset(_cardsLeft, _cardsTop));
        _paintDimming(brush, since, colors);
        if (active != null) _paintLitCard(brush, active, since, colors);
      }),
    );
    brush.picture(header, Offset.zero);
    if (active != null) _paintSegments(brush, active, since, colors);
    _paintPlayer(brush, since, colors);
  }

  SpokenCard? _activeAt(double since) {
    if (since >= length) return null;
    SpokenCard? active;
    for (final card in spoken) {
      if (since >= card.from) active = card;
    }
    return active;
  }

  double _scrollAt(double since) {
    var scroll = 0.0;
    for (final card in spoken) {
      if (since < card.from) break;
      final moved = Curves.easeInOut.transform(
        unit((since - card.from) / _scrollTime),
      );
      scroll += (card.scroll - scroll) * moved;
    }
    return scroll;
  }

  void _paintDimming(FilmBrush brush, double since, AppColors colors) {
    final dimmed =
        easeOut((since - spoken.first.from) / _liftTime) -
        easeOut((since - length) / _liftTime);
    if (dimmed <= 0) return;
    brush.box(
      Rect.fromLTWH(
        brush.screen.left,
        _headerBottom,
        brush.screen.width,
        cards.size.height + _cardsTop,
      ),
      colors.surface.withValues(alpha: _dimming * dimmed),
    );
  }

  void _paintLitCard(
    FilmBrush brush,
    SpokenCard card,
    double since,
    AppColors colors,
  ) {
    final lifted = easeOut((since - card.from) / _liftTime);
    final place = Rect.fromLTWH(
      _cardsLeft,
      card.top,
      cards.size.width,
      card.height,
    );
    brush.moved(Offset(0, -3 * lifted), () {
      brush.scaled(1 + _lift * lifted, place.center, () {
        brush.shadow(
          place.translate(0, 7),
          color: _liftShadow.withValues(alpha: 0.3 * lifted),
          blur: 8,
          radius: _cardRadius,
        );
        brush.within(place, radius: _cardRadius, () {
          brush.partOf(
            cardsLit,
            place.translate(-_cardsLeft, -_cardsTop),
            place,
          );
        });
        _paintSpeakingBars(brush, place, since - card.from, colors);
      });
    });
  }

  void _paintSpeakingBars(
    FilmBrush brush,
    Rect card,
    double since,
    AppColors colors,
  ) {
    for (var bar = 0; bar < 3; bar++) {
      brush.box(
        Rect.fromCenter(
          center: Offset(card.left + 32.5 - bar * 6, card.top + 39),
          width: 3,
          height: 14 * (0.35 + 0.65 * triangleWave(since + bar * 0.2)),
        ),
        colors.brandPrimary,
        radius: 1.5,
      );
    }
  }

  void _paintSegments(
    FilmBrush brush,
    SpokenCard active,
    double since,
    AppColors colors,
  ) {
    final width = (_segmentsWidth - (cardCount - 1) * _segmentGap) / cardCount;
    final reached = spoken.indexOf(active);
    for (var index = 0; index <= reached; index++) {
      final filled = index < reached
          ? 1.0
          : unit((since - active.from) / (active.to - active.from));
      brush.box(
        Rect.fromCenter(
          center: Offset(
            _cardsLeft +
                _segmentsWidth -
                width / 2 -
                index * (width + _segmentGap),
            _segmentTop + 2,
          ),
          width: width * filled,
          height: 4,
        ),
        colors.brandPrimary,
        radius: 2,
      );
    }
  }

  void _paintPlayer(FilmBrush brush, double since, AppColors colors) {
    const place = Offset(0, _playerTop);
    final played = since < length ? since : length;
    final bars = (played / length * _waveBars).floor();
    brush.picture(FilmPicture.playerReading, place);
    brush.within(
      Rect.fromLTRB(
        _waveRight - bars * _waveBarStep + 1,
        _playerTop + 1,
        _waveRight,
        _waveBottom,
      ),
      () => brush.picture(FilmPicture.playerDone, place),
    );
    if (since >= length) {
      brush.within(
        _playButton,
        () => brush.picture(FilmPicture.playerDone, place),
      );
    }
    _paintClock(brush, played, colors);
  }

  void _paintClock(FilmBrush brush, double played, AppColors colors) {
    final clock = TextPainter(
      text: TextSpan(
        text: '0:${played.floor().toString().padLeft(2, '0')}',
        style: AppTypography.labelCard.copyWith(
          fontSize: 12,
          fontWeight: AppTypography.bold,
          color: colors.textSecondary,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    clock
      ..paint(brush.canvas, Offset(_waveRight - clock.width, _clockTop))
      ..dispose();
  }
}

const ResultPage letterResultPage = ResultPage(
  header: FilmPicture.letterHeader,
  cards: FilmPicture.letterCards,
  cardsLit: FilmPicture.letterCardsLit,
  cardCount: 6,
  length: 15.539,
  spoken: [
    SpokenCard(top: 148, height: 150, from: 0.3, to: 3.633),
    SpokenCard(top: 310, height: 150, from: 3.633, to: 5.312, scroll: 156.1),
    SpokenCard(top: 472, height: 199, from: 5.312, to: 6.938, scroll: 320.55),
    SpokenCard(top: 683, height: 150, from: 6.938, to: 10.708, scroll: 482),
    SpokenCard(top: 845, height: 148, from: 10.708, to: 13.902, scroll: 482),
    SpokenCard(top: 1005, height: 181, from: 13.902, to: 15.539, scroll: 482),
  ],
);

const ResultPage billResultPage = ResultPage(
  header: FilmPicture.billHeader,
  cards: FilmPicture.billCards,
  cardsLit: FilmPicture.billCardsLit,
  cardCount: 3,
  length: 3,
  spoken: [SpokenCard(top: 148, height: 150, from: 0.1, to: 3)],
);
