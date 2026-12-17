import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/content/catalog.dart';
import '../../core/routing/route_facts.dart';
import '../../core/services/location.dart';
import '../../core/ui/controls.dart';
import '../../core/ui/pop.dart';
import '../../core/ui/route_card.dart';
import '../../core/ui/theme.dart';
import '../create/create_route_page.dart';
import '../route_detail/route_detail_page.dart';
import '../route_detail/route_preview_page.dart';
import '../settings/settings_page.dart';
import 'explore_hero.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _search = TextEditingController();
  RouteFilter _filter = RouteFilter.none;

  /// Se cerró el aviso de la ciudad más cercana.
  bool _nearestClosed = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    setState(() => _filter = RouteFilter.none);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final catalog = state.catalog;
    final city = state.city;
    final text = Theme.of(context).textTheme;
    if (city == null) {
      return const Center(child: Text('No hay ciudades en el catálogo.'));
    }
    final all = [for (final r in city.routes) state.factsOf(r)];
    final f = _filter;
    final shown = [
      for (final r in all)
        if (f.matches(r)) r,
    ];
    int countWith(RouteFilter g) => all.where(g.matches).length;
    final topics = [
      for (final t in catalog.topics)
        if (city.routesOf(t).isNotEmpty) t,
    ];
    final topic = topics.where((t) => t.id == f.topicId).firstOrNull;
    final bands = [
      for (final b in DurationBand.values)
        if (all.any((r) => r.total != null && b.contains(r.total!))) b,
    ];
    // Mientras se escribe, los resultados suben arriba del todo.
    final searching = f.hasText;
    final resume = searching ? null : _resumeIn(state, city);
    final guess = switch (state.cityGuess) {
      final g? when !g.inCity && g.city.id == city.id && !_nearestClosed => g,
      _ => null,
    };
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(
            children: [
              CityPill(
                name: city.name,
                onTap: () async {
                  if (await showCityPicker(context)) _clear();
                },
              ),
              const Spacer(),
              const SettingsButton(),
            ],
          ),
          const SizedBox(height: 14),
          PopSearchField(
            controller: _search,
            hint: 'Busca un lugar, un tema o una ruta',
            onChanged: (v) => setState(() => _filter = _filter.withText(v)),
          ),
          if (!searching) ...[
            if (resume != null) ...[
              const SizedBox(height: 16),
              _ResumeCard(route: resume, city: city.name),
            ],
            const SizedBox(height: 18),
            CityHero(city: city),
            if (guess != null) ...[
              const SizedBox(height: 14),
              _NearestNote(guess: guess, onClose: () => setState(() => _nearestClosed = true)),
            ],
            const SizedBox(height: 18),
            const _CreateCard(),
          ],
          const SizedBox(height: 28),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: Text('rutas', style: text.displayMedium)),
              Text(
                '${city.routes.length} RUTAS · ${topics.length} TEMÁTICAS',
                style: text.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: 14),
          TopicStrip(
            city: city,
            topics: topics,
            selected: f.topicId,
            countOf: (id) => countWith(f.withTopic(id)),
            onSelect: (id) => setState(() => _filter = f.withTopic(id)),
          ),
          if (topic != null) ...[
            const SizedBox(height: 8),
            Text(topic.pitch, style: TextStyle(color: context.inkSoft)),
          ],
          if (bands.isNotEmpty) ...[
            const SizedBox(height: 16),
            const SectionLabel('Duración total · escuchar, mirar y caminar'),
            PillRow(
              children: [
                PopPill(
                  label: 'Cualquiera',
                  count: countWith(f.withDuration(null)),
                  selected: f.duration == null,
                  onTap: () => setState(() => _filter = f.withDuration(null)),
                ),
                for (final b in bands)
                  PopPill(
                    label: b.label,
                    count: countWith(f.withDuration(b)),
                    selected: f.duration == b,
                    onTap: () =>
                        setState(() => _filter = f.withDuration(f.duration == b ? null : b)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          if (!f.isEmpty)
            _ResultBar(
              count: shown.length,
              query: f.hasText ? f.text.trim() : null,
              onClear: _clear,
            ),
          if (shown.isEmpty)
            EmptyNote(
              icon: Icons.search_off,
              title: 'Ninguna ruta coincide',
              body: 'Prueba con otra palabra, otra temática u otra duración.',
              actionLabel: 'Ver todas las rutas',
              onAction: _clear,
            ),
          for (final r in shown) ...[
            RouteCard(facts: r, onTap: () => openRoute(context, r.entry)),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          _ActionRow(
            icon: Icons.verified_outlined,
            label: 'Cómo se comprueba cada historia',
            onTap: () => _showChecks(context),
          ),
        ],
      ),
    );
  }

  /// La ruta de esta ciudad empezada y sin terminar más reciente.
  LoadedRoute? _resumeIn(AppState state, City city) {
    LoadedRoute? best;
    DateTime? bestAt;
    for (final e in city.routes) {
      final r = state.routeOf(e);
      if (r == null) continue;
      final p = state.progressOf(r);
      if (!p.inProgress) continue;
      if (bestAt == null || p.last!.isAfter(bestAt)) {
        best = r;
        bestAt = p.last;
      }
    }
    return best;
  }

  void _showChecks(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('cómo se comprueba', style: Theme.of(sheet).textTheme.displayMedium),
            const SizedBox(height: 12),
            const Text(
              'Una ruta solo se puede recorrer cuando sus guiones están escritos '
              'y cada dato tiene fuente. Mientras tanto, su ficha enseña en qué '
              'punto está cada lugar:',
            ),
            const SizedBox(height: 16),
            for (final (check, text) in const [
              (PlaceCheck.checked, 'Consultado en al menos una fuente fiable.'),
              (PlaceCheck.pending, 'Dato conocido que falta comprobar en fuentes.'),
              (PlaceCheck.unknown, 'Pista con potencial; todavía sin datos.'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    CheckBadge(check),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${check.label}. ',
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            TextSpan(text: text),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Elegir ciudad: la más cercana con «Usar mi ubicación», las que se pueden
/// abrir y, aparte, las que vendrán. Devuelve si ha cambiado.
Future<bool> showCityPicker(BuildContext context) async {
  final state = AppScope.of(context);
  final before = state.city?.id;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _CityPicker(state: state),
  );
  return state.city?.id != before;
}

class _CityPicker extends StatefulWidget {
  const _CityPicker({required this.state});

  final AppState state;

  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  bool _locating = false;

  /// Por qué no se pudo usar la ubicación, si se intentó.
  String? _problem;
  LocationAccess? _fixable;

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _problem = null;
      _fixable = null;
    });
    final (access, guess) = await widget.state.locateCity(ask: true);
    if (!mounted) return;
    if (guess != null) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _locating = false;
      _problem = switch (access) {
        LocationAccess.denied => 'Sin permiso de ubicación. Elige la ciudad en la lista.',
        LocationAccess.deniedForever =>
          'El permiso de ubicación está desactivado para la app. Puedes activarlo en los '
              'ajustes del móvil o elegir la ciudad en la lista.',
        LocationAccess.serviceDisabled =>
          'La ubicación del móvil está apagada. Puedes encenderla o elegir la ciudad en '
              'la lista.',
        _ => 'No se ha podido saber dónde estás. Elige la ciudad en la lista.',
      };
      if (access == LocationAccess.deniedForever || access == LocationAccess.serviceDisabled) {
        _fixable = access;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final upcoming = state.catalog.upcoming;
    final yours = state.cityGuess?.upcoming?.id;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ciudades', style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              minTileHeight: 56,
              leading: _locating
                  ? const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Icon(Icons.near_me_outlined),
              title: const Text('Usar mi ubicación'),
              subtitle: Text(
                state.cityChosen || state.cityGuess == null
                    ? 'La ciudad con rutas más cercana. Se calcula en el móvil.'
                    : 'En uso: la ciudad con rutas más cercana.',
              ),
              trailing: !state.cityChosen && state.cityGuess != null
                  ? const Icon(Icons.check, semanticLabel: 'En uso')
                  : null,
              onTap: _locating ? null : _locate,
            ),
            if (_problem case final problem?)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(problem, style: TextStyle(fontSize: 14, color: context.inkSoft)),
                    if (_fixable case final access?)
                      TextButton(
                        onPressed: () => state.location.openSettings(access),
                        child: const Text('Abrir ajustes'),
                      ),
                  ],
                ),
              ),
            const Divider(height: 16),
            for (final c in state.catalog.activeCities)
              ListTile(
                contentPadding: EdgeInsets.zero,
                minTileHeight: 56,
                title: Text(c.name),
                subtitle: Text('${c.ref.region} · ${c.routes.length} rutas'),
                trailing: c.id == state.city?.id && state.cityChosen
                    ? const Icon(Icons.check, semanticLabel: 'Elegida')
                    : null,
                onTap: () {
                  state.selectCity(c.id);
                  Navigator.pop(context);
                },
              ),
            if (upcoming.isNotEmpty) ...[
              const SizedBox(height: 20),
              const SectionLabel('Próximamente'),
              for (final c in upcoming)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${c.name} · ${c.region}',
                          style: TextStyle(color: context.inkSoft, fontSize: 16),
                        ),
                      ),
                      Sticker(label: c.id == yours ? 'Tu zona' : 'Propuesta', angle: 0.04),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                'Las temáticas son las mismas en todas las ciudades: cada ciudad '
                'nueva añade sus rutas sin cambiar la app.',
                style: TextStyle(fontSize: 14, color: context.inkSoft),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Por qué se enseña esta ciudad cuando la ubicación queda lejos: la tuya
/// aún no tiene rutas y esta es la más cercana que sí.
class _NearestNote extends StatelessWidget {
  const _NearestNote({required this.guess, required this.onClose});

  final CityGuess guess;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final city = guess.city.name;
    final km = guess.roundedKm;
    final text = switch (guess.upcoming) {
      final upcoming? =>
        '${upcoming.name} llegará pronto. Mientras, la ciudad con rutas más cercana es '
            '$city, a unos $km km.',
      null =>
        'Todavía no hay rutas donde estás. La ciudad con rutas más cercana es $city, '
            'a unos $km km.',
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.chosenEdge, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.near_me_outlined, color: context.ink, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(color: context.ink, fontSize: 15)),
          ),
          IconButton(onPressed: onClose, icon: const Icon(Icons.close), tooltip: 'Cerrar el aviso'),
        ],
      ),
    );
  }
}

/// Abre la ficha de una ruta: la del recorrido si se puede hacer, si no, la
/// de lo que se está preparando.
void openRoute(BuildContext context, RouteEntry entry) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => switch (AppScope.of(context).routeOf(entry)) {
        final loaded? => RouteDetailPage(route: loaded),
        null => RoutePreviewPage(entry: entry),
      },
    ),
  );
}

/// La ruta empezada más reciente, con su siguiente parada. En oscuro, negro
/// con puntos, como el modo recorrido; en claro, tarjeta blanca, sin negro.
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.route, required this.city});

  final LoadedRoute route;
  final String city;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).progressOf(route);
    final light = Theme.of(context).brightness == Brightness.light;
    final ink = light ? context.ink : AppColors.claro;
    final soft = light ? context.inkSoft : AppColors.claroTenue;
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CONTINUAR DONDE LO DEJASTE',
            style: monoLabel(color: light ? soft : AppColors.acento, weight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            route.entry.title,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, height: 1.15, color: ink),
          ),
          const SizedBox(height: 4),
          Text(
            '$city · ${p.heard} de ${p.total} paradas'
            '${p.next == null ? '' : ' · sigue en ${p.next!.title}'}',
            style: TextStyle(fontSize: 14, color: soft),
          ),
          const SizedBox(height: 12),
          PopProgress(
            value: p.heard,
            total: p.total,
            fill: AppColors.acento,
            track: light ? Theme.of(context).colorScheme.surface : AppColors.nocheAlta,
            ink: ink,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: light
                ? null
                : FilledButton.styleFrom(
                    backgroundColor: AppColors.claro,
                    foregroundColor: AppColors.noche,
                  ),
            onPressed: () => openRoute(context, route.entry),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Continuar'),
          ),
        ],
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: light ? ColoredBox(color: context.card, child: content) : DotGrid(child: content),
    );
  }
}

/// «Crear mi ruta»: la acción destacada, arriba, del color de lo elegido.
class _CreateCard extends StatelessWidget {
  const _CreateCard();

  @override
  Widget build(BuildContext context) {
    final fg = context.onChosen;
    return Material(
      color: context.chosen,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: context.chosenEdge, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const CreateRoutePage())),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: fg, width: 1.5),
                ),
                child: Icon(Icons.timer_outlined, color: fg),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Crear mi ruta',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: fg),
                    ),
                    Text(
                      'Dime cuánto tiempo tienes',
                      style: TextStyle(fontSize: 15, color: fg.withValues(alpha: 0.85)),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cuántas rutas quedan con la búsqueda y los filtros, y cómo quitarlos.
class _ResultBar extends StatelessWidget {
  const _ResultBar({required this.count, required this.query, required this.onClear});

  final int count;
  final String? query;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final what = count == 1 ? '1 ruta' : '$count rutas';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                query == null ? what : '$what con «$query»',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: onClear,
            style: TextButton.styleFrom(
              foregroundColor: context.ink,
              minimumSize: const Size(48, 48),
            ),
            icon: const Icon(Icons.close, size: 18),
            label: const Text('Quitar filtros'),
          ),
        ],
      ),
    );
  }
}

/// Fila de acción grande, con flecha.
class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.ink, width: 1.5)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            const Icon(Icons.north_east, size: 22),
          ],
        ),
      ),
    );
  }
}
