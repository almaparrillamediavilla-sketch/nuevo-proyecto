import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../content/recordings.dart';
import 'narrator.dart';

/// Reproduce un trozo de un archivo de audio de la app.
abstract interface class ClipPlayer {
  /// Suena [asset] de [start] a [end]. Termina con `true` al acabar y con
  /// `false` si se detuvo o falló. [onPosition] recibe la posición dentro del
  /// archivo.
  Future<bool> play(
    String asset,
    Duration start,
    Duration end, {
    void Function(Duration position)? onPosition,
  });

  Future<void> stop();

  Future<void> dispose();
}

/// Lee con las grabaciones de ElevenLabs y, lo que no esté grabado (como
/// «Has llegado: …» o un bloque cuyo guion cambió), con la voz del móvil.
class RecordedNarrator implements Narrator {
  RecordedNarrator({
    required this.recordings,
    required this.player,
    required this.fallback,
  });

  final Recordings recordings;
  final ClipPlayer player;
  final Narrator fallback;

  bool _fallbackReady = false;
  bool _fallbackActive = false;

  @override
  Future<bool> init() async {
    _fallbackReady = await fallback.init();
    return _fallbackReady || recordings.complete;
  }

  @override
  Future<bool> speak(String text, {void Function(int offset)? onProgress}) async {
    final hit = recordings.find(text);
    if (hit == null) {
      await player.stop();
      if (!_fallbackReady) return false;
      _fallbackActive = true;
      return fallback.speak(text, onProgress: onProgress);
    }
    if (_fallbackActive) {
      _fallbackActive = false;
      await fallback.stop();
    }
    final clip = hit.clip;
    final length = clip.text.length;
    final speech = clip.speechEnd - clip.speechStart;
    final from = hit.skip == 0
        ? clip.start
        : clip.speechStart + speech * (hit.skip / length);
    var last = -1;
    return player.play(
      clip.asset,
      from,
      clip.end,
      onPosition: onProgress == null || speech <= Duration.zero
          ? null
          : (position) {
              final done = (position - clip.speechStart).inMicroseconds /
                  speech.inMicroseconds;
              final offset = (done.clamp(0.0, 1.0) * length).round() - hit.skip;
              if (offset < 0 || offset == last) return;
              last = offset;
              onProgress(offset);
            },
    );
  }

  @override
  Future<void> stop() async {
    await player.stop();
    if (_fallbackActive) {
      _fallbackActive = false;
      await fallback.stop();
    }
  }
}

/// [ClipPlayer] con just_audio (licencia MIT, sin servicios externos: los
/// archivos van dentro de la app).
class JustAudioClipPlayer implements ClipPlayer {
  final AudioPlayer _player = AudioPlayer();
  Completer<bool>? _current;
  StreamSubscription<PlayerState>? _state;
  StreamSubscription<Duration>? _position;

  void _finish(bool completed) {
    _state?.cancel();
    _position?.cancel();
    _state = null;
    _position = null;
    final c = _current;
    _current = null;
    if (c != null && !c.isCompleted) c.complete(completed);
  }

  @override
  Future<bool> play(
    String asset,
    Duration start,
    Duration end, {
    void Function(Duration position)? onPosition,
  }) async {
    _finish(false);
    final completer = _current = Completer<bool>();
    try {
      await _player.setAudioSource(
        ClippingAudioSource(child: AudioSource.asset(asset), start: start, end: end),
      );
    } on Object {
      if (identical(_current, completer)) _finish(false);
      return completer.future;
    }
    if (!identical(_current, completer)) return completer.future;
    _state = _player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) {
        unawaited(_player.pause());
        _finish(true);
      }
    }, onError: (Object _) => _finish(false));
    if (onPosition != null) {
      // Dentro del recorte, la posición cuenta desde su inicio.
      _position = _player
          .createPositionStream(
            minPeriod: const Duration(milliseconds: 100),
            maxPeriod: const Duration(milliseconds: 200),
          )
          .listen((p) => onPosition(start + p));
    }
    unawaited(_player.play().catchError((Object _) => _finish(false)));
    return completer.future;
  }

  @override
  Future<void> stop() async {
    _finish(false);
    await _player.stop();
  }

  @override
  Future<void> dispose() async {
    _finish(false);
    await _player.dispose();
  }
}
