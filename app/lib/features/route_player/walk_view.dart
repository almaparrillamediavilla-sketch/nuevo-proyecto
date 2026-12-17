import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:trigger_engine/trigger_engine.dart';

import '../../core/collection.dart';
import '../../core/content/models.dart';
import '../../core/services/feedback.dart';
import '../../core/services/location.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/route_seal.dart';
import '../../core/ui/seal.dart';
import '../../core/ui/stamp.dart';
import '../../core/ui/theme.dart';
import 'tour_controller.dart';

/// Tramo: camino de la siguiente parada, con el móvil guardado.
class WalkView extends StatelessWidget {
  const WalkView({super.key, required this.controller});

  final TourController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final stop = c.targetStop;
    final marked = c.hasPoint(stop.id);
    final approximate = c.isApproximate(stop.id);
    final mode = c.arrivalModeOf(stop.id);
    final distance = c.distanceToTarget;
    final access = c.locationAccess;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        const Text(
          'SIGUIENTE PARADA',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: AppColors.acento,
          ),
        ),
        const SizedBox(height: 4),
        Text(stop.title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          _distanceText(distance, marked, approximate, stop),
          style: const TextStyle(fontSize: 15, color: AppColors.claroTenue),
        ),
        const SizedBox(height: 24),
        Center(
          child: _Compass(number: stop.number, turn: c.turnToTarget, approaching: c.approaching),
        ),
        const SizedBox(height: 24),
        if (access != null && access != LocationAccess.granted)
          _LocationProblem(controller: c, access: access)
        else ...[
          Text(
            c.approaching ? 'Ya casi estás' : 'Puedes guardar el móvil',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            switch (mode) {
              ActivationMode.automatic =>
                'Al acercarte notarás una vibración y la parada empezará sola al '
                    'llegar. Si no empieza, pulsa «Ya estoy aquí».',
              ActivationMode.semiAutomatic when approximate =>
                'Al acercarte notarás una vibración y te preguntaremos si empiezas. '
                    'Si no te avisa, pulsa «Ya estoy aquí». Guardaremos el punto '
                    'para que la próxima vez avise justo ahí.',
              ActivationMode.semiAutomatic =>
                'Al acercarte notarás una vibración y te preguntaremos si empiezas.',
              ActivationMode.manual =>
                'Esta parada empieza cuando pulses «Ya estoy aquí», para que vayas '
                    'a tu ritmo.',
              null when marked => 'Cuando llegues, pulsa «Ya estoy aquí».',
              null =>
                'Cuando llegues, pulsa «Ya estoy aquí». Guardaremos el punto '
                    'para la próxima vez.',
            },
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.claroTenue),
          ),
          if (c.gpsAccuracy != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'GPS ±${c.gpsAccuracy!.round()} m',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.claroApagado),
              ),
            ),
        ],
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: c.iAmHere,
          icon: const Icon(Icons.where_to_vote_outlined),
          label: const Text('Ya estoy aquí'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => openInMaps(stop.title, point: c.pointOf(stop.id)),
                icon: const Icon(Icons.map_outlined),
                label: const Text('Mapa'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _confirmSkip(context),
                child: const Text('Saltar parada'),
              ),
            ),
          ],
        ),
        if (c.canGoBack) ...[
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () => confirmGoBack(context, c),
            icon: const Icon(Icons.skip_previous),
            label: Text(
              c.previousStop == c.route.intro
                  ? 'Volver a la presentación'
                  : 'Volver a la parada anterior',
            ),
          ),
        ],
      ],
    );
  }

  String _distanceText(double? distance, bool marked, bool approximate, StopContent stop) {
    if (distance != null) {
      final minutes = (distance / 75).round();
      final time = minutes <= 1 ? 'a un minuto a pie' : 'unos $minutes min a pie';
      return '${approximate ? 'A unos' : 'A'} ${_meters(distance)} en línea recta · $time';
    }
    if (stop.walkNote != null) return stop.walkNote!;
    return marked
        ? 'Buscando tu posición…'
        : 'La distancia se medirá cuando marques el punto de esta parada.';
  }

  static String _meters(double d) => d >= 1000
      ? '${(d / 1000).toStringAsFixed(1).replaceAll('.', ',')} km'
      : '${(d / 10).round() * 10} m';

  Future<void> _confirmSkip(BuildContext context) async {
    final skip = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Saltar ${controller.targetStop.title}?'),
        content: const Text('No sonará esta parada y pasarás a la siguiente.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Saltar')),
        ],
      ),
    );
    if (skip == true) controller.skipStop();
  }
}

/// Pregunta antes de volver a la parada anterior: lo que suena ahora se corta.
Future<void> confirmGoBack(BuildContext context, TourController c) async {
  final stop = c.previousStop;
  if (stop == null) return;
  final name = stop == c.route.intro ? 'la presentación' : '«${stop.title}»';
  final go = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('¿Volver a $name?'),
      content: const Text(
        'Sonará otra vez desde el principio. Después, el recorrido sigue desde ahí.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Volver')),
      ],
    ),
  );
  if (go == true) c.goToPreviousStop();
}

class _Compass extends StatelessWidget {
  const _Compass({required this.number, required this.turn, required this.approaching});

  final int number;
  final double? turn;
  final bool approaching;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      height: 180,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: approaching ? AppColors.acentoFondo : AppColors.nocheAlta,
              border: Border.all(color: AppColors.nocheBorde, width: 1.5),
            ),
          ),
          if (turn != null)
            Transform.rotate(
              angle: turn! * math.pi / 180,
              child: const Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Icon(Icons.navigation, size: 40, color: AppColors.acento),
                ),
              ),
            ),
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.claro),
            child: Text(
              '$number',
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 34,
                fontWeight: FontWeight.w600,
                color: AppColors.noche,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationProblem extends StatelessWidget {
  const _LocationProblem({required this.controller, required this.access});

  final TourController controller;
  final LocationAccess access;

  @override
  Widget build(BuildContext context) {
    final (text, action, open) = switch (access) {
      LocationAccess.serviceDisabled => (
        'La ubicación del móvil está desactivada. Sin ella no puedo empezar las '
            'paradas al llegar.',
        'Activar ubicación',
        controller.openLocationSettings,
      ),
      LocationAccess.deniedForever => (
        'El permiso de ubicación está bloqueado. Actívalo en los ajustes del móvil '
            '(Permisos › Ubicación › «Mientras se usa la app»), o sigue con «Ya '
            'estoy aquí» en cada parada.',
        'Abrir ajustes',
        controller.openLocationSettings,
      ),
      _ => (
        'Sin permiso de ubicación no puedo empezar las paradas al llegar. Puedes '
            'seguir con «Ya estoy aquí» en cada parada.',
        'Dar permiso',
        controller.retryLocation,
      ),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.nocheAlta,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text),
          const SizedBox(height: 8),
          TextButton(onPressed: open, child: Text(action)),
        ],
      ),
    );
  }
}

/// Llegada detectada en una parada que pide confirmación.
class ArrivedView extends StatelessWidget {
  const ArrivedView({super.key, required this.controller});

  final TourController controller;

  @override
  Widget build(BuildContext context) {
    final stop = controller.targetStop;
    final approximate = controller.isApproximate(stop.id);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          // El lugar avisa: unas ondas que salen del punto y se calman.
          const Center(
            child: PulseRings(
              color: AppColors.acento,
              radius: 72,
              child: Icon(Icons.where_to_vote, size: 56, color: AppColors.acento),
            ),
          ),
          Text(
            approximate ? 'Ya estás cerca' : 'Has llegado',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 6),
          Text(
            stop.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          if (approximate) ...[
            const SizedBox(height: 12),
            const Text(
              'Pulsa «Empezar» cuando estés en el sitio. Guardaremos el punto para '
              'que la próxima vez avise justo ahí.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.claroTenue),
            ),
          ],
          if (stop.observation != null) ...[
            const SizedBox(height: 16),
            Text(
              'Busca: ${stop.observation}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.claroTenue),
            ),
          ],
          const Spacer(),
          FilledButton(onPressed: controller.confirmArrival, child: const Text('Empezar')),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: controller.notYet, child: const Text('Todavía no')),
        ],
      ),
    );
  }
}

/// Pregunta por la parada opcional.
class OptionalView extends StatelessWidget {
  const OptionalView({super.key, required this.controller});

  final TourController controller;

  @override
  Widget build(BuildContext context) {
    final stop = controller.route.stops[controller.targetIndex + 1];
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const Text('¿Una parada más?', style: TextStyle(fontSize: 18)),
          const SizedBox(height: 6),
          Text(stop.title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),
          if (stop.walkNote != null) Text(stop.walkNote!, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          Text(
            '${formatClock(stop.duration)} de audio',
            style: const TextStyle(color: AppColors.claroTenue),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final n in stop.natures) SealChip(n, dense: true)],
          ),
          const Spacer(),
          FilledButton(
            onPressed: () => controller.chooseOptional(true),
            child: const Text('Sí, vamos'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => controller.chooseOptional(false),
            child: const Text('Terminar aquí'),
          ),
        ],
      ),
    );
  }
}

/// Lo que el recorrido ha dado al pasaporte: cada sello de ruta y el nivel
/// nuevo se estampan después de los sellos de parada. Si no hay nada, lo que
/// queda más cerca.
List<Widget> _celebration(BuildContext context, PassportGain g, int stamps) {
  final delay = 650 + 260 * math.min<int>(stamps, 8);
  const soft = TextStyle(fontSize: 16, color: AppColors.claroTenue);
  final title = Theme.of(context).textTheme.titleLarge;
  return [
    for (final (i, s) in g.completed.indexed) ...[
      const SizedBox(height: 28),
      Center(
        child: StampIn(
          delay: Duration(milliseconds: delay + 500 * i),
          ink: stampInk(s.entry.topic.color),
          child: SizedBox.square(
            dimension: 150,
            child: RouteSealArt(
              topic: s.entry.topic,
              heard: s.progress.heard,
              total: s.progress.total,
              complete: true,
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Text('¡Sello de ruta!', textAlign: TextAlign.center, style: title),
      Text('«${s.entry.title}», completa.', textAlign: TextAlign.center, style: soft),
    ],
    if (g.level case final level?) ...[
      const SizedBox(height: 28),
      Center(
        child: StampIn(
          delay: Duration(milliseconds: delay + 500 * g.completed.length),
          child: LevelEmblem(level: level, size: 112),
        ),
      ),
      const SizedBox(height: 10),
      Text('Nuevo nivel: ${level.name}', textAlign: TextAlign.center, style: title),
      Text(level.line, textAlign: TextAlign.center, style: soft),
    ],
    if (g.isEmpty && g.closest != null) ...[
      const SizedBox(height: 20),
      Text(
        g.closest!.missing == 1
            ? 'Te falta 1 parada para el sello de «${g.closest!.entry.title}».'
            : 'Te faltan ${g.closest!.missing} paradas para el sello de '
                  '«${g.closest!.entry.title}».',
        textAlign: TextAlign.center,
        style: soft,
      ),
    ],
  ];
}

/// Fin del recorrido.
class FinishedView extends StatelessWidget {
  const FinishedView({
    super.key,
    required this.controller,
    this.designOf,
    this.city = '',
    this.gain,
  });

  final TourController controller;

  /// Lo conseguido para el pasaporte: sellos de ruta y nivel nuevo.
  final PassportGain? gain;

  /// Sello de cada parada, con el diseño de su ruta de origen.
  final StampDesign? Function(StopContent stop)? designOf;
  final String city;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final heard = [
      for (final s in c.route.stops)
        if (c.completed.contains(s.id)) s,
    ];
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 12),
        const Center(child: Icon(Icons.approval, size: 72, color: AppColors.acento)),
        const SizedBox(height: 20),
        Text(
          'Recorrido completado',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          heard.isEmpty
              ? 'Esta vez no has escuchado ninguna parada.'
              : 'Has sumado ${heard.length} '
                    '${heard.length == 1 ? 'sello' : 'sellos'} a tu pasaporte.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: AppColors.claroTenue),
        ),
        const SizedBox(height: 24),
        if (designOf != null)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final (i, s) in heard.indexed)
                if (designOf!(s) case final design?)
                  StampIn(
                    delay: Duration(milliseconds: 350 + 260 * math.min(i, 8)),
                    ink: design.ink,
                    child: Container(
                      width: 132,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: StampArt(
                        design: design,
                        number: int.tryParse(s.id.split('/').last.split('-').first) ?? s.number,
                        footer: city.toUpperCase(),
                      ),
                    ),
                  ),
            ],
          )
        else
          for (final s in heard)
            ListTile(
              leading: const Icon(Icons.check_circle, color: AppColors.acento),
              title: Text(s.title),
            ),
        if (gain case final g?) ..._celebration(context, g, heard.length),
        if (c.markedPoints > 0) ...[
          const SizedBox(height: 12),
          Text(
            c.markedPoints == 1
                ? 'Tienes 1 punto marcado: la próxima vez, esa parada avisará justo ahí.'
                : 'Tienes ${c.markedPoints} puntos marcados: la próxima vez, esas '
                      'paradas avisarán justo ahí.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.claroTenue),
          ),
        ],
        const SizedBox(height: 32),
        FilledButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Volver al inicio'),
        ),
      ],
    );
  }
}
