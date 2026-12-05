import 'package:material_ui/material_ui.dart';

import '../../core/content/catalog.dart';
import '../../core/content/models.dart';
import '../../core/services/feedback.dart';
import '../../core/ui/cover.dart';
import '../../core/ui/pop.dart';
import '../../core/ui/seal.dart';
import '../../core/ui/theme.dart';
import 'tour_controller.dart';

const _ordinals = ['primero', 'segundo', 'tercero', 'cuarto', 'quinto', 'sexto'];

/// Lo que suena: presentación, parada o cierre.
class PlayerView extends StatelessWidget {
  const PlayerView({super.key, required this.controller, required this.entry});

  final TourController controller;
  final RouteEntry entry;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final stop = c.playingStop;
    final segment = c.currentSegment;
    final (overline, title) = switch (c.phase) {
      TourPhase.intro => ('Antes de empezar', 'Presentación'),
      TourPhase.closing => ('Final', 'Cierre'),
      _ => ('Capítulo ${_ordinals[(stop!.number - 1).clamp(0, _ordinals.length - 1)]}', stop.title),
    };
    return Column(
      children: [
        SizedBox(
          height: 190,
          child: Stack(
            children: [
              Positioned(
                top: 16,
                right: 12,
                bottom: 16,
                width: 118,
                child: RouteCover(
                  entry: entry,
                  kind: BlobKind.values[(stop?.number ?? 1) % BlobKind.values.length],
                  seed: stop?.number ?? 7,
                  border: 4,
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 140, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        overline.toUpperCase(),
                        style: monoLabel(
                          size: 12,
                          weight: FontWeight.w700,
                          color: AppColors.acento,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title.toUpperCase(),
                        style: posterStyle(title.length > 24 ? 30 : 38, color: AppColors.claro),
                        maxLines: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (segment != null && segment.seals.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [for (final n in segment.seals) SealChip(n, dense: true)],
                    ),
                  ),
                if (!c.voiceAvailable) const _NoVoiceNotice(),
                Expanded(
                  child: SingleChildScrollView(
                    child: _Karaoke(text: c.currentParagraph, offset: c.charOffset),
                  ),
                ),
                if (c.phase == TourPhase.atStop && stop?.observation != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _LookAt(text: stop!.observation!),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: _SegmentProgress(controller: c),
        ),
        _Controls(controller: c),
        _NextUp(controller: c),
      ],
    );
  }
}

class _Karaoke extends StatelessWidget {
  const _Karaoke({required this.text, required this.offset});

  final String text;
  final int offset;

  @override
  Widget build(BuildContext context) {
    final o = offset.clamp(0, text.length);
    var end = text.indexOf(' ', o);
    if (end < 0) end = text.length;
    const base = TextStyle(fontSize: 21, height: 1.45, fontWeight: FontWeight.w400);
    return Text.rich(
      TextSpan(
        style: base.copyWith(color: AppColors.claro),
        children: [
          TextSpan(
            text: text.substring(0, o),
            style: const TextStyle(color: AppColors.claroApagado),
          ),
          TextSpan(
            text: text.substring(o, end),
            style: const TextStyle(
              decoration: TextDecoration.underline,
              decorationColor: AppColors.acento,
              decorationThickness: 2,
            ),
          ),
          TextSpan(text: text.substring(end)),
        ],
      ),
    );
  }
}

class _LookAt extends StatelessWidget {
  const _LookAt({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1A17),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.acentoBorde),
      ),
      child: Row(
        children: [
          const Icon(Icons.visibility_outlined, color: AppColors.acento),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PARA MIRAR',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: AppColors.acento,
                  ),
                ),
                Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoVoiceNotice extends StatelessWidget {
  const _NoVoiceNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.nocheAlta,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Text(
        'Este móvil no tiene voz en español. Puedes leer el texto y pasar '
        'de parte con «Siguiente», o instalar la voz en Ajustes › Idiomas › '
        'Salida de texto a voz.',
        style: TextStyle(fontSize: 14),
      ),
    );
  }
}

class _SegmentProgress extends StatelessWidget {
  const _SegmentProgress({required this.controller});

  final TourController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final content = c.content;
    double fill(int i) {
      if (i < c.segmentIndex) return 1;
      if (i > c.segmentIndex) return 0;
      final seg = content[i];
      var before = 0;
      for (var p = 0; p < c.paragraphIndex; p++) {
        before += countWords(seg.paragraphs[p]);
      }
      final para = seg.paragraphs[c.paragraphIndex];
      before += countWords(para.substring(0, c.charOffset.clamp(0, para.length)));
      return seg.wordCount == 0 ? 0 : before / seg.wordCount;
    }

    const small = TextStyle(
      fontSize: 13,
      color: AppColors.claroTenue,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    return Column(
      children: [
        SizedBox(
          height: 6,
          child: Row(
            children: [
              for (final (i, s) in content.indexed) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  flex: s.wordCount.clamp(1, 10000),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: fill(i),
                      minHeight: 6,
                      color: AppColors.claro,
                      backgroundColor: AppColors.nocheTenue,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(formatClock(c.estimatedElapsed), style: small),
            Expanded(
              child: Text(
                content.length > 1 ? 'Parte ${c.segmentIndex + 1} de ${content.length}' : '',
                textAlign: TextAlign.center,
                style: small,
              ),
            ),
            Text(formatClock(c.estimatedTotal), style: small),
          ],
        ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.controller});

  final TourController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final side = IconButton.styleFrom(
      fixedSize: const Size(58, 58),
      side: const BorderSide(color: AppColors.nocheBorde),
      foregroundColor: AppColors.claro,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            style: side,
            tooltip: 'Repetir esta parte',
            onPressed: c.previousPart,
            icon: const Icon(Icons.replay),
          ),
          const SizedBox(width: 28),
          IconButton.filled(
            style: IconButton.styleFrom(
              fixedSize: const Size(80, 80),
              backgroundColor: AppColors.claro,
              foregroundColor: AppColors.noche,
              disabledBackgroundColor: AppColors.nocheTenue,
            ),
            tooltip: c.isPlaying ? 'Pausa' : 'Reproducir',
            onPressed: c.voiceAvailable ? c.togglePlay : null,
            icon: Icon(c.isPlaying ? Icons.pause : Icons.play_arrow, size: 40),
          ),
          const SizedBox(width: 28),
          IconButton(
            style: side,
            tooltip: 'Siguiente parte',
            onPressed: c.nextPart,
            icon: const Icon(Icons.skip_next),
          ),
        ],
      ),
    );
  }
}

class _NextUp extends StatelessWidget {
  const _NextUp({required this.controller});

  final TourController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final stops = c.route.stops;
    final StopContent? next = switch (c.phase) {
      TourPhase.intro => stops.first,
      TourPhase.atStop when c.targetIndex + 1 < stops.length => stops[c.targetIndex + 1],
      _ => null,
    };
    if (next == null) return const SizedBox(height: 12);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.nocheAlta,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.acentoFondo,
            foregroundColor: AppColors.claro,
            child: Text('${next.number}', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  next.optional ? 'Después (opcional)' : 'Después',
                  style: const TextStyle(fontSize: 12, color: AppColors.claroTenue),
                ),
                Text(
                  next.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => openInMaps(next.title, point: c.pointOf(next.id)),
            icon: const Icon(Icons.map_outlined, size: 18),
            label: const Text('Mapa'),
          ),
        ],
      ),
    );
  }
}

/// Texto completo de lo que suena, por partes y con su sello.
void showTranscript(BuildContext context, TourController c) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => Theme(
      data: buildTourTheme(),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (context, scroll) => ListenableBuilder(
          listenable: c,
          builder: (context, _) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            children: [
              Text(
                c.playingStop?.title ?? 'Cierre',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              for (final (i, s) in c.content.indexed) ...[
                if (s.seals.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Wrap(
                      spacing: 6,
                      children: [for (final n in s.seals) SealChip(n, dense: true)],
                    ),
                  ),
                for (final (j, p) in s.paragraphs.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      p,
                      style: TextStyle(
                        fontSize: 17,
                        height: 1.45,
                        color: i == c.segmentIndex && j == c.paragraphIndex
                            ? AppColors.claro
                            : AppColors.claroTenue,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
