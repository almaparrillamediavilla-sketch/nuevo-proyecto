import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

/// Lee el guion en voz alta.
///
/// [DeviceNarrator] usa la síntesis del propio móvil, gratuita y sin
/// conexión. `RecordedNarrator` reproduce las grabaciones de ElevenLabs que
/// van dentro de la app y recurre a la del móvil para lo que no esté grabado.
abstract interface class Narrator {
  /// Prepara la voz. Devuelve `false` si el móvil no tiene voz en español.
  Future<bool> init();

  /// Lee [text]. Termina con `true` al acabar y con `false` si se detuvo o
  /// falló. [onProgress] recibe la posición del carácter que se está leyendo.
  Future<bool> speak(String text, {void Function(int offset)? onProgress});

  /// [text] suena de una grabación que ya trae sus pausas, su música y su
  /// ambiente: entre dos párrafos así no se añade silencio, para que el
  /// sonido siga sin cortes.
  bool hasOwnPauses(String text);

  Future<void> stop();
}

class DeviceNarrator implements Narrator {
  final FlutterTts _tts = FlutterTts();
  Completer<bool>? _current;
  void Function(int offset)? _onProgress;

  /// Los avisos de fin o cancelación llegan sin decir de qué lectura son. Se
  /// ignoran hasta que empieza la lectura en curso, para que el final de una
  /// lectura interrumpida no cierre la siguiente.
  bool _awaitingStart = false;

  @override
  Future<bool> init() async {
    await _tts.awaitSpeakCompletion(false);
    _tts.setStartHandler(() => _awaitingStart = false);
    _tts.setCompletionHandler(() {
      if (!_awaitingStart) _finish(true);
    });
    _tts.setCancelHandler(() {
      if (!_awaitingStart) _finish(false);
    });
    _tts.setErrorHandler((_) => _finish(false));
    _tts.setProgressHandler((text, start, end, word) {
      if (!_awaitingStart) _onProgress?.call(start);
    });
    for (final lang in const ['es-ES', 'es-US', 'es']) {
      final available = await _tts.isLanguageAvailable(lang);
      if (available == true || available == 1) {
        await _tts.setLanguage(lang);
        await _tts.setSpeechRate(0.47);
        await _tts.setPitch(1.0);
        return true;
      }
    }
    return false;
  }

  void _finish(bool completed) {
    final c = _current;
    _current = null;
    if (c != null && !c.isCompleted) c.complete(completed);
  }

  @override
  Future<bool> speak(String text, {void Function(int offset)? onProgress}) async {
    _finish(false);
    final completer = Completer<bool>();
    _current = completer;
    _onProgress = onProgress;
    _awaitingStart = true;
    final result = await _tts.speak(text);
    if (result != 1) _finish(false);
    return completer.future;
  }

  @override
  bool hasOwnPauses(String text) => false;

  @override
  Future<void> stop() async {
    await _tts.stop();
    _finish(false);
  }
}
