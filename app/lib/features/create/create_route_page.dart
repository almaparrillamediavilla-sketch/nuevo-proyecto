import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

import '../../core/app_state.dart';
import '../../core/content/catalog.dart';
import '../../core/routing/custom_route.dart';
import '../../core/routing/route_builder.dart';
import '../../core/routing/route_plan.dart';
import '../../core/services/location.dart';
import '../../core/ui/controls.dart';
import '../../core/ui/theme.dart';
import '../route_overview/route_overview_page.dart';
import '../route_player/tour_page.dart';

/// Lugares conocidos desde los que empezar, con el punto de una parada que
/// está en ellos (o a su lado).
const startPlaces = <(String, String)>[
  ('la Mezquita-Catedral', 'corduba-qurtuba/02-mezquita-catedral'),
  ('el Puente Romano', 'corduba-qurtuba/04-puente-romano'),
  ('la plaza de las Tendillas', 'poetas/02-calle-juan-de-mena'),
  ('la plaza de la Corredera', 'tabernas/02-la-corredera'),
  ('la plaza del Potro', 'pilot-r1/04-plaza-del-potro'),
  ('la Torre de la Malmuerta', 'pilot-r1/01-torre-de-la-malmuerta'),
  ('el templo romano', 'corduba-qurtuba/01-templo-romano'),
  ('la Sinagoga', 'ciudad-1236/03-sinagoga'),
];

enum _From { anywhere, here, place }

/// «Crear mi propia ruta»: tres preguntas, una propuesta explicada y
/// ajustes. Todo en el móvil, sin conexión y sin IA (architecture.md §5).
class CreateRoutePage extends StatefulWidget {
  const CreateRoutePage({super.key, this.locate, this.initial});

  /// Posición actual; por defecto, el GPS del móvil. Para pruebas.
  final Future<GeoPoint?> Function()? locate;

  /// Para pruebas: abrir directamente con esta petición ya hecha.
  final RouteRequest? initial;

  @override
  State<CreateRoutePage> createState() => _CreateRoutePageState();
}

class _CreateRoutePageState extends State<CreateRoutePage> {
  final _topics = <String>{};
  var _minutes = 60;
  var _from = _From.anywhere;
  var _place = startPlaces.first.$2;
  var _pace = Pace.normal;
  var _locating = false;
  Proposal? _proposal;
  bool _saved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final initial = widget.initial;
    if (initial != null && _proposal == null) {
      _proposal = AppScope.of(context).routeBuilder().build(initial);
    }
  }

  Future<GeoPoint?> _here() async {
    if (widget.locate != null) return widget.locate!();
    final source = GeolocatorLocationSource();
    if (await source.ensurePermission() != LocationAccess.granted) return null;
    try {
      final r = await source.readings().first.timeout(const Duration(seconds: 20));
      return r.fix.position;
    } on Object {
      return null;
    }
  }

  Future<void> _create() async {
    final state = AppScope.of(context);
    GeoPoint? start;
    String? label;
    switch (_from) {
      case _From.anywhere:
        break;
      case _From.place:
        start = state.places.of(_place);
        label = startPlaces.firstWhere((p) => p.$2 == _place).$1;
      case _From.here:
        setState(() => _locating = true);
        start = await _here();
        if (!mounted) return;
        setState(() => _locating = false);
        if (start == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se pudo saber dónde estás. La ruta empieza donde mejor encaje.'),
            ),
          );
        } else {
          label = 'ti';
        }
    }
    _show(
      RouteRequest(
        topics: Set.of(_topics),
        minutes: _minutes,
        start: start,
        startLabel: label,
        pace: _pace,
      ),
    );
  }

  void _show(RouteRequest request) {
    setState(() {
      _proposal = AppScope.of(context).routeBuilder().build(request);
      _saved = false;
    });
  }

  String _title(Proposal p) {
    final catalog = AppScope.of(context).catalog;
    final r = p.request;
    if (r.surprise) return 'Ruta sorpresa';
    final names = [
      for (final t in catalog.topics)
        if (r.topics.contains(t.id)) t.name,
    ];
    if (names.length == 1) return 'Ruta de ${names.first}';
    return 'Ruta de ${names.sublist(0, names.length - 1).join(', ')} y ${names.last}';
  }

  @override
  Widget build(BuildContext context) {
    final p = _proposal;
    return PopScope(
      canPop: p == null || widget.initial != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _proposal = null);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(p == null ? 'Crear mi propia ruta' : 'Tu ruta')),
        body: SafeArea(child: p == null ? _form(context) : _result(context, p)),
      ),
    );
  }

  // ----- Las tres preguntas -----

  Widget _form(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final topics = state.city?.topics(state.catalog) ?? state.catalog.topics;
    return ListView(
      key: const ValueKey('formulario'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(
          'La app junta historias ya escritas para que quepan en tu tiempo, '
          'con poco camino entre ellas. Sin conexión.',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        Text('1. ¿Qué te apetece?', style: text.titleLarge),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            PopPill(
              label: 'Sorpréndeme',
              selected: _topics.isEmpty,
              onTap: () => setState(_topics.clear),
            ),
            for (final t in topics)
              PopPill(
                label: t.name,
                dot: AppColors.tint(t.color),
                selected: _topics.contains(t.id),
                onTap: () => setState(
                  () => _topics.contains(t.id) ? _topics.remove(t.id) : _topics.add(t.id),
                ),
              ),
          ],
        ),
        const SizedBox(height: 28),
        Text('2. ¿Cuánto tiempo tienes?', style: text.titleLarge),
        const SizedBox(height: 10),
        _minutesChips(),
        const SizedBox(height: 28),
        Text('3. ¿Desde dónde empiezas?', style: text.titleLarge),
        const SizedBox(height: 6),
        RadioGroup<_From>(
          groupValue: _from,
          onChanged: (v) => setState(() => _from = v!),
          child: Column(
            children: [
              const RadioListTile(
                contentPadding: EdgeInsets.zero,
                value: _From.anywhere,
                title: Text('Me da igual'),
                subtitle: Text('Empieza donde mejor encaje'),
              ),
              const RadioListTile(
                contentPadding: EdgeInsets.zero,
                value: _From.here,
                title: Text('Desde donde estoy'),
                subtitle: Text(
                  'Usa tu ubicación una vez; solo sale del móvil si abres la ruta en Google Maps',
                ),
              ),
              RadioListTile(
                contentPadding: EdgeInsets.zero,
                value: _From.place,
                title: const Text('Desde un sitio'),
                subtitle: _from == _From.place
                    ? DropdownButton<String>(
                        isExpanded: true,
                        value: _place,
                        items: [
                          for (final (name, id) in startPlaces)
                            if (state.places.of(id) != null)
                              DropdownMenuItem(value: id, child: Text(_capital(name))),
                        ],
                        onChanged: (v) => setState(() => _place = v!),
                      )
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Más opciones'),
          subtitle: Text('Ritmo: ${_pace.label.toLowerCase()}'),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in Pace.values)
                    PopPill(
                      label: p.label,
                      selected: _pace == p,
                      onTap: () => setState(() => _pace = p),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _locating || state.places.isEmpty ? null : _create,
          icon: _locating
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.route),
          label: Text(_locating ? 'Buscando dónde estás…' : 'Crear ruta'),
        ),
        if (state.places.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Esta ciudad aún no tiene los lugares de sus paradas.',
              style: TextStyle(color: scheme.error),
            ),
          ),
      ],
    );
  }

  Widget _minutesChips({void Function(int)? onPick}) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final m in const [45, 60, 90, 120])
        PopPill(
          label: '$m min',
          selected: (onPick == null ? _minutes : _proposal!.request.minutes) == m,
          onTap: () => onPick == null ? setState(() => _minutes = m) : onPick(m),
        ),
    ],
  );

  static String _capital(String s) => s[0].toUpperCase() + s.substring(1);

  // ----- La propuesta -----

  Widget _result(BuildContext context, Proposal p) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final r = p.request;
    return ListView(
      key: const ValueKey('propuesta'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(_title(p), style: text.headlineMedium),
        if (!p.isEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Unos ${p.total.inMinutes} min · ${p.chapters.length} '
            '${p.chapters.length == 1 ? 'historia' : 'historias'} · ${p.stopCount} paradas · '
            '${formatMeters(p.meters + (p.startMeters ?? 0))}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(
            '${p.listen.inMinutes} min escuchando, ${p.look.inMinutes} mirando y '
            '${p.walk.inMinutes} caminando',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
        if (!p.isEmpty) ...[
          const SizedBox(height: 16),
          RoutePlanTeaser(plan: _planOf(p), onTap: () => _overview(context, p)),
          const SizedBox(height: 10),
          GoogleMapsButtons(plan: _planOf(p)),
        ],
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          color: scheme.surfaceContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Por qué esta ruta', style: text.titleMedium),
                const SizedBox(height: 8),
                for (final n in p.notes)
                  Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('· $n')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        for (final (i, c) in p.chapters.indexed) ...[
          _ChapterCard(
            index: i + 1,
            chapter: c,
            onRemove: () => _show(
              r.copyWith(
                avoid: {...r.avoid, c.source.key},
                must: [
                  for (final k in r.must)
                    if (k != c.source.key) k,
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (p.others.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () => _pickOther(context, p),
            icon: const Icon(Icons.add),
            label: const Text('Añadir otra historia'),
          ),
        const SizedBox(height: 20),
        Text('Tiempo', style: text.titleMedium),
        const SizedBox(height: 8),
        _minutesChips(onPick: (m) => _show(r.copyWith(minutes: m))),
        const SizedBox(height: 28),
        if (!p.isEmpty) ...[
          FilledButton.icon(
            onPressed: () => _start(context, p),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Empezar'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _saved ? null : () => _save(context, p),
            icon: Icon(_saved ? Icons.check : Icons.bookmark_add_outlined),
            label: Text(_saved ? 'Guardada en Mis rutas' : 'Guardar'),
          ),
        ],
      ],
    );
  }

  Future<void> _pickOther(BuildContext context, Proposal p) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (sheet, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text('añadir', style: Theme.of(sheet).textTheme.displayMedium),
            const SizedBox(height: 8),
            for (final c in p.others)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(c.title),
                subtitle: Text('${c.topicName} · ${c.content.mainStops.length} paradas'),
                trailing: const Icon(Icons.add),
                onTap: () => Navigator.pop(sheet, c.key),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final r = p.request;
    // Lo que ya había se queda y la nueva se suma, aunque se pase de tiempo.
    _show(
      r.copyWith(
        must: {for (final c in p.chapters) c.source.key, picked}.toList(),
        avoid: {...r.avoid}..remove(picked),
      ),
    );
  }

  RoutePlan _planOf(Proposal p) {
    final state = AppScope.of(context);
    final r = p.request;
    return RoutePlan.of(
      state.customRoute(p.chapters, title: _title(p)).content,
      places: state.places,
      pace: r.pace,
      start: r.start,
      startLabel: r.startLabel,
    );
  }

  Future<void> _overview(BuildContext context, Proposal p) async {
    final go = await showRouteOverview(
      context,
      title: _title(p),
      plan: _planOf(p),
      listen: p.listen,
      label: 'Tu ruta',
      chapters: chapterStarts(p.chapters),
    );
    if (go && context.mounted) await _start(context, p);
  }

  Future<void> _start(BuildContext context, Proposal p) async {
    final state = AppScope.of(context);
    final route = state.customRoute(p.chapters, title: _title(p));
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => TourPage(route: route)));
    if (context.mounted) await state.refresh();
  }

  Future<void> _save(BuildContext context, Proposal p) async {
    final state = AppScope.of(context);
    final now = DateTime.now();
    await state.saveCustomRoute(
      SavedRoute(
        id: now.millisecondsSinceEpoch.toString(),
        title: _title(p),
        created: now,
        minutes: p.request.minutes,
        pace: p.request.pace,
        chapters: [for (final c in p.chapters) (route: c.source.key, optional: c.withOptional)],
        start: p.request.start,
        startLabel: p.request.startLabel == 'ti' ? savedHereLabel : p.request.startLabel,
      ),
    );
    if (mounted) setState(() => _saved = true);
  }
}

class _ChapterCard extends StatelessWidget {
  const _ChapterCard({required this.index, required this.chapter, required this.onRemove});

  final int index;
  final Chapter chapter;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = chapter;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: context.ink,
            foregroundColor: context.card,
            child: Text('$index', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.source.title, style: Theme.of(context).textTheme.titleMedium),
                Text(
                  '${c.source.topicName} · ${c.stops.length} paradas · '
                  '${c.listen.inMinutes} min de audio',
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                Text(
                  c.stops.map((s) => s.title.replaceAll(' (opcional)', '')).join(' · '),
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(tooltip: 'Quitar', onPressed: onRemove, icon: const Icon(Icons.close)),
        ],
      ),
    );
  }
}

/// Ruta guardada: rehace la propuesta y la abre en el reproductor.
Future<void> startSavedRoute(BuildContext context, SavedRoute saved) async {
  final state = AppScope.of(context);
  final chapters = state.chaptersOf(saved);
  if (chapters == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Falta alguna de sus historias en esta versión de la app.')),
    );
    return;
  }
  final route = state.customRoute(chapters, title: saved.title, id: saved.id);
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TourPage(route: route)));
  if (context.mounted) await state.refresh();
}

/// «Ver la ruta» de una ruta guardada; «Empezar» la abre en el reproductor.
Future<void> showSavedRoute(BuildContext context, SavedRoute saved) async {
  final state = AppScope.of(context);
  final chapters = state.chaptersOf(saved);
  if (chapters == null) {
    await startSavedRoute(context, saved); // avisa de lo que falta
    return;
  }
  final go = await showRouteOverview(
    context,
    title: saved.title,
    plan: RoutePlan.of(
      state.customRoute(chapters, title: saved.title, id: saved.id).content,
      places: state.places,
      pace: saved.pace,
      start: saved.start,
      startLabel: saved.startLabel,
    ),
    listen: chapters.fold(Duration.zero, (d, c) => d + c.listen),
    label: 'Mis rutas',
    chapters: chapterStarts(chapters),
  );
  if (go && context.mounted) await startSavedRoute(context, saved);
}

/// Número de la primera parada de cada historia → su título.
Map<int, String> chapterStarts(List<Chapter> chapters) {
  final out = <int, String>{};
  var n = 1;
  for (final c in chapters) {
    out[n] = c.source.title;
    n += c.stops.length;
  }
  return out;
}

/// Lo que se ve de una ruta guardada en «Mis rutas».
String savedRouteSummary(AppState state, SavedRoute saved) {
  final chapters = state.chaptersOf(saved);
  if (chapters == null) return 'Falta alguna de sus historias';
  final stops = chapters.fold(0, (n, c) => n + c.stops.length);
  final builder = state.routeBuilder();
  final request = RouteRequest(pace: saved.pace, start: saved.start);
  final minutes = builder.timeOf(chapters, request).inMinutes;
  final from = saved.start == null ? '' : ' · desde ${saved.startLabel ?? 'tu salida'}';
  return '${chapters.length} ${chapters.length == 1 ? 'historia' : 'historias'} · '
      '$stops paradas · unos $minutes min$from';
}

extension on City {
  List<Topic> topics(Catalog catalog) => [
    for (final t in catalog.topics)
      if (routes.any((r) => r.topic.id == t.id && r.playable)) t,
  ];
}
