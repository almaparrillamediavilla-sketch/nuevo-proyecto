import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../content/models.dart';

/// Sellos de naturaleza editorial: misma forma y trazo que en el sistema de
/// diseño. La forma distingue el sello sin depender del color.
class Seal extends StatelessWidget {
  const Seal(this.nature, {super.key, this.size = 24, this.color});

  final Nature nature;
  final double size;
  final Color? color;

  static const _scallop =
      'M61.2 32.0 L60.5 33.9 L58.8 35.5 L57.0 37.0 L56.0 38.4 L56.1 40.2 L56.9 42.3 L57.6 44.6 L57.3 46.6 L55.7 47.9 L53.4 48.4 L51.1 48.8 L49.5 49.5 L48.8 51.1 L48.4 53.4 L47.9 55.7 L46.6 57.3 L44.6 57.6 L42.3 56.9 L40.2 56.1 L38.4 56.0 L37.0 57.0 L35.5 58.8 L33.9 60.5 L32.0 61.2 L30.1 60.5 L28.5 58.8 L27.0 57.0 L25.6 56.0 L23.8 56.1 L21.7 56.9 L19.4 57.6 L17.4 57.3 L16.1 55.7 L15.6 53.4 L15.2 51.1 L14.5 49.5 L12.9 48.8 L10.6 48.4 L8.3 47.9 L6.7 46.6 L6.4 44.6 L7.1 42.3 L7.9 40.2 L8.0 38.4 L7.0 37.0 L5.2 35.5 L3.5 33.9 L2.8 32.0 L3.5 30.1 L5.2 28.5 L7.0 27.0 L8.0 25.6 L7.9 23.8 L7.1 21.7 L6.4 19.4 L6.7 17.4 L8.3 16.1 L10.6 15.6 L12.9 15.2 L14.5 14.5 L15.2 12.9 L15.6 10.6 L16.1 8.3 L17.4 6.7 L19.4 6.4 L21.7 7.1 L23.8 7.9 L25.6 8.0 L27.0 7.0 L28.5 5.2 L30.1 3.5 L32.0 2.8 L33.9 3.5 L35.5 5.2 L37.0 7.0 L38.4 8.0 L40.2 7.9 L42.3 7.1 L44.6 6.4 L46.6 6.7 L47.9 8.3 L48.4 10.6 L48.8 12.9 L49.5 14.5 L51.1 15.2 L53.4 15.6 L55.7 16.1 L57.3 17.4 L57.6 19.4 L56.9 21.7 L56.1 23.8 L56.0 25.6 L57.0 27.0 L58.8 28.5 L60.5 30.1 L61.2 32.0Z';

  static String _inner(Nature n) => switch (n) {
    Nature.documented =>
      '<circle cx="32" cy="32" r="29"/>'
          '<path d="M23 16h13l7 7v25H23z"/>'
          '<path d="M36 16v7h7M28 31h10M28 38h10"/>',
    Nature.legend =>
      '<path d="$_scallop"/>'
          '<path d="M32 16c4 6 6 9 6 13a6 6 0 0 1-12 0c0-4 2-7 6-13z"/>'
          '<path d="M27 38h10v12H27z"/>',
    Nature.interpretation =>
      '<path d="M57.1 46.5 L32.0 61.0 L6.9 46.5 L6.9 17.5 L32.0 3.0 L57.1 17.5Z"/>'
          '<circle cx="29" cy="29" r="9"/>'
          '<path d="M36 36l9 9"/>',
    Nature.recreation =>
      '<rect x="4" y="4" width="56" height="56" rx="14"/>'
          '<path d="M18 20c9 3 19 3 28 0v12c0 10-6 17-14 17s-14-7-14-17z"/>'
          '<path d="M24 29c2-2 5-2 7 0M33 29c2-2 5-2 7 0M26 39c4 4 8 4 12 0"/>',
    Nature.fiction =>
      '<path d="M32 3 L61 32 L32 61 L3 32Z"/>'
          '<path d="M42 20C31 22 25 29 24 40c10-1 17-8 18-20z"/>'
          '<path d="M37 25L26 38M24 40l-3 5"/>',
    Nature.orientation => '',
  };

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurface;
    final hex = (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
    final svg =
        '<svg viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg" '
        'fill="none" stroke="#$hex" stroke-width="3.4" '
        'stroke-linejoin="round" stroke-linecap="round">'
        '${_inner(nature)}</svg>';
    return Semantics(
      label: nature.label,
      child: SvgPicture.string(svg, width: size, height: size),
    );
  }
}

/// Sello con su nombre, como chip.
class SealChip extends StatelessWidget {
  const SealChip(this.nature, {super.key, this.dense = false});

  final Nature nature;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.fromLTRB(dense ? 6 : 8, 4, dense ? 10 : 12, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Seal(nature, size: dense ? 18 : 22),
          const SizedBox(width: 6),
          Text(
            nature.label,
            style: TextStyle(
              fontSize: dense ? 12 : 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// Frase con la que el guion anuncia cada naturaleza (normas editoriales).
String sealCue(Nature n) => switch (n) {
  Nature.documented => '«Los documentos dicen…»',
  Nature.legend => '«Cuenta la leyenda…»',
  Nature.interpretation => '«Algunos historiadores creen que…»',
  Nature.recreation => '«Imaginemos esa noche…»',
  Nature.fiction => 'Se anuncia al empezar',
  Nature.orientation => '',
};
