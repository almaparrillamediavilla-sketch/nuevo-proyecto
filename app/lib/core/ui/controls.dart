import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Controles del sistema pop compartidos por Explorar, Lugares, Mis rutas,
/// Pasaporte, Crear y Ajustes: píldoras, buscador, barra de progreso,
/// acordeón y aviso de lista vacía. Todos miden al menos 48 px de alto.

/// Píldora para filtrar o elegir. Elegida, se invierte y lleva una marca,
/// para no depender solo del color.
class PopPill extends StatelessWidget {
  const PopPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.dot,
    this.semanticLabel,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Número de rutas que quedarían al elegirla.
  final int? count;

  /// Color de la temática, si la píldora es una temática.
  final Color? dot;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? context.onChosen : context.ink;
    final bg = selected ? context.chosen : context.card;
    // El contador: en claro, sin negro (blanco sobre lo elegido, rosa sobre
    // el blanco); en oscuro, invertido como siempre.
    final light = Theme.of(context).brightness == Brightness.light;
    final bubble = light ? (selected ? context.card : Theme.of(context).colorScheme.surface) : fg;
    final onBubble = light ? context.ink : bg;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel ?? (count == null ? label : '$label, $count rutas'),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Container(
          // Con el texto muy grande la píldora no pasa del ancho de la
          // pantalla: el nombre se parte en dos líneas.
          constraints: BoxConstraints(
            minHeight: 48,
            maxWidth: MediaQuery.sizeOf(context).width - 40,
          ),
          padding: EdgeInsets.fromLTRB(
            selected || dot != null ? 12 : 16,
            6,
            count == null ? 16 : 6,
            6,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? context.chosenEdge : context.ink.withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[Icon(Icons.check, size: 18, color: fg), const SizedBox(width: 6)],
              if (dot != null) ...[TopicDot(color: dot!, border: fg), const SizedBox(width: 8)],
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: fg),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 8),
                Container(
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: bubble,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: monoLabel(size: 12, weight: FontWeight.w700, color: onBubble),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila de píldoras que se desliza en horizontal.
class PillRow extends StatelessWidget {
  const PillRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final c in children) Padding(padding: const EdgeInsets.only(right: 8), child: c),
        ],
      ),
    );
  }
}

/// Punto del color de una temática, con borde para verse sobre cualquier
/// fondo. Va siempre junto al nombre de la temática.
class TopicDot extends StatelessWidget {
  const TopicDot({super.key, required this.color, this.size = 12, this.border});

  final Color color;
  final double size;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: border ?? context.ink, width: 1.5),
      ),
    );
  }
}

/// Etiqueta monoespaciada de una sección («TEMÁTICA»).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: monoLabel(color: context.inkSoft, weight: FontWeight.w700),
      ),
    );
  }
}

/// Buscador en píldora, con botón para borrar lo escrito.
class PopSearchField extends StatelessWidget {
  const PopSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: context.ink, width: 1.5),
    );
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: TextStyle(fontSize: 16, color: context.ink),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: context.inkSoft),
          filled: true,
          fillColor: context.card,
          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
          prefixIcon: Icon(Icons.search, color: context.ink),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Borrar la búsqueda',
                  icon: Icon(Icons.close, color: context.ink),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(borderSide: BorderSide(color: context.ink, width: 2.5)),
        ),
      ),
    );
  }
}

/// Barra de progreso en píldora, con borde de tinta.
class PopProgress extends StatelessWidget {
  const PopProgress({
    super.key,
    required this.value,
    required this.total,
    this.fill,
    this.track,
    this.ink,
  });

  final int value;
  final int total;
  final Color? fill;
  final Color? track;
  final Color? ink;

  @override
  Widget build(BuildContext context) {
    final f = total == 0 ? 0.0 : (value / total).clamp(0.0, 1.0);
    final line = ink ?? context.ink;
    return Semantics(
      label: 'Progreso',
      value: '$value de $total',
      child: Container(
        height: 12,
        decoration: BoxDecoration(
          color: track ?? context.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: line, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: f,
          heightFactor: 1,
          child: ColoredBox(color: fill ?? AppColors.lima),
        ),
      ),
    );
  }
}

/// Sección plegable (acordeón): cabecera de al menos 56 px y contenido
/// debajo.
class FoldSection extends StatefulWidget {
  const FoldSection({
    super.key,
    required this.title,
    required this.child,
    this.leading,
    this.subtitle,
    this.trailing,
    this.initiallyOpen = false,
  });

  final String title;
  final Widget child;
  final Widget? leading;
  final String? subtitle;

  /// Dato a la derecha del título («3/6»).
  final Widget? trailing;
  final bool initiallyOpen;

  @override
  State<FoldSection> createState() => _FoldSectionState();
}

class _FoldSectionState extends State<FoldSection> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: _open,
          child: InkWell(
            onTap: () => setState(() => _open = !_open),
            borderRadius: BorderRadius.circular(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    if (widget.leading != null) ...[widget.leading!, const SizedBox(width: 12)],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                          ),
                          if (widget.subtitle != null)
                            Text(
                              widget.subtitle!,
                              style: TextStyle(fontSize: 14, color: context.inkSoft),
                            ),
                        ],
                      ),
                    ),
                    if (widget.trailing != null) ...[const SizedBox(width: 8), widget.trailing!],
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(Icons.expand_more, color: context.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_open) widget.child,
      ],
    );
  }
}

/// Aviso de lista vacía: qué pasa y una sola acción para seguir.
class EmptyNote extends StatelessWidget {
  const EmptyNote({
    super.key,
    required this.icon,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    this.body,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: context.ink, width: 1.5),
            ),
            child: Icon(icon, color: context.ink),
          ),
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          if (body != null) ...[
            const SizedBox(height: 6),
            Text(body!, style: TextStyle(color: context.inkSoft)),
          ],
          const SizedBox(height: 16),
          FilledButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

/// Ciudad elegida, en píldora: al tocarla se cambia. La comparten Explorar y
/// Lugares.
class CityPill extends StatelessWidget {
  const CityPill({super.key, required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Ciudad: $name. Cambiar de ciudad',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
          decoration: BoxDecoration(
            color: context.card,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: context.ink, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.place, size: 18, color: context.ink),
              const SizedBox(width: 6),
              Text(
                name.toUpperCase(),
                style: monoLabel(size: 13, color: context.ink, weight: FontWeight.w700),
              ),
              Icon(Icons.expand_more, size: 20, color: context.ink),
            ],
          ),
        ),
      ),
    );
  }
}
