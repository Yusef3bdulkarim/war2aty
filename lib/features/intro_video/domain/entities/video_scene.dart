import '../../../../core/voice/voice_line.dart';

enum VideoScene {
  app(VoiceLine.videoApp, Duration(milliseconds: 4930)),
  openCamera(VoiceLine.videoOpenCamera, Duration(milliseconds: 4150)),
  takePhoto(VoiceLine.videoTakePhoto, Duration(milliseconds: 3610)),
  confirmPhoto(VoiceLine.videoConfirmPhoto, Duration(milliseconds: 2840)),
  waiting(VoiceLine.videoWaiting, Duration(milliseconds: 3630)),
  explain(VoiceLine.videoExplain, Duration(milliseconds: 3330)),
  todo(VoiceLine.videoTodo, Duration(milliseconds: 1680)),
  date(VoiceLine.videoDate, Duration(milliseconds: 1630)),
  caution(VoiceLine.videoCaution, Duration(milliseconds: 3770)),
  contact(VoiceLine.videoContact, Duration(milliseconds: 3190)),
  place(VoiceLine.videoPlace, Duration(milliseconds: 2390)),
  whatsapp(VoiceLine.videoWhatsapp, Duration(milliseconds: 4580)),
  share(VoiceLine.videoShare, Duration(milliseconds: 6420)),
  watchAgain(VoiceLine.videoWatchAgain, Duration(milliseconds: 4250));

  const VideoScene(this.line, this.motion);

  final VoiceLine line;
  final Duration motion;
}
