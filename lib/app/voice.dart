import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../domain/engine.dart';

class VoiceCue {
  AudioPlayer? _cues;
  AudioPlayer? _speech;
  AudioPlayer? _taps;
  Future<void>? _tapReady;
  Future<void> _tapChain = Future<void>.value();
  FlutterTts? _tts;
  int _token = 0;

  AudioPlayer _player(bool speech) {
    if (speech) {
      return _speech ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
    }
    return _cues ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
  }

  /// Short right/wrong cue. Low latency so a brief clip is not dropped.
  Future<void> cue(String name, {double volume = 1}) async {
    try {
      final player = _player(false);
      await player.play(
        AssetSource('audio/$name.wav'),
        volume: volume,
        mode: PlayerMode.lowLatency,
        ctx: AudioContext(
          android: const AudioContextAndroid(
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.assistanceSonification,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
        ),
      );
    } catch (_) {
      // A missing clip should not block the round.
    }
  }

  /// A light click for a number key. Loaded once, then restarted on every tap
  /// so a short clip is not dropped and later taps still sound.
  Future<void> tap() {
    final next = _tapChain.then((_) => _tapOnce());
    _tapChain = next.catchError((Object _) {});
    return next;
  }

  Future<void> _tapOnce() async {
    final player = _taps ??= AudioPlayer();
    try {
      _tapReady ??= _armTap(player);
      await _tapReady;
      await player.seek(Duration.zero);
      await player.resume();
    } catch (_) {
      _tapReady = null;
    }
  }

  Future<void> _armTap(AudioPlayer player) async {
    await player.setPlayerMode(PlayerMode.mediaPlayer);
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.media,
          audioFocus: AndroidAudioFocus.none,
        ),
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: const {AVAudioSessionOptions.mixWithOthers},
        ),
      ),
    );
    await player.setVolume(1);
    await player.setSource(AssetSource('audio/tick.wav'));
  }

  Future<void> speak(String prompt) async {
    final token = ++_token;
    final locale = PlatformDispatcher.instance.locale;
    final zh = locale.languageCode.toLowerCase() == 'zh';
    final spoken = spokenPrompt(prompt, language: zh ? 'zh' : 'en');
    try {
      final tts = _tts ??= FlutterTts();
      await tts.awaitSpeakCompletion(true);
      await tts.stop();
      final tag = ttsLanguageTag(
        locale.languageCode,
        countryCode: locale.countryCode,
        scriptCode: locale.scriptCode,
      );
      var ready = await tts.setLanguage(tag);
      if (ready != 1 && zh) ready = await tts.setLanguage('zh-CN');
      if (token != _token) return;
      if (ready == 1) {
        await tts.speak(spoken);
        return;
      }
    } catch (_) {
      // The system voice is missing in tests and on some devices.
    }
    if (!zh) await _speakClips(prompt, token);
  }

  /// Reads [text] as written, in [language], at the same rate as a problem.
  /// A newer call stops the one already playing, so taps never pile up.
  Future<void> speakSentence(String text, {required String language}) async {
    final token = ++_token;
    final code = language.toLowerCase();
    final zh = code != 'en';
    try {
      final tts = _tts ??= FlutterTts();
      await tts.awaitSpeakCompletion(true);
      await tts.stop();
      final device = PlatformDispatcher.instance.locale;
      final same = device.languageCode.toLowerCase() == code;
      final tag = ttsLanguageTag(
        code,
        countryCode: same ? device.countryCode : null,
        scriptCode: same ? device.scriptCode : null,
      );
      var ready = await tts.setLanguage(tag);
      if (ready != 1 && zh) ready = await tts.setLanguage('zh-CN');
      if (ready != 1 && !zh) ready = await tts.setLanguage('en-US');
      if (token != _token) return;
      if (ready == 1) await tts.speak(text);
    } catch (_) {
      // The system voice is missing in tests and on some devices.
    }
  }

  Future<void> _speakClips(String prompt, int token) async {
    try {
      final player = _player(true);
      await player.stop();
      for (final clip in speechClips(prompt)) {
        if (token != _token) return;
        await player.play(AssetSource('audio/$clip.wav'));
        await player.onPlayerComplete.first.timeout(
          const Duration(seconds: 2),
          onTimeout: () {},
        );
      }
    } catch (_) {
      // Read-aloud is optional when a clip is missing.
    }
  }

  Future<void> stop() async {
    _token += 1;
    await _tts?.stop();
    await _speech?.stop();
    await _cues?.stop();
  }

  void dispose() {
    _tts?.stop();
    _cues?.dispose();
    _speech?.dispose();
    _taps?.dispose();
  }
}
