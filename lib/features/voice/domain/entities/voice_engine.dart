enum VoiceEngine {
  geminiLive,

  onDevice,

  /// The device's own text-to-speech, via the existing `flutter_tts` stack.
  deviceTts;

  /// Whether a reading on this engine can be paused and resumed mid-paper
  /// (F37-T19).
  ///
  /// False for [deviceTts], and not because `flutter_tts` has no pause: it
  /// has one, and the 1.0.2 mini-player uses it. What it does not have is a
  /// resume that keeps counting. Android resumes by speaking a *fresh*
  /// utterance covering only the unread remainder, so the character offsets
  /// the engine then reports start from zero again — and those offsets are the
  /// whole of this tier's evidence for which card is being spoken (T18). A
  /// paused-and-resumed device read would therefore highlight the first card
  /// for the rest of the paper. Offering silence at the cost of the
  /// auto-scroll a non-reader depends on is not a trade this tier gets to
  /// make silently, so it declares it cannot pause and the screen offers stop
  /// instead. Making it pausable means tracking the resume offset inside the
  /// adapter — F40's call, with the owner.
  bool get canPauseMidRead => switch (this) {
    VoiceEngine.geminiLive || VoiceEngine.onDevice => true,
    VoiceEngine.deviceTts => false,
  };
}
