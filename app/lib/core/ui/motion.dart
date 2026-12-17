import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Movimiento de la app: pocas animaciones, cortas, que se reproducen una vez
/// y se quedan quietas. Cada una cuenta algo de la experiencia:
///
/// - **Estampar** ([StampIn]): lo que se ha vivido se queda, como un sello de
///   tinta en un pasaporte.
/// - **Avisar** ([PulseRings]): el lugar llama con calma, unas ondas que se
///   apagan solas.
/// - **Trazar** (en el plano de la ruta y en la bienvenida): el paseo se
///   dibuja a ritmo de caminar.
///
/// Todas respetan «quitar animaciones» del móvil: se ve el estado final, sin
/// movimiento ([Motion.reduced]).
abstract final class Motion {
  static const quick = Duration(milliseconds: 220);
  static const stamp = Duration(milliseconds: 560);
  static const draw = Duration(milliseconds: 1500);
  static const pulse = Duration(milliseconds: 1400);

  /// Un sello cae, aprieta y se queda: rápido al principio, con un rebote
  /// pequeño.
  static const stampCurve = Curves.easeOutBack;

  /// Un trazo que se dibuja a ritmo de paseo: arranca y llega con suavidad.
  static const drawCurve = Curves.easeInOutCubic;

  /// Con «quitar animaciones» activado en el móvil.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

/// Avance de 0 a 1 de un tramo de una animación que empieza tarde.
double _segment(double value, double start, [double end = 1]) =>
    end <= start ? (value >= end ? 1 : 0) : ((value - start) / (end - start)).clamp(0.0, 1.0);

/// Controlador que se reproduce una vez cuando [play] pasa a true (o al
/// aparecer, si ya lo es), y desde el final si el móvil quita animaciones.
mixin _PlaysOnce<T extends StatefulWidget> on State<T>, TickerProvider {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: totalDuration,
  );
  bool _started = false;

  Duration get totalDuration;
  bool get play;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  void replayIf(bool wasPlaying) {
    if (play && !wasPlaying) _started = false;
    _start();
  }

  void _start() {
    if (_started || !play) return;
    _started = true;
    if (Motion.reduced(context)) {
      controller.value = 1;
    } else {
      controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}

/// Aparece como un sello de tinta: cae girado, aprieta con un rebote y deja
/// un cerco de tinta que se desvanece.
class StampIn extends StatefulWidget {
  const StampIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.ink,
    this.play = true,
  });

  final Widget child;
  final Duration delay;

  /// Color del cerco de tinta al estampar; sin él, no hay cerco.
  final Color? ink;

  /// Mientras es false, espera sin verse (en la bienvenida, hasta que su
  /// página está a la vista). Al volver a true, se estampa otra vez.
  final bool play;

  @override
  State<StampIn> createState() => _StampInState();
}

class _StampInState extends State<StampIn> with SingleTickerProviderStateMixin, _PlaysOnce {
  @override
  Duration get totalDuration => widget.delay + Motion.stamp;

  @override
  bool get play => widget.play;

  @override
  void didUpdateWidget(StampIn old) {
    super.didUpdateWidget(old);
    replayIf(old.play);
  }

  @override
  Widget build(BuildContext context) {
    final total = totalDuration.inMicroseconds;
    final start = total == 0 ? 0.0 : widget.delay.inMicroseconds / total;
    return AnimatedBuilder(
      animation: controller,
      child: widget.child,
      builder: (context, child) {
        final raw = _segment(controller.value, start);
        if (raw == 1) return child!;
        final p = Motion.stampCurve.transform(raw);
        final ring = _segment(raw, 0.45);
        return CustomPaint(
          painter: widget.ink == null || ring == 0 || ring == 1
              ? null
              : _InkRingPainter(progress: ring, color: widget.ink!),
          child: Opacity(
            opacity: (raw * 4).clamp(0.0, 1.0),
            child: Transform.rotate(
              angle: (1 - p) * 0.35,
              child: Transform.scale(scale: 1.7 - 0.7 * p, child: child),
            ),
          ),
        );
      },
    );
  }
}

class _InkRingPainter extends CustomPainter {
  _InkRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final eased = Curves.easeOut.transform(progress);
    canvas.drawCircle(
      size.center(Offset.zero),
      r * (0.55 + 0.45 * eased),
      Paint()
        ..color = color.withValues(alpha: 0.35 * (1 - progress))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 + 6 * (1 - eased),
    );
  }

  @override
  bool shouldRepaint(_InkRingPainter old) => old.progress != progress || old.color != color;
}

/// Ondas que salen de [child] unas pocas veces y se calman: el lugar avisa
/// sin insistir.
class PulseRings extends StatefulWidget {
  const PulseRings({
    super.key,
    required this.child,
    required this.color,
    this.radius = 64,
    this.pulses = 3,
    this.play = true,
  });

  final Widget child;
  final Color color;

  /// Hasta dónde llegan las ondas desde el centro.
  final double radius;
  final int pulses;
  final bool play;

  @override
  State<PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<PulseRings> with SingleTickerProviderStateMixin, _PlaysOnce {
  @override
  Duration get totalDuration => Motion.pulse * widget.pulses;

  @override
  bool get play => widget.play;

  @override
  void didUpdateWidget(PulseRings old) {
    super.didUpdateWidget(old);
    replayIf(old.play);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.radius * 2,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) => CustomPaint(
          painter: _PulsePainter(
            value: controller.value,
            pulses: widget.pulses,
            color: widget.color,
          ),
          child: child,
        ),
        child: Center(child: widget.child),
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  _PulsePainter({required this.value, required this.pulses, required this.color});

  final double value;
  final int pulses;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (value == 0 || value == 1) return;
    final c = size.center(Offset.zero);
    final max = size.shortestSide / 2;
    final t = value * pulses;
    // Dos ondas por latido, la segunda a medio paso.
    for (final offset in [0.0, 0.5]) {
      final k = t - offset;
      if (k < 0 || k >= pulses) continue;
      final phase = k - k.floorToDouble();
      final eased = Curves.easeOutCubic.transform(phase);
      canvas.drawCircle(
        c,
        max * (0.3 + 0.7 * eased),
        Paint()
          ..color = color.withValues(alpha: 0.7 * (1 - phase))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(_PulsePainter old) =>
      old.value != value || old.pulses != pulses || old.color != color;
}

/// Parte de [path] desde el principio hasta [fraction] de su longitud.
Path partialPath(Path path, double fraction) {
  if (fraction >= 1) return path;
  final out = Path();
  if (fraction <= 0) return out;
  final metrics = path.computeMetrics().toList();
  var left = metrics.fold<double>(0, (sum, m) => sum + m.length) * fraction;
  for (final m in metrics) {
    if (left <= 0) break;
    out.addPath(m.extractPath(0, math.min(left, m.length)), Offset.zero);
    left -= m.length;
  }
  return out;
}

/// Hace aparecer [child] con un leve ascenso, cuando [play] es true.
class RiseIn extends StatefulWidget {
  const RiseIn({super.key, required this.child, this.delay = Duration.zero, this.play = true});

  final Widget child;
  final Duration delay;
  final bool play;

  @override
  State<RiseIn> createState() => _RiseInState();
}

class _RiseInState extends State<RiseIn> with SingleTickerProviderStateMixin, _PlaysOnce {
  @override
  Duration get totalDuration => widget.delay + const Duration(milliseconds: 420);

  @override
  bool get play => widget.play;

  @override
  void didUpdateWidget(RiseIn old) {
    super.didUpdateWidget(old);
    replayIf(old.play);
  }

  @override
  Widget build(BuildContext context) {
    final total = totalDuration.inMicroseconds;
    final start = widget.delay.inMicroseconds / total;
    return AnimatedBuilder(
      animation: controller,
      child: widget.child,
      builder: (context, child) {
        final raw = _segment(controller.value, start);
        if (raw == 1) return child!;
        final p = Curves.easeOutCubic.transform(raw);
        return Opacity(
          opacity: p,
          child: Transform.translate(offset: Offset(0, 18 * (1 - p)), child: child),
        );
      },
    );
  }
}

/// Reproduce una animación de [duration] una vez y construye con su avance,
/// de 0 a 1 (en la bienvenida, cuando su página está a la vista).
class PlayOnce extends StatefulWidget {
  const PlayOnce({
    super.key,
    required this.duration,
    required this.builder,
    this.play = true,
    this.child,
  });

  final Duration duration;
  final bool play;
  final Widget Function(BuildContext context, double t, Widget? child) builder;
  final Widget? child;

  @override
  State<PlayOnce> createState() => _PlayOnceState();
}

class _PlayOnceState extends State<PlayOnce> with SingleTickerProviderStateMixin, _PlaysOnce {
  @override
  Duration get totalDuration => widget.duration;

  @override
  bool get play => widget.play;

  @override
  void didUpdateWidget(PlayOnce old) {
    super.didUpdateWidget(old);
    replayIf(old.play);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    child: widget.child,
    builder: (context, child) => widget.builder(context, controller.value, child),
  );
}

/// Avance de 0 a 1 entre [start] y [end] de una animación que va de 0 a 1.
double interval(double t, double start, [double end = 1]) => _segment(t, start, end);
