import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/ui/stamp.dart';
import '../../core/ui/theme.dart';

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

/// Pasaporte: un sello por parada escuchada.
class PassportPage extends StatelessWidget {
  const PassportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final routes = state.playableRoutes;
    final all = [for (final r in routes) ...r.content.stops];
    final count = all.where((s) => state.stamps.containsKey(s.id)).length;
    // Primero las rutas empezadas; si no hay ninguna, la primera.
    final started = [
      for (final r in routes)
        if (r.content.stops.any((s) => state.stamps.containsKey(s.id))) r,
    ];
    final shown = started.isEmpty ? routes.take(1).toList() : started;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text('pasaporte', style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 8),
          Text(
            '$count de ${all.length} sellos en ${routes.length} '
            '${routes.length == 1 ? 'ruta' : 'rutas'}',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          for (final r in shown) ...[
            const SizedBox(height: 20),
            Text(r.content.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.82,
              children: [
                for (final (i, s) in r.content.stops.indexed)
                  _Stamp(
                    design: StampDesign.of(
                      routeKey: r.content.key,
                      topic: r.entry.topic,
                      stop: s,
                      index: i,
                    ),
                    city: state.catalog.cityOf(r.entry)?.name ?? '',
                    number: s.number,
                    title: s.title,
                    date: state.stamps[s.id],
                  ),
              ],
            ),
          ],
          if (count == 0)
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Text(
                'Escucha una parada entera para conseguir su sello.',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({
    required this.design,
    required this.city,
    required this.number,
    required this.title,
    this.date,
  });

  final StampDesign design;
  final String city;
  final int number;
  final String title;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final got = date != null;
    final scheme = Theme.of(context).colorScheme;
    final d = date;
    final footer = d == null
        ? city.toUpperCase()
        : '${city.toUpperCase()} · ${d.day} ${_months[d.month - 1].substring(0, 3).toUpperCase()} ${d.year}';
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: got ? Colors.white : scheme.surface,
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
    );
  }
}
