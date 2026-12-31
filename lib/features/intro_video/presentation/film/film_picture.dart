import 'dart:ui';

enum FilmPicture {
  homeBefore('home_before', Size(360, 800)),
  homeAfter('home_after', Size(360, 800)),
  cameraFeed('camera_feed', Size(360, 708)),
  cameraBar('camera_bar', Size(360, 92)),
  cameraDock('camera_dock', Size(280, 156)),
  letterPhoto('letter_photo', Size(360, 480)),
  cropLetter('crop_letter', Size(360, 800)),
  waiting('waiting', Size(280, 400)),
  letterHeader('letter_header', Size(360, 132)),
  letterCards('letter_cards', Size(328, 1038)),
  letterCardsLit('letter_cards_lit', Size(328, 1038)),
  playerReading('player_reading', Size(360, 80)),
  playerDone('player_done', Size(360, 80)),
  whatsappNotification('whatsapp_notification', Size(344, 84)),
  whatsappChat('whatsapp_chat', Size(360, 800)),
  whatsappPhoto('whatsapp_photo', Size(360, 800)),
  whatsappMenu('whatsapp_menu', Size(206, 334)),
  shareSheet('share_sheet', Size(360, 440)),
  billPhoto('bill_photo', Size(360, 480)),
  cropBill('crop_bill', Size(360, 800)),
  billHeader('bill_header', Size(360, 132)),
  billCards('bill_cards', Size(328, 505)),
  billCardsLit('bill_cards_lit', Size(328, 150));

  const FilmPicture(this._name, this.size);

  final String _name;
  final Size size;

  String get assetPath => 'assets/images/intro_video/$_name.webp';
}
