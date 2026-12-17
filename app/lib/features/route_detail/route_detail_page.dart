import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/content/models.dart';
import '../../core/routing/route_plan.dart';
import '../../core/services/location.dart';
import '../../core/ui/controls.dart';
import '../../core/ui/cover.dart';
import '../../core/ui/pop.dart';
import '../../core/ui/route_card.dart';
import '../../core/ui/seal.dart';
import '../../core/ui/theme.dart';
import '../route_overview/route_overview_page.dart';
import '../route_player/tour_page.dart';

/// Ficha de una ruta que se puede recorrer.
class RouteDetailPage extends StatelessWidget {
  const RouteDetailPage({super.key, required this.route});

  final LoadedRoute route;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final content = route.content;
    final entry = route.entry;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final progress = state.progressOf(route);
    final saved = state.isBookmarked(entry);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          [entry.topic.name, ?state.catalog.cityOf(entry)?.name].join(' · ').toUpperCase(),
          style: monoLabel(size: 12, color: context.ink, weight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: saved ? 'Quitar de guardadas' : 'Guardar ruta',
            isSelected: saved,
            icon: const Icon(Icons.bookmark_border),
            selectedIcon: const Icon(Icons.bookmark),
            onPressed: () => state.toggleBookmark(entry),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            sliver: SliverList.list(
              children: [
                SizedBox(
                  height: 230,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(child: RouteCover(entry: entry)),
                      if (progress.finished)
                        const Positioned(
                          top: 8,
                          right: 0,
                          child: Sticker(
                            label: 'Terminada',
                            color: AppColors.lima,
                            icon: Icons.check,
                            angle: 0.08,
                          ),
                        ),
                      Positioned(
                        left: 0,
                        bottom: 10,
                        child: Sticker(
                          label: '${content.stops.length} paradas',
                          color: AppColors.tint(entry.topic.color),
                          icon: Icons.place_outlined,
                          angle: -0.06,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                PhotoCredit(entry: entry),
                const SizedBox(height: 14),
                Text(content.title.toUpperCase(), style: posterStyle(48)),
                const SizedBox(height: 12),
                Text(
                  [
                    entry.pitch,
                    '${content.stops.length} paradas, '
                        '${formatMinutes(content.totalDuration)} de audio y el '
                        'móvil en el bolsillo.',
                  ].join(' '),
                  style: text.bodyLarge,
                ),
                const SizedBox(height: 12),
                RouteFactsLine(facts: state.factsOf(entry)),
                if (progress.started) ...[
                  const SizedBox(height: 16),
                  PopProgress(value: progress.heard, total: progress.total),
                  const SizedBox(height: 6),
                  Text(
                    progress.finished
                        ? 'Has escuchado las ${progress.total} paradas.'
                        : '${progress.heard} de ${progress.total} paradas escuchadas'
                              '${progress.next == null ? '' : ' · sigue en ${progress.next!.title}'}. '
                              'El recorrido vuelve a empezar por la presentación y puedes '
                              'saltarte las paradas que ya oíste.',
                    style: TextStyle(fontSize: 14, color: context.inkSoft),
                  ),
                ],
                const SizedBox(height: 16),
                if (entry.sensitive != null) ...[
                  _Notice(
                    icon: Icons.warning_amber_rounded,
                    color: AppColors.amarillo,
                    text: entry.sensitive!,
                  ),
                  const SizedBox(height: 10),
                ],
                _Notice(
                  icon: Icons.science_outlined,
                  color: null,
                  text: 'Versión de prueba: los guiones están en borrador; ${route.voiceNote}',
                ),
                const SizedBox(height: 24),
                Text('Cada parte del audio lleva su sello', style: text.titleMedium),
                const SizedBox(height: 12),
                for (final n in content.natures)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Seal(n, size: 30),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${n.label}  ',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                TextSpan(
                                  text: sealCue(n),
                                  style: TextStyle(color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_plan(state) case final plan?) ...[
                  const SizedBox(height: 20),
                  Text('El recorrido', style: text.titleLarge),
                  const SizedBox(height: 10),
                  RoutePlanTeaser(plan: plan, onTap: () => _overview(context)),
                  const SizedBox(height: 10),
                  GoogleMapsButtons(plan: plan),
                ],
                const SizedBox(height: 20),
                Text('Paradas', style: text.titleLarge),
                const SizedBox(height: 8),
                for (final s in content.stops)
                  _StopRow(
                    stop: s,
                    marked: state.points.containsKey(s.id),
                    heard: state.stamps.containsKey(s.id),
                  ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.menu_book_outlined),
                  title: const Text('Fuentes'),
                  subtitle: Text(
                    '${content.sources.length} referencias y cómo se consultó cada una',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showSources(context, content.sources),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              if (_plan(state) != null) ...[
                OutlinedButton.icon(
                  onPressed: () => _overview(context),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Ver la ruta'),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => startTour(context, route),
                  icon: const Icon(Icons.headphones),
                  label: Text(progress.finished ? 'Repetir' : 'Empezar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// El plano de la ruta, si la ciudad tiene los puntos de sus paradas.
  RoutePlan? _plan(AppState state) {
    final plan = RoutePlan.of(route.content, places: state.places);
    return plan.unlocated == plan.stops.length ? null : plan;
  }

  Future<void> _overview(BuildContext context) async {
    final state = AppScope.of(context);
    final go = await showRouteOverview(
      context,
      title: route.content.title,
      plan: _plan(state)!,
      listen: route.content.totalDuration,
      label: [route.entry.topic.name, ?state.catalog.cityOf(route.entry)?.name].join(' · '),
    );
    if (go && context.mounted) await startTour(context, route);
  }
}

/// Antes de empezar (o repetir) un recorrido, los consejos; después, el
/// recorrido; al volver, los sellos nuevos.
Future<void> startTour(BuildContext context, LoadedRoute route) async {
  final go = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (context) => const _BeforeStartSheet(),
  );
  if (go != true || !context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TourPage(route: route)));
  if (context.mounted) await AppScope.of(context).refresh();
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.color, required this.text});

  /// Un tinte de temática, o null para el papel de las tarjetas.

  final IconData icon;
  final Color? color;
  final String text;

  @override
  Widget build(BuildContext context) {
    // Sobre un tinte, tinta negra en los dos modos.
    final ink = color == null ? context.ink : AppColors.tinta;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color ?? context.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ink, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 14, height: 1.4, color: ink)),
          ),
        ],
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({required this.stop, required this.marked, required this.heard});

  final StopContent stop;
  final bool marked;

  /// Tiene sello: se escuchó entera.
  final bool heard;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final parts = [describeNatures(stop.natures), if (stop.observation != null) 'Para mirar'];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: stop.optional ? scheme.surfaceContainer : scheme.primary,
            foregroundColor: stop.optional ? scheme.onSurface : scheme.onPrimary,
            child: Text('${stop.number}', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stop.optional ? '${stop.title} (opcional)' : stop.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  parts.join(' · '),
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
                if (heard)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        Icon(Icons.approval, size: 14, color: scheme.primary),
                        const SizedBox(width: 4),
                        Text(
                          'Escuchada: sello en el pasaporte',
                          style: TextStyle(fontSize: 12, color: scheme.primary),
                        ),
                      ],
                    ),
                  ),
                if (marked)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        Icon(Icons.my_location, size: 14, color: scheme.primary),
                        const SizedBox(width: 4),
                        Text(
                          'Punto marcado: empezará sola',
                          style: TextStyle(fontSize: 12, color: scheme.primary),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatClock(stop.duration),
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// «Leyenda, hecho documentado e interpretación».
String describeNatures(List<Nature> natures) {
  final labels = [for (final (i, n) in natures.indexed) i == 0 ? n.label : n.label.toLowerCase()];
  if (labels.isEmpty) return 'Orientación';
  if (labels.length == 1) return labels.single;
  final last = labels.last;
  final l = last.toLowerCase();
  // «e» ante sonido /i/: «e interpretación», pero «y hecho».
  final iSound =
      l.startsWith('i') ||
      l.startsWith('í') ||
      (l.startsWith('hi') && !l.startsWith('hie') && !l.startsWith('hia'));
  final joiner = iSound ? ' e ' : ' y ';
  return '${labels.sublist(0, labels.length - 1).join(', ')}$joiner$last';
}

/// «Antes de empezar»: los consejos y el permiso de ubicación, pedido aquí y
/// explicado, para que cada parada pueda empezar sola al llegar.
class _BeforeStartSheet extends StatefulWidget {
  const _BeforeStartSheet();

  @override
  State<_BeforeStartSheet> createState() => _BeforeStartSheetState();
}

class _BeforeStartSheetState extends State<_BeforeStartSheet> with WidgetsBindingObserver {
  LocationAccess? _access;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Al volver de los ajustes del móvil, se mira otra vez.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    if (!mounted) return;
    final location = AppScope.of(context).location;
    LocationAccess access;
    try {
      access = await location.checkPermission();
    } on Object {
      access = LocationAccess.denied;
    }
    if (mounted) setState(() => _access = access);
  }

  /// Pide el permiso (la ventana del sistema) y empieza, lo conceda o no.
  Future<void> _askAndStart() async {
    setState(() => _asking = true);
    try {
      await AppScope.of(context).location.ensurePermission();
    } on Object {
      // Sin permiso, el recorrido sigue con «Ya estoy aquí».
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final access = _access;
    final granted = access == LocationAccess.granted;
    Widget tip(IconData icon, String title, String body, {Widget? extra}) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(body),
                ?extra,
              ],
            ),
          ),
        ],
      ),
    );
    final status = switch (access) {
      null => null,
      LocationAccess.granted => const _AccessLine(icon: Icons.check_circle, text: 'Permiso dado'),
      LocationAccess.denied => null,
      LocationAccess.deniedForever => const _AccessLine(
        icon: Icons.block,
        text:
            'Está bloqueado: actívalo en Ajustes del móvil › Permisos › Ubicación › '
            '«Mientras se usa la app».',
      ),
      LocationAccess.serviceDisabled => const _AccessLine(
        icon: Icons.location_disabled,
        text: 'La ubicación del móvil está apagada.',
      ),
    };
    final fixInSettings =
        access == LocationAccess.deniedForever || access == LocationAccess.serviceDisabled;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Antes de empezar', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            tip(
              Icons.headphones,
              'Con auriculares, mejor',
              'Y el volumen alto: la voz te acompaña entre paradas.',
            ),
            tip(
              Icons.near_me_outlined,
              'Tu ubicación, mientras dura el recorrido',
              state.autoStart
                  ? 'Así cada parada empieza sola al llegar: el móvil vibra y empieza '
                        'la historia, sin sacarlo del bolsillo. No se envía a ningún '
                        'sitio; se queda en el móvil.'
                  : 'Así el móvil vibra al llegar a cada parada y te pregunta si '
                        'empiezas. No se envía a ningún sitio; se queda en el móvil.',
              extra: status,
            ),
            tip(
              Icons.where_to_vote_outlined,
              'Si no avisa, «Ya estoy aquí»',
              'Empieza la parada a mano y guarda el punto para la próxima vez. Las '
                  'pistas de los juegos en familia esperan siempre a ese botón, para '
                  'ir a vuestro ritmo.',
            ),
            const SizedBox(height: 8),
            if (granted || access == null)
              FilledButton(
                onPressed: access == null ? null : () => Navigator.of(context).pop(true),
                child: const Text('Empezar'),
              )
            else if (fixInSettings) ...[
              FilledButton(
                onPressed: () => state.location.openSettings(access),
                child: Text(
                  access == LocationAccess.serviceDisabled ? 'Activar ubicación' : 'Abrir ajustes',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Empezar sin ubicación'),
              ),
            ] else ...[
              FilledButton.icon(
                onPressed: _asking ? null : _askAndStart,
                icon: const Icon(Icons.near_me_outlined),
                label: const Text('Permitir ubicación y empezar'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _asking ? null : () => Navigator.of(context).pop(true),
                child: const Text('Empezar sin ubicación'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AccessLine extends StatelessWidget {
  const _AccessLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

/// Lista de fuentes con su estado de consulta.
void showSources(BuildContext context, List<Source> sources) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, controller) {
        final scheme = Theme.of(context).colorScheme;
        return ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          children: [
            Text('Fuentes', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              'Lo que se cuenta en la ruta se apoya en estas referencias. '
              'Cada una dice cómo se consultó.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            for (final s in sources)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 40,
                      child: Text(
                        s.id,
                        style: TextStyle(fontWeight: FontWeight.w700, color: scheme.primary),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.citation, style: const TextStyle(fontSize: 14, height: 1.35)),
                          const SizedBox(height: 4),
                          Text(
                            '${s.kind} · ${s.status}',
                            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}
