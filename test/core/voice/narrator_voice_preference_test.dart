import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/database/app_database.dart';
import 'package:war2aty/core/voice/drift_narrator_voice_store.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/core/voice/usecases/set_narrator_voice.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';

import '../../support/fakes.dart';

void main() {
  late AppDatabase db;
  late GetNarratorVoice getNarratorVoice;
  late SetNarratorVoice setNarratorVoice;

  setUp(() {
    db = memoryDatabase();
    final store = DriftNarratorVoiceStore(db);
    getNarratorVoice = GetNarratorVoice(store);
    setNarratorVoice = SetNarratorVoice(store);
  });

  tearDown(() => db.close());

  test('is the female voice until the user picks one', () async {
    expect(await getNarratorVoice(), NarratorVoice.female);
  });

  test('remembers the voice the user picked', () async {
    await setNarratorVoice(NarratorVoice.male);

    expect(await getNarratorVoice(), NarratorVoice.male);
  });

  test('a stored voice this version does not know is the default', () async {
    await setNarratorVoice(NarratorVoice.male);
    await db.customStatement(
      "UPDATE app_settings SET value = 'child' WHERE \"key\" = 'narrator_voice'",
    );

    expect(await getNarratorVoice(), NarratorVoice.defaultVoice);
  });
}
