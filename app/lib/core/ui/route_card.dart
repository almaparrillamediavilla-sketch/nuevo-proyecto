import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../content/catalog.dart';
import '../routing/route_facts.dart';
import 'controls.dart';
import 'cover.dart';
import 'pop.dart';
import 'theme.dart';

/// Tarjeta de una ruta, la misma en Explorar y Mis rutas, para comparar de
/// un vistazo: temática, ciudad, duración total, paradas, inicio, progreso y
/// si está guardada. Solo lleva pegatina si hay algo que destacar: que aún
/// no se puede recorrer o que está terminada.
class RouteCard extends StatelessWidget {
  const RouteCard({super.key, required this.facts, required this.onTap, this.action});

  final RouteFacts facts;
  final VoidCallback onTap;

  /// Botón al pie («Continuar», «Repetir»), en Mis rutas.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final entry = facts.entry;
    final loaded = state.routeOf(entry);
    final progress = loaded == null ? null : state.progressOf(loaded);
    final sticker = entry.status != RouteStatus.available
        ? StatusSticker(entry.status, angle: -0.04)
        : (progress?.finished ?? false)
        ? const Sticker(label: 'Terminada', color: AppColors.lima, icon: Icons.check, angle: -0.04)
        : null;
    return Material(
      color: context.card,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox.square(dimension: 84, child: RouteCover(entry: entry, border: 4)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _TopicLine(entry: entry, city: facts.city?.name),
                        const SizedBox(height: 6),
                        if (sticker != null) ...[sticker, const SizedBox(height: 6)],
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
                          style: TextStyle(fontSize: 14, color: context.inkSoft, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                  _SaveButton(entry: entry),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (facts.total != null || facts.stops != null) ...[
                      const SizedBox(height: 12),
                      RouteFactsLine(facts: facts),
                    ],
                    if (progress != null && progress.started) ...[
                      const SizedBox(height: 12),
                      PopProgress(value: progress.heard, total: progress.total),
                      const SizedBox(height: 6),
                      Text(
                        progress.finished
                            ? 'Escuchadas las ${progress.total} paradas'
                            : '${progress.heard} de ${progress.total} paradas escuchadas'
                                  '${progress.next == null ? '' : ' · sigue en ${progress.next!.title}'}',
                        style: TextStyle(fontSize: 14, color: context.inkSoft),
                      ),
                    ],
                    if (action != null) ...[const SizedBox(height: 12), action!],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «● MISTERIO · CÓRDOBA»: el color de la temática siempre va con su nombre.
class _TopicLine extends StatelessWidget {
  const _TopicLine({required this.entry, this.city});

  final RouteEntry entry;
  final String? city;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TopicDot(color: AppColors.tint(entry.topic.color), size: 11),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            [entry.topic.name, ?city].join(' · ').toUpperCase(),
            style: monoLabel(color: context.inkSoft, weight: FontWeight.w700),
            maxLines: 2,
          ),
        ),
      ],
    );
  }
}

/// Duración total, paradas y lugar de salida, siempre en ese orden.
class RouteFactsLine extends StatelessWidget {
  const RouteFactsLine({super.key, required this.facts});

  final RouteFacts facts;

  @override
  Widget build(BuildContext context) {
    final style = monoLabel(size: 12, color: context.ink, weight: FontWeight.w700);
    Widget item(IconData icon, String text, String semantics) => Semantics(
      label: semantics,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: context.ink),
          const SizedBox(width: 4),
          Flexible(child: Text(text.toUpperCase(), style: style)),
        ],
      ),
    );
    final total = facts.total;
    final stops = facts.stops;
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        if (total != null)
          item(
            Icons.schedule,
            'Unos ${formatMinutes(total)}',
            'Duración total estimada: unos ${formatMinutes(total)}',
          ),
        if (stops != null)
          item(
            Icons.pin_drop_outlined,
            facts.optionalStops == 0
                ? '$stops paradas'
                : '$stops paradas + ${facts.optionalStops} '
                      'opcional${facts.optionalStops == 1 ? '' : 'es'}',
            facts.optionalStops == 0
                ? '$stops paradas'
                : '$stops paradas y ${facts.optionalStops} opcional'
                      '${facts.optionalStops == 1 ? '' : 'es'}',
          ),
        if (facts.start != null)
          item(Icons.flag_outlined, 'Sale de ${facts.start}', 'Sale de ${facts.start}'),
      ],
    );
  }
}

/// Guardar para después. Queda en el móvil y aparece en Mis rutas.
class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.entry});

  final RouteEntry entry;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final saved = state.isBookmarked(entry);
    return IconButton(
      tooltip: saved ? 'Quitar de guardadas: ${entry.title}' : 'Guardar ruta: ${entry.title}',
      isSelected: saved,
      icon: Icon(Icons.bookmark_border, color: context.ink),
      selectedIcon: Icon(Icons.bookmark, color: context.ink),
      onPressed: () async {
        final messenger = ScaffoldMessenger.maybeOf(context);
        await state.toggleBookmark(entry);
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(saved ? 'Quitada de guardadas.' : 'Guardada en Mis rutas › Guardadas.'),
            ),
          );
      },
    );
  }
}
