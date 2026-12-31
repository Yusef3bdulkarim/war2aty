import 'package:just_audio/just_audio.dart';

Future<void> dropBundledAudioCopiedByAnOlderInstall() async {
  try {
    await AudioPlayer.clearAssetCache();
  } on Object {
    return;
  }
}
