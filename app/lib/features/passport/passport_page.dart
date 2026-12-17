import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/content/models.dart';
import '../../core/ui/controls.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/stamp.dart';
import '../../core/ui/theme.dart';
import '../explore/explore_page.dart';
import '../settings/settings_page.dart';

const _months = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// «3 de mayo de 2026».
String longDate(DateTime d) => '${d.day} de ${_months[d.month - 1]} de ${d.year}';

/// Pasaporte: un sello por parada escuchada, de todas las ciudades. Por
/// ciudad y por ruta, también las que aún no se han empezado.
class PassportPage extends StatelessWidget {
  const PassportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final routes = state.playableRoutes;
    bool got(StopContent s) => state.stamps.containsKey(s.id);
    final all = [for (final r in routes) ...r.content.stops];
    final count = all.where(got).length;
    final cities = [
      for (final c in state.catalog.activeCities)
        if (routes.any((r) => state.catalog.cityOf(r.entry)?.id == c.id)) c,
    ];
    final citiesStarted = cities
        .where(
          (c) => routes.any(
            (r) => state.catalog.cityOf(r.entry)?.id == c.id && r.content.stops.any(got),
          ),
        )
        .length;
    final progress = {for (final r in routes) r: state.progressOf(r)};
    final finished = progress.values.where((p) => p.finished).length;
    // Sugerencia: la siguiente parada de la ruta empezada más reciente.
    final resume =
        (progress.entries.where((e) => e.value.inProgress).toList()
              ..sort((a, b) => b.value.last!.compareTo(a.value.last!)))
            .firstOrNull;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 12, 32),
        children: [
          Row(
            children: [
              Expanded(child: Text('pasaporte', style: text.displayMedium)),
              IconButton(
                tooltip: 'Ajustes',
                icon: Icon(Icons.settings_outlined, color: context.ink),
                onPressed: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _Stat(value: '$count', label: 'de ${all.length} sellos'),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stat(
                          value: '$citiesStarted',
                          label: citiesStarted == 1 ? 'ciudad con sellos' : 'ciudades con sellos',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stat(
                          value: '$finished',
                          label: finished == 1 ? 'ruta terminada' : 'rutas terminadas',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (resume != null && resume.value.next != null)
                  _NextStamp(route: resume.key, stop: resume.value.next!)
                else if (count == 0)
                  Text(
                    'Escucha una parada entera para conseguir su sello.',
                    style: TextStyle(color: context.inkSoft),
                  ),
                for (final c in cities) ...[
                  const SizedBox(height: 24),
                  _CityHeader(
                    name: c.name,
                    got: [
                      for (final r in routes)
                        if (state.catalog.cityOf(r.entry)?.id == c.id) ...r.content.stops,
                    ].where(got).length,
                    total: [
                      for (final r in routes)
                        if (state.catalog.cityOf(r.entry)?.id == c.id) ...r.content.stops,
                    ].length,
                  ),
                  const SizedBox(height: 10),
                  for (final r in routes)
                    if (state.catalog.cityOf(r.entry)?.id == c.id) ...[
                      _RouteStamps(route: r, city: c.name, open: r == resume?.key),
                      const SizedBox(height: 10),
                    ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Un número grande y lo que cuenta.
class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
      decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(22)),
      child: Semantics(
        label: '$value $label',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: posterStyle(40)),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 14, color: context.inkSoft)),
          ],
        ),
      ),
    );
  }
}

/// «Tu siguiente sello»: la parada que falta en la ruta empezada.
class _NextStamp extends StatelessWidget {
  const _NextStamp({required this.route, required this.stop});

  final LoadedRoute route;
  final StopContent stop;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.tint(route.entry.topic.color),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openRoute(context, route.entry),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.tinta, width: 1.5),
          ),
          child: Row(
            children: [
              const Icon(Icons.approval_outlined, color: AppColors.tinta),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TU SIGUIENTE SELLO',
                      style: monoLabel(color: AppColors.tinta, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${stop.title}, en «${route.entry.title}»',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: AppColors.tinta,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward, color: AppColors.tinta),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nombre de la ciudad y cuántos sellos tiene.
class _CityHeader extends StatelessWidget {
  const _CityHeader({required this.name, required this.got, required this.total});

  final String name;
  final int got;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(name.toUpperCase(), style: posterStyle(40)),
              ),
            ),
            const SizedBox(width: 8),
            Text('$got/$total SELLOS', style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
        const SizedBox(height: 8),
        PopProgress(value: got, total: total),
      ],
    );
  }
}

/// Una ruta del pasaporte, plegable: sus sellos, conseguidos o no.
class _RouteStamps extends StatelessWidget {
  const _RouteStamps({required this.route, required this.city, required this.open});

  final LoadedRoute route;
  final String city;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final stops = route.content.stops;
    final got = stops.where((s) => state.stamps.containsKey(s.id)).length;
    final p = state.progressOf(route);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 2, 10, 6),
      decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(24)),
      child: FoldSection(
        initiallyOpen: open,
        leading: TopicDot(color: AppColors.tint(route.entry.topic.color), size: 14),
        title: route.entry.title,
        subtitle: [
          route.entry.topic.name,
          '$got de ${stops.length} sellos',
          if (p.finished) 'terminada' else if (got == 0) 'sin empezar',
        ].join(' · '),
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.82,
            children: [
              for (final (i, s) in stops.indexed)
                _Stamp(
                  design: StampDesign.of(
                    routeKey: route.content.key,
                    topic: route.entry.topic,
                    stop: s,
                    index: i,
                  ),
                  city: city,
                  number: s.number,
                  title: s.title,
                  date: state.stamps[s.id],
                  onTap: () => _showStamp(context, route, s, i, city),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Detalle de un sello: lugar, ruta, ciudad y, si se consiguió, cuándo.
void _showStamp(BuildContext context, LoadedRoute route, StopContent stop, int index, String city) {
  final date = AppScope.of(context).stamps[stop.id];
  final design = StampDesign.of(
    routeKey: route.content.key,
    topic: route.entry.topic,
    stop: stop,
    index: index,
  );
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: SizedBox(
                width: 200,
                height: 200,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: date != null ? Colors.white : sheet.card,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: sheet.ink, width: 1.5),
                  ),
                  child: StampIn(
                    play: date != null,
                    ink: design.ink,
                    delay: const Duration(milliseconds: 120),
                    child: StampArt(
                      design: design,
                      number: stop.number,
                      footer: _footer(city, date),
                      got: date != null,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(stop.title, style: Theme.of(sheet).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              '${route.entry.title} · $city',
              style: TextStyle(fontSize: 15, color: sheet.inkSoft),
            ),
            const SizedBox(height: 10),
            Text(
              date == null
                  ? 'Aún sin conseguir: escucha esta parada entera durante la ruta.'
                  : 'Conseguido el ${longDate(date)}.',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(sheet);
                openRoute(context, route.entry);
              },
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Ver la ruta'),
            ),
          ],
        ),
      ),
    ),
  );
}

String _footer(String city, DateTime? d) => d == null
    ? city.toUpperCase()
    : '${city.toUpperCase()} · ${d.day} ${_months[d.month - 1].substring(0, 3).toUpperCase()} ${d.year}';

class _Stamp extends StatelessWidget {
  const _Stamp({
    required this.design,
    required this.city,
    required this.number,
    required this.title,
    this.date,
    required this.onTap,
  });

  final VoidCallback onTap;
  final StampDesign design;
  final String city;
  final int number;
  final String title;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final got = date != null;
    final scheme = Theme.of(context).colorScheme;
    final footer = _footer(city, date);
    return Semantics(
      button: true,
      label: got
          ? 'Sello de $title, conseguido el ${longDate(date!)}'
          : 'Sello de $title, sin conseguir',
      excludeSemantics: true,
      child: Material(
        color: got ? Colors.white : scheme.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outline),
            ),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: StampArt(design: design, number: number, footer: footer, got: got),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    // El sello conseguido va en papel blanco también en oscuro.
                    color: got ? AppColors.tinta : scheme.onSurfaceVariant,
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
