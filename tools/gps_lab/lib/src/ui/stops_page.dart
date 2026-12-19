import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trigger_engine/trigger_engine.dart';

import '../services.dart';
import '../session_controller.dart';

/// Gestión de los puntos de prueba: añadir en el sitio, importar o exportar.
class StopsPage extends StatelessWidget {
  const StopsPage({super.key, required this.controller});

  final SessionController controller;

  Future<void> _addHere(BuildContext context) async {
    final result = await showDialog<_NewStop>(
      context: context,
      builder: (_) => const _NewStopDialog(),
    );
    if (result == null || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Quieto en el punto de vista: midiendo 15 s…'),
        duration: Duration(seconds: 15),
      ),
    );
    final position = await controller.capturePosition();
    messenger.hideCurrentSnackBar();
    if (position == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'No hubo posiciones con precisión ≤ 30 m. Prueba en un sitio más '
            'abierto o importa las coordenadas.',
          ),
        ),
      );
      return;
    }
    final id = 'p${controller.stops.length + 1}';
    await controller.addStop(
      StopConfig(
        id: _uniqueId(id),
        title: result.title,
        position: position,
        arrivalRadius: result.radius,
        approachRadius: result.radius * 3,
        mode: result.mode,
      ),
    );
  }

  String _uniqueId(String base) {
    final ids = controller.stops.map((s) => s.id).toSet();
    var id = base;
    var n = controller.stops.length + 1;
    while (ids.contains(id)) {
      id = 'p${++n}';
    }
    return id;
  }

  Future<void> _import(BuildContext context) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const _ImportDialog(),
    );
    if (text == null || !context.mounted) return;
    try {
      final stops = parseStops(text);
      await controller.replaceStops(stops);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${stops.length} puntos importados.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('JSON no válido: $e')));
      }
    }
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: encodeStops(controller.stops)));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Puntos copiados como JSON.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Puntos de prueba'),
          actions: [
            IconButton(
              tooltip: 'Importar JSON',
              icon: const Icon(Icons.file_download_outlined),
              onPressed: () => _import(context),
            ),
            IconButton(
              tooltip: 'Copiar como JSON',
              icon: const Icon(Icons.copy_all_outlined),
              onPressed: controller.stops.isEmpty ? null : () => _copy(context),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _addHere(context),
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Añadir aquí'),
        ),
        body: controller.stops.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Dos formas de crear la ruta de prueba:\n\n'
                  '1. En el sitio: colócate en el punto de vista de cada parada '
                  'y pulsa «Añadir aquí» (mide 15 s y promedia).\n\n'
                  '2. Desde casa: importa una lista JSON con las coordenadas '
                  '(ver tools/gps_lab/README.md).',
                ),
              )
            : ReorderableListView(
                padding: const EdgeInsets.only(bottom: 96),
                onReorderItem: (from, to) {
                  final list = [...controller.stops];
                  list.insert(to, list.removeAt(from));
                  controller.replaceStops(list);
                },
                children: [
                  for (final s in controller.stops)
                    ListTile(
                      key: ValueKey(s.id),
                      title: Text(s.title ?? s.id),
                      subtitle: Text(
                        '${s.id} · ${s.position.latitude.toStringAsFixed(6)}, '
                        '${s.position.longitude.toStringAsFixed(6)} · '
                        'radio ${s.arrivalRadius.round()} m',
                      ),
                      trailing: IconButton(
                        tooltip: 'Eliminar',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => controller.removeStop(s.id),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _NewStop {
  const _NewStop(this.title, this.radius, this.mode);

  final String title;
  final double radius;
  final ActivationMode mode;
}

class _NewStopDialog extends StatefulWidget {
  const _NewStopDialog();

  @override
  State<_NewStopDialog> createState() => _NewStopDialogState();
}

class _NewStopDialogState extends State<_NewStopDialog> {
  final _title = TextEditingController();
  double _radius = 30;
  ActivationMode _mode = ActivationMode.automatic;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nuevo punto aquí'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _title,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Nombre'),
          ),
          const SizedBox(height: 12),
          Text('Radio de llegada: ${_radius.round()} m'),
          Slider(
            value: _radius,
            min: 15,
            max: 60,
            divisions: 9,
            onChanged: (v) => setState(() => _radius = v),
          ),
          SegmentedButton<ActivationMode>(
            segments: const [
              ButtonSegment(
                value: ActivationMode.automatic,
                label: Text('Automática'),
              ),
              ButtonSegment(
                value: ActivationMode.semiAutomatic,
                label: Text('Confirmar'),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _NewStop(
              _title.text.trim().isEmpty ? 'Punto' : _title.text.trim(),
              _radius,
              _mode,
            ),
          ),
          child: const Text('Medir y guardar'),
        ),
      ],
    );
  }
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog();

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Importar puntos (JSON)'),
      content: TextField(
        controller: _text,
        maxLines: 10,
        decoration: const InputDecoration(
          hintText:
              '[{"id":"p1","title":"…","lat":37.88,"lon":-4.78,'
              '"arrivalRadius":30,"mode":"automatic"}]',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _text.text),
          child: const Text('Importar (sustituye la lista)'),
        ),
      ],
    );
  }
}
