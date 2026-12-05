import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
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
                for (final s in r.content.stops)
                  _Stamp(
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
  const _Stamp({required this.city, required this.number, required this.title, this.date});

  final String city;
  final int number;
  final String title;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final got = date != null;
    final scheme = Theme.of(context).colorScheme;
    final ink = got ? AppColors.rojo : scheme.outline;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: got ? Colors.white : scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outline),
      ),
      child: Column(
        children: [
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: Transform.rotate(
                angle: got ? -0.12 : 0,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: ink, width: 3),
                  ),
                  padding: const EdgeInsets.all(5),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: ink, width: 1.2),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          city.toUpperCase(),
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 1.6,
                            color: ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '$number',
                          style: TextStyle(
                            fontFamily: AppFonts.display,
                            fontSize: 30,
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                        if (got)
                          Text(
                            '${date!.day} ${_months[date!.month - 1].substring(0, 3)} ${date!.year}',
                            style: TextStyle(fontSize: 9, color: ink),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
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
              color: got ? scheme.onSurface : scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
