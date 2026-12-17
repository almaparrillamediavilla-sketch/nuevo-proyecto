import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/content/catalog.dart';
import '../../core/routing/custom_route.dart';
import '../../core/ui/controls.dart';
import '../../core/ui/route_card.dart';
import '../../core/ui/theme.dart';
import '../create/create_route_page.dart';
import '../explore/explore_page.dart';
import '../route_detail/route_detail_page.dart';
import '../settings/settings_page.dart';

/// Los apartados de Mis rutas.
enum LibrarySegment {
  inProgress('En curso'),
  saved('Guardadas'),
  created('Creadas'),
  finished('Terminadas');

  const LibrarySegment(this.label);

  final String label;
}

/// Las rutas de la persona, de todas las ciudades: empezadas, guardadas,
/// creadas y terminadas. Ni el catálogo ni los ajustes.
class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key, required this.onOpenTab});

  /// Para ir a Explorar desde los avisos de lista vacía.
  final ValueChanged<int> onOpenTab;

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  /// Elegido a mano; sin elegir, el primero que tenga algo.
  LibrarySegment? _segment;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final progress = {for (final r in state.playableRoutes) r: state.progressOf(r)};
    final inProgress = [
      for (final e in progress.entries)
        if (e.value.inProgress) e.key,
    ]..sort((a, b) => progress[b]!.last!.compareTo(progress[a]!.last!));
    final finished = [
      for (final e in progress.entries)
        if (e.value.finished) e.key,
    ]..sort((a, b) => progress[b]!.last!.compareTo(progress[a]!.last!));
    final saved = [for (final id in state.bookmarks) ?state.catalog.entry(id)];
    final counts = {
      LibrarySegment.inProgress: inProgress.length,
      LibrarySegment.saved: saved.length,
      LibrarySegment.created: state.customRoutes.length,
      LibrarySegment.finished: finished.length,
    };
    final segment =
        _segment ??
        LibrarySegment.values.firstWhere(
          (s) => counts[s]! > 0,
          orElse: () => LibrarySegment.inProgress,
        );
    // Una vez a la vista, el apartado no cambia solo (por ejemplo, al quitar
    // la última guardada).
    if (TickerMode.valuesOf(context).enabled) _segment = segment;
    void explore() => widget.onOpenTab(0);
    Widget card(RouteEntry entry, {Widget? action}) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: RouteCard(
        facts: state.factsOf(entry),
        onTap: () => openRoute(context, entry),
        action: action,
      ),
    );
    final List<Widget> body = switch (segment) {
      LibrarySegment.inProgress =>
        inProgress.isEmpty
            ? [
                EmptyNote(
                  icon: Icons.headphones_outlined,
                  title: 'Todavía no has empezado ninguna ruta',
                  body: 'Las que empieces quedarán aquí, con la parada por la que vas.',
                  actionLabel: 'Explorar rutas',
                  onAction: explore,
                ),
              ]
            : [
                for (final r in inProgress)
                  card(
                    r.entry,
                    action: FilledButton.icon(
                      onPressed: () => openRoute(context, r.entry),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Continuar'),
                    ),
                  ),
              ],
      LibrarySegment.saved =>
        saved.isEmpty
            ? [
                EmptyNote(
                  icon: Icons.bookmark_border,
                  title: 'Todavía no has guardado ninguna ruta',
                  body: 'Toca el marcador de una ruta para tenerla aquí.',
                  actionLabel: 'Explorar rutas',
                  onAction: explore,
                ),
              ]
            : [for (final e in saved) card(e)],
      LibrarySegment.created => [
        if (state.customRoutes.isEmpty)
          EmptyNote(
            icon: Icons.timer_outlined,
            title: 'Todavía no has creado ninguna ruta',
            body: 'Dime cuánto tiempo tienes y te armo una con las historias de la ciudad.',
            actionLabel: 'Crear mi ruta',
            onAction: () => _create(context),
          )
        else ...[
          for (final c in state.customRoutes) ...[
            _CustomCard(saved: c),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            onPressed: () => _create(context),
            icon: const Icon(Icons.add),
            label: const Text('Crear otra ruta'),
          ),
        ],
      ],
      LibrarySegment.finished =>
        finished.isEmpty
            ? [
                EmptyNote(
                  icon: Icons.approval_outlined,
                  title: 'Todavía no has terminado ninguna ruta',
                  body: 'Una ruta se termina al escuchar todas sus paradas.',
                  actionLabel: 'Explorar rutas',
                  onAction: explore,
                ),
              ]
            : [
                for (final r in finished)
                  card(
                    r.entry,
                    action: OutlinedButton.icon(
                      onPressed: () => startTour(context, r),
                      icon: const Icon(Icons.replay),
                      label: const Text('Repetir'),
                    ),
                  ),
              ],
    };
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('mis rutas', style: text.displayMedium),
                ),
              ),
              const SettingsButton(),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Las tuyas, de todas las ciudades. Se guardan en este móvil.',
            style: TextStyle(color: context.inkSoft),
          ),
          const SizedBox(height: 16),
          // Los cuatro apartados a la vista, aunque ocupen dos filas.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in LibrarySegment.values)
                PopPill(
                  label: s.label,
                  count: counts[s],
                  selected: s == segment,
                  semanticLabel: '${s.label}, ${counts[s]}',
                  onTap: () => setState(() => _segment = s),
                ),
            ],
          ),
          const SizedBox(height: 20),
          ...body,
        ],
      ),
    );
  }

  void _create(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CreateRoutePage()));
  }
}

class _CustomCard extends StatelessWidget {
  const _CustomCard({required this.saved});

  final SavedRoute saved;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final chapters = state.chaptersOf(saved);
    return Material(
      color: context.card,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showSavedRoute(context, saved),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 6, 14),
          child: Row(
            children: [
              const Icon(Icons.route, size: 32),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(saved.title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 4),
                    if (_cityOf(state, saved) case final city?)
                      Text(
                        city.toUpperCase(),
                        style: monoLabel(color: context.inkSoft, weight: FontWeight.w700),
                      ),
                    Text(
                      savedRouteSummary(state, saved),
                      style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                    if (chapters != null)
                      Text(
                        chapters.map((c) => c.source.title).join(' · '),
                        style: const TextStyle(fontSize: 13),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Borrar ${saved.title}',
                onPressed: () => _confirmDelete(context, state),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, AppState state) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Borrar «${saved.title}»?'),
        content: const Text('Los sellos que conseguiste con ella se quedan en el pasaporte.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Borrar')),
        ],
      ),
    );
    if (go == true) await state.deleteCustomRoute(saved.id);
  }

  /// La ciudad de sus historias.
  static String? _cityOf(AppState state, SavedRoute saved) {
    final key = saved.chapters.firstOrNull?.route;
    final entry = key == null ? null : state.routeByKey(key)?.entry;
    return entry == null ? null : state.catalog.cityOf(entry)?.name;
  }
}
