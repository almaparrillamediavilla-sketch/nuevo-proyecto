import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../services.dart';

/// Lista de trazas grabadas, con opción de compartirlas (correo, Drive…)
/// para analizarlas con `dart run trigger_engine:replay`.
class TracesPage extends StatefulWidget {
  const TracesPage({super.key, required this.storage});

  final LabStorage storage;

  @override
  State<TracesPage> createState() => _TracesPageState();
}

class _TracesPageState extends State<TracesPage> {
  late Future<List<File>> _traces = widget.storage.listTraces();

  Future<void> _share(File file) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/x-ndjson')],
        subject: 'Traza GPS Lab: ${file.uri.pathSegments.last}',
      ),
    );
  }

  Future<void> _delete(File file) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Borrar la traza?'),
        content: Text(file.uri.pathSegments.last),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await file.delete();
    setState(() => _traces = widget.storage.listTraces());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trazas grabadas')),
      body: FutureBuilder<List<File>>(
        future: _traces,
        builder: (context, snapshot) {
          final files = snapshot.data;
          if (files == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (files.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Todavía no hay trazas grabadas.'),
            );
          }
          return ListView(
            children: [
              for (final f in files)
                ListTile(
                  title: Text(f.uri.pathSegments.last),
                  subtitle: Text(
                    '${(f.lengthSync() / 1024).toStringAsFixed(0)} KB',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Compartir',
                        icon: const Icon(Icons.share_outlined),
                        onPressed: () => _share(f),
                      ),
                      IconButton(
                        tooltip: 'Borrar',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _delete(f),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
