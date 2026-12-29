// Short cues: listening starts, a word was said wrong.
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

// no audio focus: a cue must not pause the microphone
final _start = AudioPlayer(handleAudioSessionActivation: false);
final _mistake = AudioPlayer(handleAudioSessionActivation: false);

Future<void> _play(AudioPlayer p, String name) async {
  try {
    await p.setAsset('assets/sounds/$name.wav');
    await p.play().timeout(const Duration(seconds: 1));
    await p.stop();
  } catch (_) {
    // a cue that fails must never stop the recitation
  }
}

Future<void> startCue() => _play(_start, 'start');

void mistakeCue() {
  HapticFeedback.heavyImpact();
  _play(_mistake, 'mistake');
}
