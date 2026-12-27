import '../../../../core/voice/voice_line.dart';

enum VideoScene {
  paper(VoiceLine.videoPaper, Duration(milliseconds: 3200)),
  home(VoiceLine.videoCamera, Duration(milliseconds: 2800)),
  camera(VoiceLine.videoTakePhoto, Duration(milliseconds: 3200)),
  crop(VoiceLine.cropContinue, Duration(milliseconds: 4600)),
  waiting(VoiceLine.waitingReading, Duration(milliseconds: 3200)),
  result(VoiceLine.videoResult, Duration(milliseconds: 6800)),
  whatsapp(VoiceLine.videoWhatsapp, Duration(milliseconds: 9000)),
  watchAgain(VoiceLine.videoWatchAgain, Duration(milliseconds: 4200)),
  player(VoiceLine.videoPlayer, Duration(milliseconds: 4800)),
  papers(VoiceLine.videoPapers, Duration(milliseconds: 6000));

  const VideoScene(this.line, this.motion);

  final VoiceLine line;
  final Duration motion;
}
