import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/album.dart';
import '../../core/app_state.dart';
import '../../core/collection.dart';
import '../../core/content/models.dart';
import '../../core/services/feedback.dart';
import '../../core/services/narrator.dart';
import '../../core/services/recorded_narrator.dart';
import '../../core/ui/pop.dart';
import '../../core/ui/theme.dart';
import 'player_view.dart';
import 'tour_controller.dart';
import 'walk_view.dart';

/// Modo recorrido: pantalla oscura con el tinte de la temática (Misterio).
class TourPage extends StatefulWidget {
  const TourPage({super.key, required this.route, this.controller});

  final LoadedRoute route;

  /// Para pruebas y capturas; si falta, se crea con los servicios del móvil.
  final TourController? controller;

  @override
  State<TourPage> createState() => _TourPageState();
}

class _TourPageState extends State<TourPage> with WidgetsBindingObserver {
  TourController? _c;
  ClipPlayer? _player;

  /// La colección del pasaporte al empezar, para ver al final qué se ha
  /// conseguido.
  PassportCollection? _before;
  StreamSubscription<String>? _notices;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null) return;
    final state = AppScope.of(context);
    _before = state.collection();
    final c =
        widget.controller ??
        TourController(
          route: widget.route.content,
          narrator: _narrator(widget.route),
          location: state.location,
          storage: state.storage,
          feedback: HapticTourFeedback(),
          places: state.places,
          city: (state.catalog.cityOf(widget.route.entry) ?? state.city)?.name,
          autoStart: state.autoStart,
        );
    _c = c;
    _notices = c.notices.listen((message) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    });
    WidgetsBinding.instance.addObserver(this);
    unawaited(c.start());
  }

  Narrator _narrator(LoadedRoute route) {
    if (route.recordings.isEmpty) return DeviceNarrator();
    return RecordedNarrator(
      recordings: route.recordings,
      player: _player = JustAudioClipPlayer(),
      fallback: DeviceNarrator(),
    );
  }

  /// Al volver de los ajustes del móvil, mira si ya hay permiso o ubicación.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_c?.retryLocation(ask: false));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notices?.cancel();
    if (widget.controller == null) _c?.dispose();
    _player?.dispose();
    super.dispose();
  }

  Future<void> _requestExit() async {
    final c = _c!;
    if (c.phase == TourPhase.finished) {
      Navigator.of(context).pop();
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Terminar el recorrido?'),
        content: const Text('Las paradas que has escuchado quedan en tu pasaporte.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Seguir'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Terminar'),
          ),
        ],
      ),
    );
    if (leave != true || !mounted) return;
    await c.exit();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c!;
    return Theme(
      data: buildTourTheme(),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _requestExit();
        },
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) => AnnotatedRegion(
            value: statusBarFor(Brightness.dark),
            child: Scaffold(
              body: DotGrid(
                child: SafeArea(
                  child: Column(
                    children: [
                      TourHeader(controller: c, onClose: _requestExit),
                      Expanded(child: _body(c)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Lo conseguido en este recorrido: los sellos de antes más los de las
  /// paradas escuchadas ahora.
  PassportGain? _gain(TourController c) {
    final before = _before;
    if (before == null) return null;
    final state = AppScope.of(context);
    final now = DateTime.now();
    final stamps = {...state.stamps, for (final id in c.completed) id: state.stamps[id] ?? now};
    return PassportGain.between(before, state.collection(stamps));
  }

  /// El cromo de una parada en el álbum, con lo de este recorrido: en color
  /// si el GPS la vio allí, aunque aún no se haya leído lo guardado.
  AlbumSlot? _cromoOf(TourController c, StopContent stop) {
    final state = AppScope.of(context);
    for (final city in state.collection().cities) {
      for (final slot in state.albumOf(city).slots) {
        if (slot.stop.id != stop.id) continue;
        final there = c.onSite.contains(stop.id) || state.cromos.containsKey(stop.id);
        return AlbumSlot(
          number: slot.number,
          stop: slot.stop,
          seal: slot.seal,
          state: there ? CromoState.color : CromoState.sketch,
          at: slot.at,
          art: slot.art,
        );
      }
    }
    return null;
  }

  Widget _body(TourController c) => switch (c.phase) {
    TourPhase.intro ||
    TourPhase.atStop ||
    TourPhase.closing => PlayerView(controller: c, entry: widget.route.entry),
    TourPhase.walking => WalkView(controller: c),
    TourPhase.arrived => ArrivedView(controller: c),
    TourPhase.askOptional => OptionalView(controller: c),
    TourPhase.finished => FinishedView(
      controller: c,
      cromoOf: (stop) => _cromoOf(c, stop),
      gain: _gain(c),
    ),
  };
}

/// Cabecera: cerrar, dónde estás y progreso por paradas.
class TourHeader extends StatelessWidget {
  const TourHeader({super.key, required this.controller, required this.onClose});

  final TourController controller;
  final VoidCallback onClose;

  String get _label {
    final c = controller;
    final n = c.route.stops.length;
    return switch (c.phase) {
      TourPhase.intro => 'Presentación',
      TourPhase.atStop => 'Parada ${c.targetStop.number} de $n',
      TourPhase.walking || TourPhase.arrived => 'Camino de la parada ${c.targetStop.number}',
      TourPhase.askOptional => 'Parada opcional',
      TourPhase.closing => 'Cierre',
      TourPhase.finished => 'Recorrido completado',
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Terminar el recorrido',
                onPressed: onClose,
                icon: const Icon(Icons.close),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  _label,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              if (c.canGoBack)
                IconButton(
                  tooltip: 'Parada anterior',
                  onPressed: () => confirmGoBack(context, c),
                  icon: const Icon(Icons.skip_previous),
                ),
              if (c.phase == TourPhase.intro ||
                  c.phase == TourPhase.atStop ||
                  c.phase == TourPhase.closing)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: () => showTranscript(context, c),
                  icon: const Icon(Icons.notes, size: 18),
                  label: const Text('Texto'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Row(
              children: [
                for (final (i, s) in c.route.stops.indexed) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _StopTick(
                      done: c.completed.contains(s.id),
                      current: _isCurrent(i),
                      optional: s.optional,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _isCurrent(int i) {
    final c = controller;
    return i == c.targetIndex &&
        (c.phase == TourPhase.atStop ||
            c.phase == TourPhase.walking ||
            c.phase == TourPhase.arrived);
  }
}

class _StopTick extends StatelessWidget {
  const _StopTick({required this.done, required this.current, required this.optional});

  final bool done;
  final bool current;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final color = done
        ? AppColors.claro
        : current
        ? AppColors.acento
        : AppColors.nocheTenue;
    if (optional && !done && !current) {
      return SizedBox(
        height: 4,
        child: LayoutBuilder(
          builder: (context, box) {
            final dashes = (box.maxWidth / 10).floor();
            return Row(
              children: [
                for (var i = 0; i < dashes; i++) ...[
                  Container(
                    width: 6,
                    height: 4,
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(width: 4),
                ],
              ],
            );
          },
        ),
      );
    }
    return Container(
      height: 4,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
    );
  }
}
