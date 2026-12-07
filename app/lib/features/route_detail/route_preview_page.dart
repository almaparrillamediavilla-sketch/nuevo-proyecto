import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/content/catalog.dart';
import '../../core/ui/cover.dart';
import '../../core/ui/pop.dart';
import '../../core/ui/theme.dart';

/// Ficha de una ruta que todavía no se puede recorrer: qué se quiere contar,
/// por dónde pasaría y en qué punto está cada lugar.
class RoutePreviewPage extends StatelessWidget {
  const RoutePreviewPage({super.key, required this.entry});

  final RouteEntry entry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final city = AppScope.of(context).catalog.cityOf(entry);
    final tint = AppColors.tint(entry.topic.color);
    final checked = entry.places.where((p) => p.check == PlaceCheck.checked).length;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${entry.topic.name} · ${city?.name ?? ''}'.toUpperCase(),
          style: monoLabel(size: 12, color: context.ink, weight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          SizedBox(
            height: 240,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: RouteCover(entry: entry, kind: BlobKind.flower, seed: entry.title.length),
                ),
                Positioned(top: 8, right: 0, child: StatusSticker(entry.status, angle: 0.09)),
                if (entry.minutes != null)
                  Positioned(
                    left: 0,
                    bottom: 10,
                    child: Sticker(
                      label: entry.minutes!,
                      color: tint,
                      icon: Icons.schedule,
                      angle: -0.06,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          PhotoCredit(entry: entry),
          const SizedBox(height: 14),
          Text(entry.title.toUpperCase(), style: posterStyle(48)),
          const SizedBox(height: 12),
          Text(entry.pitch, style: text.bodyLarge),
          if (entry.sensitive != null) ...[
            const SizedBox(height: 16),
            _Notice(
              icon: Icons.warning_amber_rounded,
              color: AppColors.amarillo,
              text: entry.sensitive!,
            ),
          ],
          const SizedBox(height: 16),
          _Notice(
            icon: Icons.do_not_disturb_on_outlined,
            color: null,
            text: '${_statusText(entry.status)} Todavía no se puede recorrer.',
          ),
          const SizedBox(height: 32),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: Text('por dónde', style: text.displayMedium)),
              Text('$checked DE ${entry.places.length} CONTRASTADOS', style: text.labelSmall),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Lugares candidatos. Pueden cambiar cuando se cierre la investigación.',
            style: TextStyle(color: text.labelSmall?.color),
          ),
          const SizedBox(height: 14),
          for (final p in entry.places) _PlaceRow(place: p),
        ],
      ),
    );
  }

  static String _statusText(RouteStatus s) => switch (s) {
    RouteStatus.available => 'Está lista.',
    RouteStatus.preparing =>
      'Hay investigación hecha y los guiones están en marcha. Se publicará '
          'cuando cada dato tenga fuente y el audio esté grabado.',
    RouteStatus.research => 'Se están buscando y contrastando fuentes; aún no hay guion.',
    RouteStatus.idea =>
      'Es una propuesta. Antes de escribirla hay que comprobar que hay '
          'historias con fuentes suficientes.',
  };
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
            child: Text(text, style: TextStyle(fontSize: 14.5, height: 1.4, color: ink)),
          ),
        ],
      ),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({required this.place});

  final CandidatePlace place;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(22)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CheckBadge(place.check),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place.name,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, height: 1.2),
                ),
                const SizedBox(height: 3),
                Text(
                  [place.check.label, ?place.note].join(' · '),
                  style: TextStyle(fontSize: 13.5, color: context.inkSoft, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
