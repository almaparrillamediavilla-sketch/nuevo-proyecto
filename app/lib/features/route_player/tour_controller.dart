import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:trigger_engine/trigger_engine.dart';

import '../../core/content/models.dart';
import '../../core/content/places.dart';
import '../../core/services/feedback.dart';
import '../../core/services/location.dart';
import '../../core/services/narrator.dart';
import '../../core/services/storage.dart';

/// Momento del recorrido.
enum TourPhase {
  /// Suena la presentación.
  intro,

  /// Camino de la siguiente parada.
  walking,

  /// Llegada detectada en una parada con confirmación.
  arrived,

  /// Suena la parada.
  atStop,

  /// Pregunta por la parada opcional.
  askOptional,

  /// Suena el cierre.
  closing,

  finished,
}

/// Orquesta el recorrido: lectura del guion por párrafos, GPS, llegadas y
/// sellos del pasaporte. No dibuja nada.
///
/// Las llegadas las detecta el motor de activación (`trigger_engine`) con el
/// punto aproximado de cada parada ([places]). Con [autoStart], la parada
/// empieza sola al llegar (vibra y suena); sin él, vibra y pregunta. Las
/// paradas manuales del guion (pistas de un juego delante del mismo sitio,
/// paradas que se oyen en cualquier parte) esperan siempre a «Ya estoy
/// aquí». La app no guarda la posición de nadie.
class TourController extends ChangeNotifier {
  TourController({
    required this.route,
    required this.narrator,
    required this.location,
    required this.storage,
    required this.feedback,
    this.places = StopPlaces.empty,
    this.city,
    this.autoStart = false,
    DateTime Function()? clock,
    this.paragraphGap = const Duration(milliseconds: 450),
    this.segmentGap = const Duration(milliseconds: 900),
  }) : _clock = clock ?? DateTime.now;

  final RouteContent route;
  final Narrator narrator;
  final LocationSource location;
  final AppStorage storage;
  final TourFeedback feedback;

  /// Punto aproximado de cada parada (`places.json`), para las que aún no
  /// tienen uno marcado.
  final StopPlaces places;

  /// Ciudad de la ruta, para buscar en la app de mapas una parada sin punto.
  final String? city;

  /// Las paradas empiezan solas al llegar, sin preguntar (ajuste de la app).
  final bool autoStart;
  final DateTime Function() _clock;
  final Duration paragraphGap;
  final Duration segmentGap;

  /// Radios de llegada y aviso con el punto aproximado de cada parada:
  /// anchos, porque el punto puede estar en medio del monumento y no donde
  /// se escucha. Con `near`, el de un lugar cercano.
  ///
  /// La app no guarda dónde estaba el móvil al llegar: con «Ya estoy aquí»
  /// se puede probar una parada desde casa, y esa posición no sería la del
  /// lugar.
  static const approxArrival = 50.0, approxApproach = 150.0;
  static const nearArrival = 80.0, nearApproach = 200.0;

  /// Ritmo de locución con el que se estimaron los guiones.
  static const wordsPerMinute = 150;

  TourPhase _phase = TourPhase.intro;
  int _target = 0;
  bool _approaching = false;
  bool _voiceAvailable = true;
  bool _started = false;
  bool _locating = false;
  LocationAccess? _access;
  GpsReading? _last;
  TriggerEngine? _engine;
  StreamSubscription<GpsReading>? _sub;
  Timer? _ticker;
  final Set<String> _pendingArrivals = {};
  final Set<String> _done = {};
  final Set<String> _onSite = {};
  final _notices = StreamController<String>.broadcast();

  List<Segment> _content = const [];
  int _seg = 0;
  int _para = 0;
  int _offset = 0;
  bool _playing = false;
  int _token = 0;
  bool _disposed = false;

  // ----- Estado para la interfaz -----

  TourPhase get phase => _phase;
  StopContent get targetStop => route.stops[_target];
  int get targetIndex => _target;
  bool get approaching => _approaching;
  bool get voiceAvailable => _voiceAvailable;
  LocationAccess? get locationAccess => _access;
  double? get gpsAccuracy => _last?.fix.accuracy;
  Stream<String> get notices => _notices.stream;

  /// La parada tiene punto aproximado: se mide la distancia y se avisa al
  /// acercarse.
  bool hasPlace(String stopId) => places.of(stopId) != null;

  /// Cómo empieza la parada al llegar: sola, preguntando o solo con «Ya
  /// estoy aquí». `null` si no hay punto con el que detectarla.
  ActivationMode? arrivalModeOf(String stopId) {
    final engine = _engine;
    if (engine == null) return null;
    for (final s in engine.stops) {
      if (s.id == stopId) return s.mode;
    }
    return null;
  }

  /// Punto con el que se mide la distancia: el aproximado del lugar.
  GeoPoint? _pointFor(String stopId) => places.of(stopId);

  /// Abre la parada en la app de mapas por su punto, no por su título: el de
  /// una pista («Pista 1: la mano») no es un sitio que el mapa encuentre.
  Future<bool> openInMapsApp(StopContent stop) =>
      openInMaps(stop.title, point: _pointFor(stop.id), city: city);

  /// Paradas escuchadas en este recorrido.
  Set<String> get completed => Set.unmodifiable(_done);

  /// Paradas en las que el GPS ha visto el móvil allí en este recorrido: al
  /// escucharlas enteras, su cromo del álbum queda en color. Con «Ya estoy
  /// aquí» sin estar allí, queda en boceto. Solo se apunta la parada, nunca
  /// la posición.
  Set<String> get onSite => Set.unmodifiable(_onSite);

  /// Precisión mínima de una lectura para contar que se está en la parada.
  static const onSiteAccuracy = 50.0;

  /// Paradas de la ruta que se van a hacer: sin la opcional si se descarta.
  int get plannedStops => route.mainStops.length;

  List<Segment> get content => _content;
  int get segmentIndex => _seg;
  int get paragraphIndex => _para;
  int get charOffset => _offset;
  bool get isPlaying => _playing;
  Segment? get currentSegment => _content.isEmpty ? null : _content[_seg];
  String get currentParagraph => currentSegment == null ? '' : currentSegment!.paragraphs[_para];

  /// Parada cuyo contenido suena (o `null` en el cierre).
  StopContent? get playingStop => switch (_phase) {
    TourPhase.intro => route.intro,
    TourPhase.atStop => targetStop,
    _ => null,
  };

  /// Parada a la que lleva «Parada anterior»: `route.intro` es la
  /// presentación; `null` si no hay nada antes.
  StopContent? get previousStop {
    final i = _previousIndex;
    if (i == null) return null;
    return i < 0 ? route.intro : route.stops[i];
  }

  bool get canGoBack => _previousIndex != null;

  /// Índice de la parada anterior (-1 = presentación). Mientras suena una
  /// parada o se camina hacia ella, es la de antes; en la pregunta de la
  /// opcional, en el cierre y al terminar, la última que se ha hecho.
  int? get _previousIndex => switch (_phase) {
    TourPhase.intro => null,
    TourPhase.walking || TourPhase.arrived || TourPhase.atStop => _target - 1,
    TourPhase.askOptional || TourPhase.closing || TourPhase.finished => _target,
  };

  int get totalWords => _content.fold(0, (n, s) => n + s.wordCount);

  int get elapsedWords {
    if (_content.isEmpty) return 0;
    var n = 0;
    for (var i = 0; i < _seg; i++) {
      n += _content[i].wordCount;
    }
    final seg = _content[_seg];
    for (var i = 0; i < _para; i++) {
      n += countWords(seg.paragraphs[i]);
    }
    final para = seg.paragraphs[_para];
    return n + countWords(para.substring(0, _offset.clamp(0, para.length)));
  }

  Duration get estimatedElapsed => _wordsToDuration(elapsedWords);
  Duration get estimatedTotal => _wordsToDuration(totalWords);

  static Duration _wordsToDuration(int words) =>
      Duration(seconds: (words * 60 / wordsPerMinute).round());

  /// Distancia en línea recta a la siguiente parada, si se sabe dónde está
  /// (por su punto aproximado).
  double? get distanceToTarget {
    final p = _pointFor(targetStop.id);
    final last = _last;
    if (p == null || last == null) return null;
    return last.fix.position.distanceTo(p);
  }

  /// Giro hacia la siguiente parada respecto al rumbo de la marcha (grados).
  double? get turnToTarget {
    final p = _pointFor(targetStop.id);
    final last = _last;
    if (p == null || last == null || last.heading == null) return null;
    return (last.fix.position.bearingTo(p) - last.heading! + 360) % 360;
  }

  // ----- Acciones -----

  Future<void> start() async {
    if (_started) return;
    _started = true;
    _voiceAvailable = await narrator.init();
    _buildEngine();
    _startContent(route.intro.segments);
    // El permiso se pide antes, en «Antes de empezar»: aquí solo se mira,
    // para no volver a preguntar a quien acaba de decir que no.
    unawaited(_startLocation(ask: false));
  }

  /// Vuelve a intentar usar la ubicación: con [ask], pide el permiso (botón
  /// «Dar permiso»); sin él, solo mira si ya se dio (al volver de los
  /// ajustes del móvil).
  Future<void> retryLocation({bool ask = true}) async {
    if (_disposed || _sub != null || _phase == TourPhase.finished) return;
    await _startLocation(ask: ask);
  }

  /// Abre los ajustes del móvil que arreglan el problema de ubicación.
  Future<void> openLocationSettings() async {
    final access = _access;
    if (access != null) await location.openSettings(access);
  }

  void togglePlay() => _playing ? pause() : play();

  void play() {
    if (_playing || _content.isEmpty || !_voiceAvailable) return;
    _playing = true;
    final token = ++_token;
    _notify();
    unawaited(_loop(token));
  }

  void pause() {
    if (!_playing) return;
    _token++;
    _playing = false;
    unawaited(narrator.stop());
    _notify();
  }

  /// Siguiente parte del guion (o fin del contenido).
  void nextPart() {
    if (_content.isEmpty) return;
    final wasPlaying = _playing;
    _cancelPlayback();
    if (_seg + 1 < _content.length) {
      _seg++;
      _para = 0;
      _offset = 0;
      _notify();
      if (wasPlaying) play();
    } else {
      _notify();
      _onContentFinished();
    }
  }

  /// Vuelve al principio de la parte actual, o a la anterior si ya estaba ahí.
  void previousPart() {
    if (_content.isEmpty) return;
    final wasPlaying = _playing;
    _cancelPlayback();
    if (_para == 0 && _offset == 0 && _seg > 0) _seg--;
    _para = 0;
    _offset = 0;
    _notify();
    if (wasPlaying) play();
  }

  /// «Ya estoy aquí»: empieza la parada, estés donde estés. No guarda la
  /// posición: puede que solo se esté probando la ruta.
  Future<void> iAmHere() async {
    if (_phase != TourPhase.walking && _phase != TourPhase.arrived) return;
    final stop = targetStop;
    if (_engineHas(stop.id)) _engine!.manualArrival(stop.id, _clock());
    _beginStop();
  }

  /// Confirma una llegada detectada por el GPS.
  Future<void> confirmArrival() async {
    if (_phase != TourPhase.arrived) return;
    final stop = targetStop;
    final now = _clock();
    if (_engineHas(stop.id) && _engine!.statusOf(stop.id) == StopStatus.awaitingConfirmation) {
      _engine!.confirmArrival(stop.id, now);
    }
    _beginStop();
  }

  /// «Todavía no»: sigue caminando.
  void notYet() {
    if (_phase != TourPhase.arrived) return;
    unawaited(narrator.stop());
    _phase = TourPhase.walking;
    _notify();
  }

  /// Salta la siguiente parada sin escucharla.
  void skipStop() {
    if (_phase != TourPhase.walking && _phase != TourPhase.arrived) return;
    final id = targetStop.id;
    if (_engineHas(id)) _engine!.skip(id, _clock());
    _afterStop();
  }

  /// Vuelve a la parada anterior y la escucha desde el principio, sin
  /// terminar el recorrido. Al acabar, sigue el camino desde ella. También
  /// sirve para recuperar una parada saltada.
  void goToPreviousStop() {
    final i = _previousIndex;
    if (i == null) return;
    unawaited(narrator.stop());
    _approaching = false;
    if (_sub == null && _access == LocationAccess.granted) {
      unawaited(_startLocation(ask: false));
    }
    if (i < 0) {
      _target = 0;
      _phase = TourPhase.intro;
      _startContent(route.intro.segments);
      return;
    }
    _target = i;
    final id = targetStop.id;
    if (_engineHas(id)) _engine!.manualArrival(id, _clock());
    _beginStop();
  }

  /// Respuesta a «¿Seguís hasta la parada opcional?».
  void chooseOptional(bool go) {
    if (_phase != TourPhase.askOptional) return;
    if (go) {
      _goWalking(_target + 1);
    } else {
      _startClosing();
    }
  }

  /// Termina el recorrido: para la voz y el GPS.
  Future<void> exit() async {
    _cancelPlayback();
    await narrator.stop();
    await _stopLocation();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelPlayback();
    unawaited(narrator.stop());
    unawaited(_stopLocation());
    _notices.close();
    super.dispose();
  }

  // ----- Lectura del guion -----

  void _startContent(List<Segment> segments) {
    _cancelPlayback();
    _content = segments;
    _seg = 0;
    _para = 0;
    _offset = 0;
    _notify();
    play();
  }

  Future<void> _loop(int token) async {
    while (token == _token && !_disposed) {
      final seg = _content[_seg];
      final para = seg.paragraphs[_para];
      final base = _offset.clamp(0, para.length);
      final ok = await narrator.speak(
        para.substring(base),
        onProgress: (o) {
          if (token != _token) return;
          _offset = base + o;
          _notify();
        },
      );
      if (token != _token || _disposed) return;
      if (!ok) {
        _playing = false;
        _notify();
        return;
      }
      _offset = 0;
      if (_para + 1 < seg.paragraphs.length) {
        _para++;
        _notify();
        await _gap(para, seg.paragraphs[_para], paragraphGap);
      } else if (_seg + 1 < _content.length) {
        _seg++;
        _para = 0;
        _notify();
        await _gap(para, _content[_seg].paragraphs.first, segmentGap);
      } else {
        _token++;
        _playing = false;
        _notify();
        _onContentFinished();
        return;
      }
    }
  }

  /// Silencio entre dos párrafos, salvo si los dos vienen de una grabación
  /// que ya trae sus pausas: así la música y el ambiente siguen sin cortes.
  Future<void> _gap(String before, String after, Duration d) =>
      narrator.hasOwnPauses(before) && narrator.hasOwnPauses(after)
      ? Future<void>.value()
      : _delay(d);

  Future<void> _delay(Duration d) =>
      d == Duration.zero ? Future<void>.value() : Future<void>.delayed(d);

  void _cancelPlayback() {
    _token++;
    if (_playing) unawaited(narrator.stop());
    _playing = false;
  }

  void _onContentFinished() {
    switch (_phase) {
      case TourPhase.intro:
        _goWalking(0);
      case TourPhase.atStop:
        final id = targetStop.id;
        _done.add(id);
        unawaited(storage.addStamp(id, _clock()));
        if (_onSite.contains(id)) unawaited(storage.addCromo(id, _clock()));
        if (_engineHas(id)) _engine!.complete(id, _clock());
        _afterStop();
      case TourPhase.closing:
        _phase = TourPhase.finished;
        _content = const [];
        unawaited(_stopLocation());
        _notify();
      default:
        break;
    }
  }

  void _afterStop() {
    final next = _target + 1;
    if (next >= route.stops.length) {
      _startClosing();
    } else if (route.stops[next].optional) {
      _cancelPlayback();
      _content = const [];
      _phase = TourPhase.askOptional;
      _notify();
    } else {
      _goWalking(next);
    }
  }

  void _startClosing() {
    final tookOptional = route.stops.any((s) => s.optional && _done.contains(s.id));
    _phase = TourPhase.closing;
    _startContent([tookOptional ? route.closingFull : route.closingShort]);
  }

  void _goWalking(int index) {
    _cancelPlayback();
    _content = const [];
    _target = index;
    _phase = TourPhase.walking;
    _approaching = false;
    _notify();
    final id = targetStop.id;
    if (_pendingArrivals.remove(id)) {
      _arrive(needsConfirmation: arrivalModeOf(id) != ActivationMode.automatic);
    }
  }

  void _beginStop() {
    _pendingArrivals.remove(targetStop.id);
    _approaching = false;
    _phase = TourPhase.atStop;
    _startContent(targetStop.segments);
  }

  void _arrive({required bool needsConfirmation}) {
    feedback.arrived();
    if (!needsConfirmation) {
      _beginStop();
      return;
    }
    _phase = TourPhase.arrived;
    _notify();
    if (_voiceAvailable) {
      final stop = targetStop;
      unawaited(narrator.speak('Estás cerca: ${stop.title}.'));
    }
  }

  // ----- GPS -----

  void _buildEngine() {
    final stops = [
      for (final s in route.stops)
        if (places.of(s.id) case final p?)
          StopConfig(
            id: s.id,
            title: s.title,
            position: p,
            arrivalRadius: places.near.contains(s.id) ? nearArrival : approxArrival,
            approachRadius: places.near.contains(s.id) ? nearApproach : approxApproach,
            mode: _modeFor(s),
          ),
    ];
    _engine = stops.isEmpty ? null : TriggerEngine(stops: stops);
  }

  /// Las manuales del guion siguen siendo manuales. Con [autoStart], las
  /// demás empiezan solas; sin él, preguntan (el punto es aproximado y
  /// puede estar en medio del monumento).
  ActivationMode _modeFor(StopContent s) {
    if (s.mode == ActivationMode.manual) return ActivationMode.manual;
    if (autoStart) return ActivationMode.automatic;
    return ActivationMode.semiAutomatic;
  }

  bool _engineHas(String id) => _engine?.stops.any((s) => s.id == id) ?? false;

  Future<void> _startLocation({required bool ask}) async {
    if (_locating || _sub != null) return;
    _locating = true;
    try {
      _access = ask ? await location.ensurePermission() : await location.checkPermission();
    } on Object catch (e) {
      debugPrint('No se pudo comprobar la ubicación: $e');
      _access = LocationAccess.denied;
    } finally {
      _locating = false;
    }
    _notify();
    if (_access != LocationAccess.granted || _disposed || _sub != null) return;
    _sub = location.readings().listen(_onReading, onError: (_) {});
    _ticker = Timer.periodic(const Duration(seconds: 5), (_) {
      final engine = _engine;
      if (engine != null) _handle(engine.tick(_clock()));
    });
  }

  Future<void> _stopLocation() async {
    _ticker?.cancel();
    _ticker = null;
    await _sub?.cancel();
    _sub = null;
  }

  void _onReading(GpsReading reading) {
    _last = reading;
    final engine = _engine;
    if (engine != null) _handle(engine.process(reading.fix));
    _checkOnSite(reading.fix);
    _notify();
  }

  /// Con «Ya estoy aquí» el motor no avisa de la llegada; si de verdad se
  /// está allí, una lectura buena dentro del radio también cuenta.
  void _checkOnSite(LocationFix fix) {
    if (_phase != TourPhase.atStop && _phase != TourPhase.arrived) return;
    final id = targetStop.id;
    final p = _pointFor(id);
    if (p == null || fix.accuracy > onSiteAccuracy) return;
    final radius = places.near.contains(id) ? nearArrival : approxArrival;
    if (fix.position.distanceTo(p) <= radius) _onSite.add(id);
  }

  void _handle(List<TriggerEvent> events) {
    for (final e in events) {
      switch (e) {
        case ApproachingStop(:final stopId):
          if (_phase == TourPhase.walking && stopId == targetStop.id) {
            _approaching = true;
            feedback.approaching();
          }
        case ArrivalNeedsConfirmation(:final stopId):
          _onDetected(stopId, needsConfirmation: true);
        case StopActivated(:final stopId, :final cause) when cause == ActivationCause.automatic:
          _onDetected(stopId, needsConfirmation: false);
        default:
          break;
      }
    }
  }

  void _onDetected(String stopId, {required bool needsConfirmation}) {
    _onSite.add(stopId);
    if (_phase == TourPhase.walking && stopId == targetStop.id) {
      _arrive(needsConfirmation: needsConfirmation);
    } else if (!_done.contains(stopId)) {
      // Llega mientras suena otra cosa: se atiende al terminar (cola).
      _pendingArrivals.add(stopId);
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }
}
