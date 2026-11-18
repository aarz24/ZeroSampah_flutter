import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

final ttsServiceProvider = NotifierProvider<TtsService, bool>(TtsService.new);

class TtsService extends Notifier<bool> {
  FlutterTts? _engine;
  @override
  bool build() {
    ref.onDispose(() {
      unawaited(_stopEngine());
    });
    return false;
  }

  Future<bool> speak(String text) async {
    try {
      final engine = _engine ??= FlutterTts();
      await engine.stop();
      await engine.setLanguage('id-ID');
      await engine.setSpeechRate(0.48);
      engine.setCompletionHandler(() {
        if (ref.mounted) state = false;
      });
      engine.setErrorHandler((_) {
        if (ref.mounted) state = false;
      });
      if (!ref.mounted) return false;
      state = true;
      final result = await engine.speak(text);
      if (result == 0 && ref.mounted) state = false;
      return result != 0;
    } catch (_) {
      if (ref.mounted) state = false;
      return false;
    }
  }

  Future<void> _stopEngine() async {
    try {
      await _engine?.stop();
    } catch (_) {
      /* Unsupported platform. */
    }
  }

  Future<void> stop() async {
    await _stopEngine();
    if (ref.mounted) state = false;
  }
}
