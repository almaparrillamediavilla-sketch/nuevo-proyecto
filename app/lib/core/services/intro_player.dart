import 'dart:async';

import 'package:just_audio/just_audio.dart';

/// Reproduce el audio de la intro. La pantalla de la intro lee [position] en
/// cada fotograma para cambiar de escena y animar cada cosa cuando el
/// narrador la dice.
abstract interface class IntroPlayer {
  /// Carga [asset]. False si no se puede: la intro sigue sin sonido, con
  /// subtítulos, y lleva el tiempo ella misma.
  Future<bool> load(String asset);

  void play();

  void pause();

  void seek(Duration to);

  /// Silencia sin parar: la intro sigue al mismo ritmo, con subtítulos.
  void setMuted(bool muted);

  /// Dónde va el audio cargado (null si no hay).
  Duration? get position;

  Future<void> dispose();
}

/// Cómo se crea el reproductor de la intro. Las pruebas lo cambian por
/// [SilentIntroPlayer], porque en ellas no hay audio.
IntroPlayer Function() makeIntroPlayer = JustAudioIntroPlayer.new;

/// Sin audio: la intro avanza con su propio reloj.
class SilentIntroPlayer implements IntroPlayer {
  @override
  Future<bool> load(String asset) async => false;

  @override
  void play() {}

  @override
  void pause() {}

  @override
  void seek(Duration to) {}

  @override
  void setMuted(bool muted) {}

  @override
  Duration? get position => null;

  @override
  Future<void> dispose() async {}
}

/// [IntroPlayer] con just_audio, como las rutas: el archivo va dentro de la
/// app y no se conecta a nada.
class JustAudioIntroPlayer implements IntroPlayer {
  final AudioPlayer _player = AudioPlayer();
  bool _loaded = false;

  /// Búsqueda exacta en MP3, para saltar al principio justo de una escena.
  static const _options = ProgressiveAudioSourceOptions(
    androidExtractorOptions: AndroidExtractorOptions(
      mp3Flags: AndroidExtractorOptions.flagMp3EnableIndexSeeking,
    ),
  );

  @override
  Future<bool> load(String asset) async {
    try {
      await _player.setAudioSource(
        ProgressiveAudioSource(Uri.parse('asset:///$asset'), options: _options),
      );
      return _loaded = true;
    } on Object {
      return false;
    }
  }

  @override
  void play() {
    // play() acaba cuando el audio se para: no se espera.
    if (_loaded) unawaited(_player.play().catchError((Object _) {}));
  }

  @override
  void pause() {
    if (_loaded) unawaited(_player.pause().catchError((Object _) {}));
  }

  @override
  void seek(Duration to) {
    if (_loaded) unawaited(_player.seek(to).catchError((Object _) {}));
  }

  @override
  void setMuted(bool muted) {
    if (_loaded) unawaited(_player.setVolume(muted ? 0 : 1).catchError((Object _) {}));
  }

  /// just_audio calcula la posición entre avisos, así que sirve para cada
  /// fotograma.
  @override
  Duration? get position => _loaded ? _player.position : null;

  @override
  Future<void> dispose() => _player.dispose();
}
