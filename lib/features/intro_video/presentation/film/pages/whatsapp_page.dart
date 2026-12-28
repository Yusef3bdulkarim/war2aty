import 'dart:ui';

import '../film_brush.dart';
import '../film_moments.dart';
import '../film_motion.dart';
import '../film_picture.dart';

const Color _black = Color(0xFF000000);
const Color _sheetColor = Color(0xFFF6F7F9);
const Color _pressed = Color(0xFF0A282E);
const double _delay = 0.1;
const Rect _menu = Rect.fromLTWH(8, 64, 206, 334);
const double _menuRadius = 14;
const double _sheetTop = 360;
const double _sheetRadius = 28;
const Offset _notificationRests = Offset(8, 36);
const double _notificationRadius = 22;
const double _notificationHides = 95;

void paintWhatsappPhotoPage(FilmBrush brush, double time) {
  brush.picture(FilmPicture.whatsappPhoto, Offset.zero);
  final shared = easeOut((time - FilmMoments.sharePressed - _delay) / 0.38);
  if (shared > 0) {
    _paintShareSheet(brush, shared);
  } else {
    _paintMenu(brush, easeOut((time - FilmMoments.dotsPressed - _delay) / 0.2));
  }
}

void _paintMenu(FilmBrush brush, double opened) {
  if (opened <= 0) return;
  brush.faded(opened, () {
    brush.scaled(0.6 + 0.4 * opened, _menu.topLeft, () {
      brush.within(_menu, radius: _menuRadius, () {
        brush.picture(FilmPicture.whatsappMenu, _menu.topLeft);
      });
    });
  });
}

void _paintShareSheet(FilmBrush brush, double opened) {
  final screen = brush.screen;
  brush.box(screen, _black.withValues(alpha: 0.45 * opened));
  final sheet = Rect.fromLTRB(
    screen.left,
    _sheetTop,
    screen.right,
    screen.bottom + _sheetRadius,
  );
  brush.moved(Offset(0, (screen.bottom - _sheetTop) * (1 - opened)), () {
    brush.within(sheet, radius: _sheetRadius, () {
      brush.box(sheet, _sheetColor);
      brush.picture(FilmPicture.shareSheet, const Offset(0, _sheetTop));
    });
  });
}

void paintWhatsappNotification(FilmBrush brush, double time) {
  final since = time - FilmMoments.notificationArrives;
  final sincePress = time - FilmMoments.notificationPressed;
  if (since < 0 || sincePress > 0.5) return;
  final hidden = brush.screen.top - _notificationHides;
  final arrived =
      hidden + (_notificationRests.dy - hidden) * easeOutBounce(since / 0.6);
  final left =
      (_notificationRests.dy - hidden + 14) *
      easeOut((sincePress - 0.14) / 0.3);
  final place =
      Offset(_notificationRests.dx, arrived - left) &
      FilmPicture.whatsappNotification.size;
  brush.shadow(
    place.translate(0, 5),
    color: _black.withValues(alpha: 0.32),
    blur: 7,
    radius: _notificationRadius,
  );
  brush.within(place, radius: _notificationRadius, () {
    brush.picture(FilmPicture.whatsappNotification, place.topLeft);
    brush.box(
      place,
      _pressed.withValues(alpha: 0.12 * unit((sincePress + 0.06) / 0.1)),
    );
  });
}
