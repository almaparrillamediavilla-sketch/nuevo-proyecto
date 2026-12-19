import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trigger_engine/trigger_engine.dart';

import '../session_controller.dart';
import '../services.dart';
import 'stops_page.dart';
import 'traces_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.controller});

  final SessionController controller;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  SessionController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.onFeedback = (f) => switch (f) {
      LabFeedback.approach => HapticFeedback.mediumImpact(),
      LabFeedback.needsConfirmation => HapticFeedback.vibrate(),
      LabFeedback.activated => HapticFeedback.heavyImpact(),
      LabFeedback.warning => HapticFeedback.vibrate(),
    };
  }

  Future<void> _toggleRecording() async {
    if (c.isRecording) {
      await c.stop();
      return;
    }
    final ok = await c.start();
    if (!ok && mounted && c.errorMessage != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(c.errorMessage!)));
    }
  }

  Future<void> _addNote() async {
    final text = await showDialog<String>(
      context: context,
      builder: (context) => const _NoteDialog(),
    );
    if (text != null) c.addNote(text);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final next = c.nextStopId;
        return Scaffold(
          appBar: AppBar(
            title: const Text('GPS Lab'),
            actions: [
              IconButton(
                tooltip: 'Puntos de prueba',
                icon: const Icon(Icons.place_outlined),
                onPressed: c.isRecording
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => StopsPage(controller: c),
                        ),
                      ),
              ),
              IconButton(
                tooltip: 'Trazas grabadas',
                icon: const Icon(Icons.folder_open_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TracesPage(storage: c.storage),
                  ),
                ),
              ),
            ],
          ),
          floatingActionButton: c.isRecording && next != null
              ? FloatingActionButton.extended(
                  key: const Key('markNext'),
                  onPressed: () => c.markHere(next),
                  icon: const Icon(Icons.flag),
                  label: Text('Estoy en ${_title(next)}'),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              _StatusCard(controller: c),
              const SizedBox(height: 12),
              _Controls(
                controller: c,
                onToggle: _toggleRecording,
                onNote: _addNote,
              ),
              const SizedBox(height: 16),
              Text('Paradas', style: Theme.of(context).textTheme.titleMedium),
              if (c.stops.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No hay puntos. Añádelos en «Puntos de prueba» (icono de '
                    'chincheta): en el sitio con «Añadir aquí» o importando JSON.',
                  ),
                ),
              for (final stop in c.stops)
                _StopTile(controller: c, stop: stop, isNext: stop.id == next),
              const SizedBox(height: 16),
              Text('Eventos', style: Theme.of(context).textTheme.titleMedium),
              for (final entry in c.log.take(60))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '${_time(entry.at)}  ${entry.message}',
                    style: TextStyle(
                      fontWeight: entry.important
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _title(String id) =>
      c.stops.where((s) => s.id == id).firstOrNull?.title ?? id;
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.controller});

  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final fix = c.lastFix;
    final elapsed = c.isRecording && c.startedAt != null
        ? DateTime.now().toUtc().difference(c.startedAt!)
        : Duration.zero;
    final accuracyColor = fix == null
        ? null
        : fix.accuracy <= 15
        ? Colors.green.shade700
        : fix.accuracy <= 30
        ? Colors.orange.shade800
        : Colors.red.shade700;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              c.isRecording ? '● Grabando  ${_duration(elapsed)}' : 'Detenido',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                Text(
                  'Precisión: ${fix == null ? '—' : '${fix.accuracy.round()} m'}',
                  style: TextStyle(
                    color: accuracyColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Velocidad: ${fix?.speed == null ? '—' : '${fix!.speed!.toStringAsFixed(1)} m/s'}',
                ),
                Text('Posiciones: ${c.acceptedFixes}/${c.totalFixes}'),
                Text(
                  'Batería: ${c.batteryLevel == null ? '—' : '${c.batteryLevel} %'}',
                ),
              ],
            ),
            if (c.gpsLost)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Sin señal GPS válida: usa «Activar a mano» si hace falta.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            if (c.speedSuppressed)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Velocidad alta: activaciones en pausa.'),
              ),
          ],
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.controller,
    required this.onToggle,
    required this.onNote,
  });

  final SessionController controller;
  final VoidCallback onToggle;
  final VoidCallback onNote;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                key: const Key('toggleRecording'),
                onPressed: onToggle,
                icon: Icon(c.isRecording ? Icons.stop : Icons.play_arrow),
                label: Text(c.isRecording ? 'Detener' : 'Iniciar grabación'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: c.isRecording ? onNote : null,
              icon: const Icon(Icons.edit_note),
              label: const Text('Nota'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<GpsProfile>(
          initialValue: c.profile,
          decoration: const InputDecoration(labelText: 'Perfil GPS'),
          items: [
            for (final p in GpsProfile.values)
              DropdownMenuItem(value: p, child: Text(p.label)),
          ],
          onChanged: c.isRecording
              ? null
              : (p) {
                  if (p != null) c.profile = p;
                },
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<ActivationPreference>(
          initialValue: c.preference,
          decoration: const InputDecoration(labelText: 'Modo de activación'),
          items: const [
            DropdownMenuItem(
              value: ActivationPreference.recommended,
              child: Text('El de cada parada (recomendado)'),
            ),
            DropdownMenuItem(
              value: ActivationPreference.automatic,
              child: Text('Todo automático'),
            ),
            DropdownMenuItem(
              value: ActivationPreference.alwaysConfirm,
              child: Text('Pedir confirmación siempre'),
            ),
            DropdownMenuItem(
              value: ActivationPreference.manual,
              child: Text('Manual'),
            ),
          ],
          onChanged: c.isRecording
              ? null
              : (p) {
                  if (p != null) c.preference = p;
                },
        ),
      ],
    );
  }
}

class _StopTile extends StatelessWidget {
  const _StopTile({
    required this.controller,
    required this.stop,
    required this.isNext,
  });

  final SessionController controller;
  final StopConfig stop;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final status = c.statusOf(stop.id);
    final distance = c.distanceTo(stop.id);
    return Card(
      color: isNext ? Theme.of(context).colorScheme.secondaryContainer : null,
      child: ListTile(
        title: Text(stop.title ?? stop.id),
        subtitle: Text(
          '${_statusLabel(status)} · '
          '${distance == null ? '—' : '${distance.round()} m'} · '
          'radio ${stop.arrivalRadius.round()} m · ${_modeLabel(stop.mode)}',
        ),
        trailing: c.isRecording
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (status == StopStatus.awaitingConfirmation)
                    FilledButton(
                      onPressed: () => c.confirm(stop.id),
                      child: const Text('Confirmar'),
                    ),
                  PopupMenuButton<String>(
                    onSelected: (action) => switch (action) {
                      'mark' => c.markHere(stop.id),
                      'manual' => c.activateManually(stop.id),
                      'skip' => c.skip(stop.id),
                      _ => null,
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'mark', child: Text('Estoy aquí')),
                      PopupMenuItem(
                        value: 'manual',
                        child: Text('Activar a mano'),
                      ),
                      PopupMenuItem(value: 'skip', child: Text('Saltar')),
                    ],
                  ),
                ],
              )
            : null,
      ),
    );
  }

  static String _statusLabel(StopStatus? s) => switch (s) {
    null => 'sin grabar',
    StopStatus.pending => 'pendiente',
    StopStatus.approaching => 'aproximándose',
    StopStatus.candidate => 'llegando…',
    StopStatus.awaitingConfirmation => 'esperando confirmación',
    StopStatus.active => 'activa',
    StopStatus.completed => 'activada ✓',
    StopStatus.skipped => 'saltada',
  };

  static String _modeLabel(ActivationMode m) => switch (m) {
    ActivationMode.automatic => 'automática',
    ActivationMode.semiAutomatic => 'con confirmación',
    ActivationMode.manual => 'manual',
  };
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog();

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nota de campo'),
      content: TextField(
        controller: _text,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'Ej.: entro en una calle muy estrecha',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _text.text),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

String _time(DateTime t) {
  final l = t.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(l.hour)}:${two(l.minute)}:${two(l.second)}';
}

String _duration(Duration d) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}
