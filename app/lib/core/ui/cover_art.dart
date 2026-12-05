import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Ilustración provisional: arcos de herradura con dovelas rojas y blancas,
/// dibujados en código. Sustituye a las fotos de cada parada, que están por
/// hacer (no se usan fotos de banco ni imágenes generadas).
class CoverArt extends StatelessWidget {
  const CoverArt({super.key, this.arches = 3, this.seed = 0, this.child});

  /// Número de arcos visibles.
  final int arches;
  final int seed;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ArchesPainter(arches: arches, seed: seed),
      child: child ?? const SizedBox.expand(),
    );
  }
}

class _ArchesPainter extends CustomPainter {
  _ArchesPainter({required this.arches, required this.seed});

  final int arches;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.clipRect(rect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2E1D21), AppColors.noche],
        ).createShader(rect),
    );

    // Luz cálida de farol, abajo.
    final glowCenter = Offset(size.width * (0.3 + 0.4 * ((seed * 37) % 10) / 10), size.height * 0.95);
    canvas.drawCircle(
      glowCenter,
      size.height * 0.9,
      Paint()
        ..shader = RadialGradient(
          colors: [AppColors.oro.withValues(alpha: 0.28), Colors.transparent],
        ).createShader(
          Rect.fromCircle(center: glowCenter, radius: size.height * 0.9),
        ),
    );

    final n = arches.clamp(1, 5);
    final span = size.width / (n - 0.35);
    final r = span * 0.36;
    final ring = r * 0.42;
    final cy = size.height * (n == 1 ? 0.52 : 0.46);
    final startX = (size.width - span * (n - 1)) / 2 + (seed.isEven ? 0 : span * 0.18);

    final stone = Paint()..color = const Color(0xFF3B2A2D);
    final opening = Paint()..color = const Color(0xFF0D0A0B);
    final red = Paint()..color = AppColors.almagre;
    final white = Paint()..color = const Color(0xFFDCCFB8);

    // Muro.
    canvas.drawRect(
      Rect.fromLTWH(0, cy - r - ring - 6, size.width, size.height),
      stone,
    );

    const open = 0.36; // radianes por debajo del diámetro (herradura).
    for (var i = -1; i <= n; i++) {
      final cx = startX + span * i;
      final c = Offset(cx, cy);
      final outer = r + ring;

      // Dovelas alternas.
      const count = 17;
      final start = math.pi - open;
      final sweep = math.pi + 2 * open;
      for (var k = 0; k < count; k++) {
        final a0 = start + sweep * k / count;
        final a1 = start + sweep * (k + 1) / count;
        final path = Path()
          ..moveTo(c.dx + r * math.cos(a0), c.dy + r * math.sin(a0))
          ..lineTo(c.dx + outer * math.cos(a0), c.dy + outer * math.sin(a0))
          ..arcTo(Rect.fromCircle(center: c, radius: outer), a0, a1 - a0, false)
          ..lineTo(c.dx + r * math.cos(a1), c.dy + r * math.sin(a1))
          ..arcTo(Rect.fromCircle(center: c, radius: r), a1, a0 - a1, false)
          ..close();
        canvas.drawPath(path, k.isEven ? red : white);
      }

      // Hueco del arco: herradura y jambas hasta el suelo.
      final legX = r * math.cos(open);
      final legY = cy + r * math.sin(open);
      final hole = Path()
        ..moveTo(cx - legX, size.height)
        ..lineTo(cx - legX, legY)
        ..arcTo(Rect.fromCircle(center: c, radius: r), math.pi - open, math.pi + 2 * open, false)
        ..lineTo(cx + legX, size.height)
        ..close();
      canvas.drawPath(hole, opening);

      // Columna con capitel.
      final colX = cx + span / 2;
      final capY = cy + r * math.sin(open);
      canvas.drawRect(
        Rect.fromLTWH(colX - span * 0.06, capY, span * 0.12, 6),
        Paint()..color = const Color(0xFF6B5A35),
      );
      canvas.drawRect(
        Rect.fromLTWH(colX - span * 0.035, capY + 6, span * 0.07, size.height),
        Paint()..color = const Color(0xFF4F3B3E),
      );
    }

    // Velo inferior para que el texto encima se lea.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.45, 1],
          colors: [Colors.transparent, AppColors.noche.withValues(alpha: 0.9)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_ArchesPainter old) =>
      old.arches != arches || old.seed != seed;
}
