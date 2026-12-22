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
  RecordedNarrator({required this.recordings, required this.player, required this.fallback});

  final Recordings recordings;
  final ClipPlayer player;
  final Narrator fallback;

  bool _fallbackReady = false;
  bool _fallbackActive = false;

  /// Último trozo grabado que sonó: decide cuál suena si un texto está
  /// grabado en más de un bloque.
  RecordedClip? _last;

  @override
  Future<bool> init() async {
    _fallbackReady = await fallback.init();
    return _fallbackReady || recordings.complete;
  }

  @override
  Future<bool> speak(String text, {void Function(int offset)? onProgress}) async {
    final hit = recordings.find(text, after: _last);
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
    final clip = _last = hit.clip;
    final length = clip.text.length;
    final speech = clip.speechEnd - clip.speechStart;
    final from = hit.skip == 0 ? clip.start : clip.speechStart + speech * (hit.skip / length);
    var last = -1;
    return player.play(
      clip.asset,
      from,
      clip.end,
      onPosition: onProgress == null || speech <= Duration.zero
          ? null
          : (position) {
              final done = (position - clip.speechStart).inMicroseconds / speech.inMicroseconds;
              final offset = (done.clamp(0.0, 1.0) * length).round() - hit.skip;
              if (offset < 0 || offset == last) return;
              last = offset;
              onProgress(offset);
            },
    );
  }

  @override
  bool hasOwnPauses(String text) => recordings.find(text) != null;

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
///
/// Deja el archivo cargado y, si el trozo que se pide empieza donde acabó el
/// anterior, sigue sonando sin parar ni volver a cargarlo: así la música y el
/// ambiente de una grabación no se cortan entre párrafos ni al cambiar de
/// parte. Si al acabar un trozo nadie pide el siguiente, se para.
class JustAudioClipPlayer implements ClipPlayer {
  JustAudioClipPlayer() {
    _ticks = _player
        .createPositionStream(
          minPeriod: const Duration(milliseconds: 40),
          maxPeriod: const Duration(milliseconds: 80),
        )
        .listen(_onTick);
    _states = _player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) {
        _complete(true);
        unawaited(_player.pause());
      }
    }, onError: (Object _) => _complete(false));
  }

  /// Distancia máxima entre donde va el audio y donde empieza el trozo pedido
  /// para seguir sin saltar (la posición se avisa cada 40-80 ms).
  static const _tolerance = Duration(milliseconds: 250);

  /// Si al acabar un trozo no llega el siguiente en este tiempo, se para.
  static const _idleStop = Duration(milliseconds: 500);

  /// Búsqueda exacta en MP3: los archivos son locales y pequeños.
  static const _options = ProgressiveAudioSourceOptions(
    androidExtractorOptions: AndroidExtractorOptions(
      mp3Flags: AndroidExtractorOptions.flagMp3EnableIndexSeeking,
    ),
  );

  final AudioPlayer _player = AudioPlayer();
  late final StreamSubscription<Duration> _ticks;
  late final StreamSubscription<PlayerState> _states;
  String? _asset;
  Completer<bool>? _current;
  bool _watching = false;
  Duration _end = Duration.zero;
  void Function(Duration position)? _onPosition;
  Timer? _idle;

  void _complete(bool completed) {
    final c = _current;
    _current = null;
    _watching = false;
    _onPosition = null;
    if (c != null && !c.isCompleted) c.complete(completed);
  }

  void _onTick(Duration position) {
    if (!_watching) return;
    _onPosition?.call(position);
    if (position >= _end) {
      _complete(true);
      _idle?.cancel();
      _idle = Timer(_idleStop, () => unawaited(_player.pause()));
    }
  }

  @override
  Future<bool> play(
    String asset,
    Duration start,
    Duration end, {
    void Function(Duration position)? onPosition,
  }) async {
    _complete(false);
    _idle?.cancel();
    final completer = _current = Completer<bool>();
    try {
      if (_asset != asset) {
        _asset = null;
        await _player.setAudioSource(
          ProgressiveAudioSource(Uri.parse('asset:///$asset'), options: _options),
          initialPosition: start,
        );
        _asset = asset;
      } else {
        final continuing =
            _player.playing &&
            _player.processingState != ProcessingState.completed &&
            (_player.position - start).abs() <= _tolerance;
        if (!continuing) await _player.seek(start);
      }
    } on Object {
      _asset = null;
      if (identical(_current, completer)) _complete(false);
      return completer.future;
    }
    if (!identical(_current, completer)) return completer.future;
    _end = end;
    _onPosition = onPosition;
    _watching = true;
    if (!_player.playing) {
      unawaited(
        _player.play().catchError((Object _) {
          if (identical(_current, completer)) _complete(false);
        }),
      );
    }
    return completer.future;
  }

  @override
  Future<void> stop() async {
    _complete(false);
    _idle?.cancel();
    await _player.pause();
  }

  @override
  Future<void> dispose() async {
    _complete(false);
    _idle?.cancel();
    await _ticks.cancel();
    await _states.cancel();
    await _player.dispose();
  }
}
