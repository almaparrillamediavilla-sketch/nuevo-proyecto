import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/content/catalog.dart';
import '../../core/content/models.dart';
import '../../core/ui/cover.dart';
import '../../core/ui/pop.dart';
import '../../core/ui/seal.dart';
import '../../core/ui/theme.dart';
import '../route_detail/route_detail_page.dart';
import '../route_detail/route_preview_page.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  Topic? _filter;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final catalog = state.catalog;
    final city = state.city;
    final text = Theme.of(context).textTheme;
    if (city == null) {
      return const Center(child: Text('No hay ciudades en el catálogo.'));
    }
    final featured = [for (final r in city.routes) ?state.routeOf(r)].firstOrNull;
    final topics = [
      for (final t in catalog.topics)
        if (city.routesOf(t).isNotEmpty) t,
    ];
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(
            children: [
              _CityButton(city: city, onTap: () => _pickCity(context)),
              const Spacer(),
              Icon(Icons.offline_pin_outlined, size: 16, color: text.labelSmall?.color),
              const SizedBox(width: 4),
              Text('SIN CONEXIÓN', style: text.labelSmall),
            ],
          ),
          const SizedBox(height: 20),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(city.name.toUpperCase(), style: posterStyle(112)),
          ),
          const SizedBox(height: 10),
          Text(city.tagline, style: text.bodyLarge),
          const SizedBox(height: 24),
          if (featured != null) ...[_FeaturedCard(route: featured), const SizedBox(height: 36)],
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
          _TopicChips(
            topics: topics,
            city: city,
            selected: _filter,
            onSelect: (t) => setState(() => _filter = t),
          ),
          const SizedBox(height: 20),
          for (final t in _filter == null ? topics : [_filter!]) ...[
            _TopicSection(topic: t, routes: city.routesOf(t)),
            const SizedBox(height: 28),
          ],
          if (catalog.upcoming.isNotEmpty) ...[
            _UpcomingCities(cities: catalog.upcoming),
            const SizedBox(height: 28),
          ],
          _ActionRow(
            icon: Icons.tune,
            label: 'Crear mi propia ruta',
            onTap: () => _showCustomRoute(context),
          ),
          _ActionRow(
            icon: Icons.verified_outlined,
            label: 'Cómo se comprueba cada historia',
            onTap: () => _showChecks(context),
          ),
        ],
      ),
    );
  }

  void _pickCity(BuildContext context) {
    final state = AppScope.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ciudades', style: Theme.of(sheet).textTheme.displayMedium),
            const SizedBox(height: 16),
            for (final c in state.catalog.cities)
              ListTile(
                contentPadding: EdgeInsets.zero,
                enabled: c.status == CityStatus.active,
                title: Text(c.name),
                subtitle: Text(c.region),
                trailing: c.status == CityStatus.active
                    ? (c.id == state.city?.id ? const Icon(Icons.check) : null)
                    : const Sticker(label: 'Propuesta', angle: 0.04),
                onTap: () {
                  state.selectCity(c.id);
                  setState(() => _filter = null);
                  Navigator.pop(sheet);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showCustomRoute(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('próximamente', style: Theme.of(sheet).textTheme.displayMedium),
            const SizedBox(height: 12),
            const Text(
              'Elegirás cuánto tiempo tienes, qué te interesa y por dónde '
              'empiezas, y la app compondrá la ruta en el móvil con historias '
              'ya escritas y revisadas. Llegará cuando haya suficientes '
              'historias en cada temática.',
            ),
          ],
        ),
      ),
    );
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

class _CityButton extends StatelessWidget {
  const _CityButton({required this.city, required this.onTap});

  final City city;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Ciudad: ${city.name}. Cambiar de ciudad',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          decoration: BoxDecoration(
            color: AppColors.papel,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.tinta, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.place, size: 16),
              const SizedBox(width: 6),
              Text(
                city.name.toUpperCase(),
                style: monoLabel(size: 12, color: AppColors.tinta, weight: FontWeight.w700),
              ),
              const Icon(Icons.expand_more, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.route});

  final LoadedRoute route;

  @override
  Widget build(BuildContext context) {
    final entry = route.entry;
    final content = route.content;
    final seals = content.natures.where((n) => n != Nature.interpretation).take(3).toList();
    return Material(
      color: AppColors.papel,
      borderRadius: BorderRadius.circular(32),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openRoute(context, entry),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 210,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: RouteCover(entry: entry, kind: BlobKind.pebble, seed: 3),
                    ),
                    const Positioned(
                      top: 6,
                      right: 4,
                      child: StatusSticker(RouteStatus.available, angle: 0.08),
                    ),
                    Positioned(
                      left: 4,
                      bottom: 4,
                      child: Sticker(
                        label: entry.topic.name,
                        color: AppColors.tint(entry.topic.color),
                        angle: -0.07,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(entry.title.toUpperCase(), style: posterStyle(42)),
              const SizedBox(height: 8),
              Text(entry.pitch, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 12),
              Text(
                '${content.stops.length} PARADAS · '
                '${formatMinutes(content.totalDuration).toUpperCase()} DE AUDIO · A PIE'
                '${route.recordings.complete ? ' · VOZ GRABADA' : ''}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (final n in seals) ...[Seal(n, size: 22), const SizedBox(width: 6)],
                  Expanded(
                    child: Text(
                      seals.map((n) => n.label).join(' · '),
                      style: const TextStyle(fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => openRoute(context, entry),
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Ver la ruta'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicChips extends StatelessWidget {
  const _TopicChips({
    required this.topics,
    required this.city,
    required this.selected,
    required this.onSelect,
  });

  final List<Topic> topics;
  final City city;
  final Topic? selected;
  final ValueChanged<Topic?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          _CountChip(
            label: 'Todas',
            count: city.routes.length,
            selected: selected == null,
            onTap: () => onSelect(null),
          ),
          for (final t in topics)
            _CountChip(
              label: t.name,
              count: city.routesOf(t).length,
              selected: selected?.id == t.id,
              dot: AppColors.tint(t.color),
              onTap: () => onSelect(selected?.id == t.id ? null : t),
            ),
        ],
      ),
    );
  }
}

/// Píldora con contador («Misterio 6»).
class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.dot,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.papel : AppColors.tinta;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: selected,
        label: '$label, $count rutas',
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            height: 44,
            padding: const EdgeInsets.fromLTRB(14, 0, 6, 0),
            decoration: BoxDecoration(
              color: selected ? AppColors.tinta : AppColors.papel,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dot != null) ...[
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: dot,
                      shape: BoxShape.circle,
                      border: Border.all(color: fg),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: fg),
                ),
                const SizedBox(width: 8),
                Container(
                  constraints: const BoxConstraints(minWidth: 32),
                  height: 32,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.papel : AppColors.tinta,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: monoLabel(
                      size: 12,
                      weight: FontWeight.w700,
                      color: selected ? AppColors.tinta : AppColors.papel,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopicSection extends StatelessWidget {
  const _TopicSection({required this.topic, required this.routes});

  final Topic topic;
  final List<RouteEntry> routes;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: AppColors.tint(topic.color),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.tinta, width: 1.5),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(topic.name.toLowerCase(), style: text.headlineSmall)),
            Text('${routes.length}', style: text.labelSmall),
          ],
        ),
        const SizedBox(height: 4),
        Text(topic.pitch, style: TextStyle(color: text.labelSmall?.color)),
        const SizedBox(height: 12),
        for (var i = 0; i < routes.length; i++) ...[
          RouteTile(entry: routes[i], seed: i),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Fila de una ruta del catálogo.
class RouteTile extends StatelessWidget {
  const RouteTile({super.key, required this.entry, this.seed = 0});

  final RouteEntry entry;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final kind = BlobKind.values[seed % BlobKind.values.length];
    return Material(
      color: AppColors.papel,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openRoute(context, entry),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 84,
                child: RouteCover(
                  entry: entry,
                  kind: kind,
                  seed: seed + entry.title.length,
                  border: 4,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusSticker(entry.status, angle: seed.isEven ? -0.04 : 0.04),
                    const SizedBox(height: 8),
                    Text(
                      entry.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.pitch,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.tintaSuave,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.arrow_forward, size: 20),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingCities extends StatelessWidget {
  const _UpcomingCities({required this.cities});

  final List<CityRef> cities;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.tinta, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('PRÓXIMAS CIUDADES · POR DECIDIR', style: text.labelSmall),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 2,
            children: [
              for (final c in cities)
                Text(
                  c.name.toUpperCase(),
                  style: posterStyle(40, color: AppColors.tinta.withValues(alpha: 0.5)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Las temáticas son las mismas en todas las ciudades: cada ciudad '
            'nueva añade sus rutas sin cambiar la app.',
            style: TextStyle(fontSize: 14),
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
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.tinta, width: 1.5)),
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
