import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

import 'album.dart';
import 'collection.dart';
import 'content/album_art.dart';
import 'content/catalog.dart';
import 'content/models.dart';
import 'content/photos.dart';
import 'content/places.dart';
import 'content/recordings.dart';
import 'routing/custom_route.dart';
import 'routing/route_builder.dart';
import 'routing/route_facts.dart';
import 'services/location.dart';
import 'services/storage.dart';
import 'ui/stamp.dart';

/// Una ruta que se puede recorrer, con sus guiones y grabaciones.
class LoadedRoute {
  const LoadedRoute({
    required this.entry,
    required this.content,
    this.recordings = Recordings.empty,
  });

  final RouteEntry entry;
  final RouteContent content;
  final Recordings recordings;

  /// Cuánta voz grabada tiene la ruta, para decirlo en su ficha.
  String get voiceNote {
    if (recordings.isEmpty) return 'todavía no hay voz grabada; la lee la voz del propio móvil.';
    if (recordings.complete) return 'toda la ruta tiene voz grabada, provisional.';
    final total = Recordings.blocksOf(content).length;
    final done = total - recordings.skipped.length;
    return 'hay voz grabada en $done de $total partes; el resto lo lee la voz del propio móvil.';
  }
}

/// Estado compartido por las pestañas: el catálogo, las rutas cargadas y lo
/// guardado en el móvil (puntos marcados y sellos).
class AppState extends ChangeNotifier {
  AppState({required this.storage, LocationSource? location})
    : location = location ?? GeolocatorLocationSource();

  final AppStorage storage;

  /// GPS y permiso de ubicación del móvil (en las pruebas, uno simulado).
  final LocationSource location;

  /// Las paradas empiezan solas al llegar (por defecto). Si no, el móvil
  /// vibra y pregunta.
  bool autoStart = true;

  Future<void> setAutoStart(bool value) async {
    autoStart = value;
    notifyListeners();
    await storage.saveAutoStart(value);
  }

  /// La intro de la primera vez ya se ha visto (o saltado). Null hasta
  /// que se lee del móvil.
  bool? welcomeSeen;

  Future<void> markWelcomeSeen() async {
    welcomeSeen = true;
    notifyListeners();
    await storage.saveWelcomeSeen();
  }

  Catalog catalog = Catalog.empty;
  PhotoIndex photos = PhotoIndex.empty;

  /// Ciudad que se enseña en Explorar (la primera activa si no hay otra).
  String? cityId;

  /// La ciudad se eligió a mano en la lista y queda guardada. Si no, se usa
  /// la más cercana a la ubicación, cuando ya hay permiso.
  bool cityChosen = false;

  /// Lo que salió al mirar la ubicación, para explicar por qué se enseña esa
  /// ciudad. Null si la ciudad se eligió a mano o no se ha mirado.
  CityGuess? cityGuess;

  /// Rutas que se pueden recorrer, por id del catálogo.
  Map<String, LoadedRoute> routes = {};

  /// Rutas que no se pudieron cargar y por qué.
  Map<String, Object> routeErrors = {};
  bool loaded = false;
  Object? loadError;
  Map<String, DateTime> stamps = {};

  /// Cromos en color: paradas escuchadas estando allí, con su fecha.
  Map<String, DateTime> cromos = {};

  /// Ilustraciones de los cromos que ya están hechas.
  AlbumArt albumArt = AlbumArt.empty;

  /// Dónde está cada parada, para las rutas a medida.
  StopPlaces places = StopPlaces.empty;

  /// Rutas creadas y guardadas, la más reciente primero.
  List<SavedRoute> customRoutes = [];

  /// Rutas del catálogo guardadas para después (ids), la más reciente primero.
  List<String> bookmarks = [];

  /// Claro, oscuro o según los ajustes del móvil (por defecto).
  final themeMode = ValueNotifier(ThemeMode.system);

  /// Lee la apariencia guardada. Va antes de pintar nada, para que la app no
  /// se abra en claro y cambie a oscuro.
  Future<void> loadThemeMode() async {
    try {
      final saved = await storage.loadThemeMode();
      themeMode.value = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
    } on Object catch (e) {
      debugPrint('No se pudo leer la apariencia: $e');
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    await storage.saveThemeMode(mode.name);
  }

  City? get city {
    final active = catalog.activeCities;
    if (active.isEmpty) return null;
    return active.firstWhere((c) => c.id == cityId, orElse: () => active.first);
  }

  /// Rutas cargadas, en el orden del catálogo.
  List<LoadedRoute> get playableRoutes => [for (final e in catalog.playable) ?routes[e.id]];

  LoadedRoute? routeOf(RouteEntry entry) => routes[entry.id];

  final _facts = <String, RouteFacts>{};

  /// Lo que se compara de una ruta: duración total, paradas, inicio… No
  /// cambia mientras la app está abierta, así que se calcula una vez.
  RouteFacts factsOf(RouteEntry entry) => _facts[entry.id] ??= RouteFacts.of(
    entry,
    city: catalog.cityOf(entry),
    content: routes[entry.id]?.content,
    places: places,
  );

  /// Cuánto se ha escuchado de una ruta que se puede recorrer.
  RouteProgress progressOf(LoadedRoute route) => RouteProgress.of(route.content, stamps);

  /// Nivel más alto del pasaporte en cada ciudad: no baja cuando llegan
  /// rutas nuevas.
  Map<String, int> levels = {};

  /// La colección del pasaporte con los sellos guardados o con [stamps].
  PassportCollection collection([Map<String, DateTime>? stamps]) => PassportCollection.of(
    catalog: catalog,
    routes: [for (final r in playableRoutes) (r.entry, r.content)],
    stamps: stamps ?? this.stamps,
    held: levels,
  );

  /// El álbum de una ciudad: una página por ruta, un cromo por parada.
  CityAlbum albumOf(CityCollection city) =>
      CityAlbum.of(city, cromos: cromos, art: albumArt, places: places, seen: seen);

  /// Lo ya visto del álbum (ver [CityAlbum.states]).
  Map<String, String> seen = {};

  /// Hay cromos o pegatinas nuevos en algún álbum.
  bool get albumNews => collection().cities.any((c) => albumOf(c).news > 0);

  /// Marca como vistos [ids] (cromos y pegatinas) tal como están ahora.
  Future<void> markSeen(Iterable<String> ids) async {
    final now = {for (final c in collection().cities) ...albumOf(c).states};
    var changed = false;
    for (final id in ids) {
      final state = now[id];
      if (state != null && seen[id] != state) {
        seen[id] = state;
        changed = true;
      }
    }
    if (!changed) return;
    notifyListeners();
    await storage.saveSeen(seen);
  }

  /// La primera vez, todo lo que ya había se da por visto: solo se marca lo
  /// que llegue después.
  Future<void> _keepSeen() async {
    final saved = await storage.loadSeen();
    if (saved != null) {
      seen = saved;
      return;
    }
    seen = {for (final c in collection().cities) ...albumOf(c).states};
    await storage.saveSeen(seen);
  }

  /// Guarda el nivel de cada ciudad si ha subido. La primera vez, quien venía
  /// de la versión 0.14 conserva el nivel que tenía con los números de antes.
  Future<void> _keepLevels() async {
    final saved = await storage.loadLevels();
    final kept = <String, int>{...?saved};
    if (saved == null) {
      for (final c in collection().cities) {
        kept[c.city.id] = legacyRank(c.stamps);
      }
    }
    levels = kept;
    var changed = saved == null;
    for (final MapEntry(:key, :value) in collection().ranks.entries) {
      if (value > (kept[key] ?? 0)) {
        kept[key] = value;
        changed = true;
      }
    }
    if (changed) await storage.saveLevels(kept);
  }

  bool isBookmarked(RouteEntry entry) => bookmarks.contains(entry.id);

  /// Guarda la ruta en «Mis rutas → Guardadas», o la quita si ya estaba.
  Future<void> toggleBookmark(RouteEntry entry) async {
    bookmarks = isBookmarked(entry)
        ? [
            for (final id in bookmarks)
              if (id != entry.id) id,
          ]
        : [entry.id, ...bookmarks];
    notifyListeners();
    await storage.saveBookmarks(bookmarks);
  }

  /// Ciudad elegida a mano: se guarda y ya no cambia sola con la ubicación.
  Future<void> selectCity(String id) async {
    cityId = id;
    cityChosen = true;
    cityGuess = null;
    notifyListeners();
    await storage.saveCity(id);
  }

  /// Enseña la ciudad con rutas más cercana al móvil. Con [ask], pide el
  /// permiso si aún se puede preguntar y deja de usar la ciudad guardada;
  /// sin él, solo mira si el permiso ya estaba concedido y no cambia una
  /// ciudad elegida a mano. Devuelve el permiso (null si algo falló) y lo
  /// calculado (null si no se supo dónde está el móvil).
  Future<(LocationAccess?, CityGuess?)> locateCity({required bool ask}) async {
    try {
      final access = ask ? await location.ensurePermission() : await location.checkPermission();
      if (access != LocationAccess.granted) return (access, null);
      final at = await location.roughPosition();
      final guess = at == null ? null : CityGuess.of(catalog, at);
      if (guess == null || (!ask && cityChosen)) return (access, guess);
      cityId = guess.city.id;
      cityGuess = guess;
      notifyListeners();
      if (cityChosen) {
        cityChosen = false;
        await storage.saveCity(null);
      }
      return (access, guess);
    } on Object catch (e) {
      debugPrint('No se pudo mirar la ubicación: $e');
      return (null, null);
    }
  }

  /// Dónde está el móvil ahora, para «Cerca de ti». Con [ask], pide el
  /// permiso si aún se puede preguntar. No se guarda en ningún sitio.
  Future<(LocationAccess?, GeoPoint?)> whereAmI({required bool ask}) async {
    try {
      final access = ask ? await location.ensurePermission() : await location.checkPermission();
      if (access != LocationAccess.granted) return (access, null);
      return (access, await location.currentPosition());
    } on Object catch (e) {
      debugPrint('No se pudo mirar la ubicación: $e');
      return (null, null);
    }
  }

  Future<void> load({
    required Future<Catalog> Function() catalog,
    required Future<RouteContent> Function(RouteEntry entry) route,
    Future<Recordings> Function(RouteContent route)? recordings,
    Future<PhotoIndex> Function()? photos,
    Future<StopPlaces> Function(Catalog catalog)? places,
    Future<AlbumArt> Function(Catalog catalog)? albumArt,
  }) async {
    try {
      this.catalog = await catalog();
      _facts.clear();
      if (photos != null) this.photos = await photos();
      if (places != null) this.places = await places(this.catalog);
      if (albumArt != null) {
        this.albumArt = await albumArt(this.catalog).catchError((Object e) {
          debugPrint('No se pudieron leer las ilustraciones del álbum: $e');
          return AlbumArt.empty;
        });
      }
      for (final entry in this.catalog.playable) {
        try {
          final content = await route(entry);
          // Sin grabaciones, la ruta se lee con la voz del móvil.
          final recorded = recordings == null
              ? Recordings.empty
              : await recordings(content).catchError((_) => Recordings.empty);
          routes[entry.id] = LoadedRoute(entry: entry, content: content, recordings: recorded);
        } catch (e) {
          routeErrors[entry.id] = e;
          debugPrint('No se pudo cargar ${entry.id}: $e');
        }
      }
      if (routes.isEmpty && routeErrors.isNotEmpty) loadError = routeErrors.values.first;
      final saved = await storage.loadCity();
      if (saved != null && this.catalog.loaded.containsKey(saved)) {
        cityId = saved;
        cityChosen = true;
      }
      // Las versiones anteriores guardaban dónde estaba el móvil al llegar a
      // una parada; podía no ser el lugar (se puede probar desde casa).
      await storage.clearPoints();
      loaded = true;
      await refresh();
      // Sin preguntar nada: solo si el permiso ya estaba concedido.
      if (!cityChosen) unawaited(locateCity(ask: false));
    } catch (e) {
      loadError = e;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    stamps = _migrate(await storage.loadStamps());
    cromos = await storage.loadCromos();
    bookmarks = List.of(await storage.loadBookmarks());
    autoStart = await storage.loadAutoStart() ?? true;
    welcomeSeen = await storage.loadWelcomeSeen();
    if (loaded) {
      await _keepLevels();
      await _keepSeen();
    }
    customRoutes = [];
    for (final raw in await storage.loadCustomRoutes()) {
      try {
        customRoutes.add(SavedRoute.fromJson(raw));
      } on Object catch (e) {
        debugPrint('Ruta guardada ilegible: $e');
      }
    }
    notifyListeners();
  }

  // ----- Rutas a medida -----

  /// Ruta cargada por la carpeta de sus guiones.
  LoadedRoute? routeByKey(String key) =>
      playableRoutes.where((r) => r.content.key == key).firstOrNull;

  /// Cada ruta de la ciudad elegida, como historia para el motor.
  List<Candidate> get candidates {
    final ids = {for (final r in city?.routes ?? const <RouteEntry>[]) r.id};
    return [
      for (final r in playableRoutes)
        if (ids.contains(r.entry.id))
          Candidate(
            content: r.content,
            title: r.entry.title,
            topicId: r.entry.topic.id,
            topicName: r.entry.topic.name,
            paragraphTime: (p) =>
                r.recordings.durationOf(p) ??
                Duration(milliseconds: (countWords(p) * 60000 / 150).round() + 450),
          ),
    ];
  }

  RouteBuilder routeBuilder() =>
      RouteBuilder(candidates: candidates, places: places, heard: stamps.keys.toSet());

  /// La ruta a medida lista para recorrer: guiones montados y las grabaciones
  /// de todas sus historias.
  LoadedRoute customRoute(List<Chapter> chapters, {required String title, String? id}) {
    final sources = [for (final c in chapters) routeByKey(c.source.key)!];
    final first = sources.first.entry;
    final key = 'a-medida-${id ?? 'nueva'}';
    return LoadedRoute(
      entry: RouteEntry(
        id: key,
        title: title,
        topic: first.topic,
        status: RouteStatus.available,
        pitch: '',
        places: const [],
        scripts: key,
        cover: first.cover,
      ),
      content: composeRoute(
        chapters,
        key: key,
        title: title,
        walkNote: (c) => 'Empieza otra historia: «${c.source.title}».',
      ),
      recordings: Recordings.merge([for (final r in sources) r.recordings]),
    );
  }

  /// Capítulos de una ruta guardada; `null` si falta alguna de sus historias.
  List<Chapter>? chaptersOf(SavedRoute saved) {
    final byKey = {for (final c in candidates) c.key: c};
    final out = <Chapter>[];
    for (final c in saved.chapters) {
      final source = byKey[c.route];
      if (source == null) return null;
      out.add(Chapter(source, withOptional: c.optional && source.optionalStop != null));
    }
    return out.isEmpty ? null : out;
  }

  Future<void> saveCustomRoute(SavedRoute route) async {
    final all = [route, ...customRoutes.where((r) => r.id != route.id)];
    await storage.saveCustomRoutes([for (final r in all) r.toJson()]);
    await refresh();
  }

  Future<void> deleteCustomRoute(String id) async {
    await storage.saveCustomRoutes([
      for (final r in customRoutes)
        if (r.id != id) r.toJson(),
    ]);
    await refresh();
  }

  /// Sello de una parada con el diseño de su ruta de origen (también dentro
  /// de una ruta a medida).
  StampDesign? stampDesignOf(String stopId) {
    final key = stopId.substring(0, stopId.indexOf('/'));
    final r = routeByKey(key);
    if (r == null) return null;
    final i = r.content.stops.indexWhere((s) => s.id == stopId);
    if (i < 0) return null;
    return StampDesign.of(routeKey: key, topic: r.entry.topic, stop: r.content.stops[i], index: i);
  }

  /// Hasta la versión 0.3 solo había una ruta y las paradas se guardaban sin
  /// la carpeta de la ruta.
  static Map<String, T> _migrate<T>(Map<String, T> raw) {
    final out = <String, T>{};
    for (final e in raw.entries) {
      if (!e.key.contains('/')) out['pilot-r1/${e.key}'] = e.value;
    }
    for (final e in raw.entries) {
      if (e.key.contains('/')) out[e.key] = e.value;
    }
    return out;
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
