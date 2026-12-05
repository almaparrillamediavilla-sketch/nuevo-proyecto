import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/content/models.dart';
import '../../core/ui/cover_art.dart';
import '../../core/ui/seal.dart';
import '../../core/ui/theme.dart';
import '../route_detail/route_detail_page.dart';

enum _Theme {
  misterio('Misterio'),
  historica('Histórica'),
  romantica('Romántica'),
  navidad('Navidad');

  const _Theme(this.label);
  final String label;
}

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  _Theme? _filter;

  @override
  Widget build(BuildContext context) {
    final route = AppScope.of(context).route!;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(
            children: [
              const Icon(Icons.place_outlined, size: 20),
              const SizedBox(width: 4),
              Text('Córdoba', style: text.titleMedium),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.offline_pin_outlined, size: 16, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      'Funciona sin conexión',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text('Historias para recorrer a pie', style: text.displaySmall),
          const SizedBox(height: 20),
          if (_filter == null || _filter == _Theme.misterio)
            _FeaturedRoute(route: route)
          else
            _EmptyTheme(theme: _filter!),
          const SizedBox(height: 28),
          Text('Temáticas', style: text.titleLarge),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in _Theme.values)
                ChoiceChip(
                  label: Text(t.label),
                  selected: _filter == t,
                  onSelected: (v) => setState(() => _filter = v ? t : null),
                ),
            ],
          ),
          const SizedBox(height: 28),
          Text('En preparación', style: text.titleLarge),
          const SizedBox(height: 12),
          const _UpcomingRoute(
            title: 'Capas de Córdoba: de Corduba a Qurtuba',
            subtitle: 'Leer la ciudad por épocas · Histórica',
          ),
          const SizedBox(height: 28),
          OutlinedButton.icon(
            onPressed: () => _showCustomRoute(context),
            icon: const Icon(Icons.tune),
            label: const Text('Crear mi propia ruta'),
          ),
        ],
      ),
    );
  }

  void _showCustomRoute(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Próximamente', style: Theme.of(context).textTheme.headlineSmall),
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
}

class _FeaturedRoute extends StatelessWidget {
  const _FeaturedRoute({required this.route});

  final RouteContent route;

  @override
  Widget build(BuildContext context) {
    final seals = route.natures.where((n) => n != Nature.interpretation).take(2);
    return Material(
      color: AppColors.noche,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const RouteDetailPage()),
        ),
        child: Theme(
          data: buildTourTheme(),
          child: SizedBox(
            height: 340,
            child: CoverArt(
              arches: 3,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      children: [for (final n in seals) _GlassSeal(nature: n)],
                    ),
                    const Spacer(),
                    Text(
                      route.title,
                      style: const TextStyle(
                        fontFamily: AppFonts.display,
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                        height: 1.1,
                        color: AppColors.pergamino,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Leyendas y misterios de las calles · Misterio',
                      style: TextStyle(color: AppColors.pergamino, fontSize: 15),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${route.stops.length} paradas · '
                      '${formatMinutes(route.totalDuration)} de audio · A pie',
                      style: const TextStyle(
                        color: AppColors.pergaminoTenue,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassSeal extends StatelessWidget {
  const _GlassSeal({required this.nature});

  final Nature nature;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
      decoration: BoxDecoration(
        color: AppColors.noche.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.nocheBorde),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Seal(nature, size: 18, color: AppColors.pergamino),
          const SizedBox(width: 6),
          Text(
            nature.label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.pergamino,
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingRoute extends StatelessWidget {
  const _UpcomingRoute({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: const SizedBox(
              width: 64,
              height: 64,
              child: CoverArt(arches: 1, seed: 3),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTheme extends StatelessWidget {
  const _EmptyTheme({required this.theme});

  final _Theme theme;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 160,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outline),
      ),
      child: Text(
        'Todavía no hay rutas de la temática ${theme.label} en Córdoba.',
        textAlign: TextAlign.center,
        style: TextStyle(color: scheme.onSurfaceVariant),
      ),
    );
  }
}
