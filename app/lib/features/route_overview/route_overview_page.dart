import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/routing/route_builder.dart';
import '../../core/routing/route_plan.dart';
import '../../core/services/feedback.dart';
import '../../core/ui/theme.dart';
import 'route_plan_view.dart';

/// Abre «Ver la ruta». Devuelve `true` si se pulsó «Empezar».
Future<bool> showRouteOverview(
  BuildContext context, {
  required String title,
  required RoutePlan plan,
  required Duration listen,
  String? label,
  String? city,
  Map<int, String> chapters = const {},
}) async =>
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RouteOverviewPage(
          title: title,
          plan: plan,
          listen: listen,
          label: label,
          city: city,
          chapters: chapters,
        ),
      ),
    ) ==
    true;

/// «Ver la ruta»: el plano y el camino de parada en parada, antes de empezar.
class RouteOverviewPage extends StatelessWidget {
  const RouteOverviewPage({
    super.key,
    required this.title,
    required this.plan,
    required this.listen,
    this.label,
    this.city,
    this.chapters = const {},
  });

  final String title;
  final RoutePlan plan;

  /// Lo que dura el audio de toda la ruta.
  final Duration listen;

  /// Temática y ciudad, en la cabecera.
  final String? label;

  /// Ciudad de la ruta, para la etiqueta de cada parada en la app de mapas.
  final String? city;

  /// En las rutas a medida: número de la primera parada de cada historia →
  /// su título.
  final Map<int, String> chapters;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final look = plan.look;
    final total = plan.total(listen);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          label?.toUpperCase() ?? 'VER LA RUTA',
          style: monoLabel(size: 12, color: context.ink, weight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(title.toUpperCase(), style: posterStyle(36)),
          const SizedBox(height: 10),
          Text(
            '${plan.stops.length} paradas · ${formatMeters(plan.meters + (plan.startMeters ?? 0))} '
            'a pie · unos ${_min(total)} min',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(
            '${_min(listen)} min escuchando, ${_min(look)} mirando y ${_min(plan.walk)} '
            'caminando a ritmo ${plan.pace.label.toLowerCase()}'
            '${plan.hasOptional ? ', con la parada opcional' : ''}.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: context.card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: context.ink, width: 1.5),
            ),
            child: RoutePlanView(plan: plan),
          ),
          const SizedBox(height: 12),
          GoogleMapsButtons(plan: plan),
          const SizedBox(height: 10),
          Text(
            streetMapFor(context, plan) != null
                ? 'El camino más corto a pie por las calles, calculado en el móvil con el '
                      'mapa de OpenStreetMap. Cada número es una parada. Google Maps puede '
                      'proponer otro camino, con su propia distancia.'
                : 'Plano aproximado, sin calles: cada número es una parada y la línea '
                      'marca el orden. Las distancias se calculan en línea recta y se les '
                      'suma un tercio por las vueltas de las calles. Google Maps dibuja el '
                      'camino por las calles, con su propia distancia.',
            style: TextStyle(fontSize: 13, height: 1.4, color: scheme.onSurfaceVariant),
          ),
          if (plan.unlocated > 0) ...[
            const SizedBox(height: 6),
            Text(
              plan.unlocated == 1
                  ? 'Una parada aún no tiene su punto: no sale en el mapa.'
                  : '${plan.unlocated} paradas aún no tienen su punto: no salen en el mapa.',
              style: TextStyle(fontSize: 13, color: scheme.error),
            ),
          ],
          const SizedBox(height: 24),
          Text('Paso a paso', style: text.titleLarge),
          const SizedBox(height: 8),
          if (plan.start != null)
            _Line(
              icon: Icons.trip_origin,
              text: switch (plan.startLabel) {
                null => 'Salida',
                'ti' => 'Salida: desde donde estás',
                final s => 'Salida: desde $s',
              },
            ),
          for (final (i, s) in plan.stops.indexed) ...[
            if (chapters[s.stop.number] case final chapter?)
              Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 2),
                child: Text(
                  'Historia ${chapters.keys.toList().indexOf(s.stop.number) + 1} · $chapter',
                  style: monoLabel(
                    size: 12,
                    color: scheme.onSurfaceVariant,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            if (i > 0 || plan.start != null)
              _Line(
                icon: Icons.directions_walk,
                text: s.meters == null
                    ? 'Tramo sin medir'
                    : '${formatMeters(s.meters!)} a pie · ${math.max(1, _min(s.walk!))} min',
              ),
            _StopLine(stop: s, city: city),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.headphones),
            label: const Text('Empezar el recorrido'),
          ),
        ),
      ),
    );
  }

  static int _min(Duration d) => (d.inSeconds / 60).round();
}

/// El plano en pequeño y lo que se camina; al tocarlo se abre «Ver la ruta».
class RoutePlanTeaser extends StatelessWidget {
  const RoutePlanTeaser({super.key, required this.plan, required this.onTap});

  final RoutePlan plan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: context.ink, width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            IgnorePointer(child: RoutePlanView(plan: plan, compact: true)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ver la ruta', style: Theme.of(context).textTheme.titleMedium),
                        Text(
                          '${formatMeters(plan.meters + (plan.startMeters ?? 0))} a pie · '
                          'el mapa y el camino de parada en parada',
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «Ver la ruta en Google Maps»: la ruta a pie, parada a parada, en la app
/// de Google Maps (o en el navegador). Si es larga, un botón por tramo.
class GoogleMapsButtons extends StatelessWidget {
  const GoogleMapsButtons({super.key, required this.plan});

  final RoutePlan plan;

  @override
  Widget build(BuildContext context) {
    final links = plan.googleMapsLinks();
    if (links.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (links.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Google Maps admite ${RoutePlan.mapsWaypoints + 2} puntos por ruta: '
              'esta va en ${links.length} partes.',
              style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
        for (final (i, link) in links.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
            child: OutlinedButton.icon(
              onPressed: () => _open(context, link.uri),
              icon: const Icon(Icons.directions),
              label: Text(
                links.length == 1
                    ? 'Ver la ruta en Google Maps'
                    : link.fromStart
                    ? 'Google Maps: salida a parada ${link.last}'
                    : 'Google Maps: paradas ${link.first} a ${link.last}',
              ),
            ),
          ),
      ],
    );
  }

  static Future<void> _open(BuildContext context, Uri uri) async {
    final ok = await openExternal(uri).catchError((Object _) => false);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No se pudo abrir Google Maps.')));
    }
  }
}

/// Salida o tramo a pie, en pequeño entre parada y parada.
class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final soft = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 32, child: Icon(icon, size: 18, color: soft)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 13, color: soft)),
          ),
        ],
      ),
    );
  }
}

class _StopLine extends StatelessWidget {
  const _StopLine({required this.stop, this.city});

  final PlanStop stop;
  final String? city;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = stop.stop;
    final where = switch (stop.source) {
      PointSource.place => null,
      PointSource.near => 'punto aproximado',
      PointSource.unknown => 'sin punto en el mapa',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: s.optional ? scheme.surfaceContainer : scheme.primary,
            foregroundColor: s.optional ? scheme.onSurface : scheme.onPrimary,
            child: Text('${s.number}', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.optional && !s.title.contains('(opcional)') ? '${s.title} (opcional)' : s.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  ['${formatClock(s.duration)} de audio', ?where].join(' · '),
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Abrir «${s.title}» en la app de mapas',
            onPressed: () => openInMaps(s.title, point: stop.point, city: city),
            icon: const Icon(Icons.open_in_new),
          ),
        ],
      ),
    );
  }
}
