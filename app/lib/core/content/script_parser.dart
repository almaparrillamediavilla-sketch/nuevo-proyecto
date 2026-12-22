import 'package:trigger_engine/trigger_engine.dart';

import 'models.dart';

/// Lee los guiones en Markdown de `content/cities/<ciudad>/<ruta>` con las
/// convenciones descritas en su README: el texto locutado va en citas (`>`)
/// y cada segmento indica su naturaleza en el encabezado `### n.m · …`.
class ScriptParser {
  const ScriptParser();

  StopContent parseStop(String id, String markdown) {
    final lines = markdown.split('\n');
    final heading = lines.firstWhere((l) => l.startsWith('# '));
    final match = RegExp(r'^# (\d+) · (.+)$').firstMatch(heading.trim());
    if (match == null) {
      throw FormatException('Encabezado inesperado en $id: $heading');
    }
    var title = match.group(2)!.trim();
    final optional = title.contains('(opcional)');
    title = title.replaceAll('(opcional)', '').trim();

    final fields = _tableFields(lines);
    return StopContent(
      id: id,
      number: int.parse(match.group(1)!),
      title: title,
      mode: _mode(fields['Modo de activación']),
      duration: _duration(fields['Duración estimada']),
      segments: parseSegments(_section(lines, 'Guion')),
      observation: _observation(lines),
      walkNote: _firstSentence(fields['Tramo previo']),
      optional: optional,
    );
  }

  /// Segmentos de una sección `## Guion`.
  List<Segment> parseSegments(List<String> lines) {
    final segments = <Segment>[];
    String? id;
    String? label;
    var paragraphs = <String>[];
    var speakers = <String?>[];
    var current = StringBuffer();
    String? speaker;

    void closeParagraph() {
      final text = current.toString().trim();
      if (text.isNotEmpty) {
        paragraphs.add(text);
        speakers.add(speaker);
      }
      current = StringBuffer();
      speaker = null;
    }

    void closeSegment() {
      closeParagraph();
      if (id != null && paragraphs.isNotEmpty) {
        segments.add(
          Segment(
            id: id,
            label: label!,
            natures: naturesOf(label),
            paragraphs: paragraphs,
            speakers: speakers.any((s) => s != null) ? speakers : const [],
          ),
        );
      }
      paragraphs = <String>[];
      speakers = <String?>[];
    }

    for (final raw in lines) {
      final line = raw.trimRight();
      if (line.startsWith('### ')) {
        closeSegment();
        final parts = line.substring(4).split(' · ');
        id = parts.first.trim();
        label = parts.length > 1 ? _plain(parts[1].trim()) : '';
      } else if (line.startsWith('>')) {
        var text = line.substring(1).trim();
        if (text.isEmpty) {
          closeParagraph();
        } else {
          if (current.isEmpty) {
            final who = _speaker.firstMatch(text);
            if (who != null) {
              speaker = who.group(1)!.trim();
              text = who.group(2)!;
            }
          }
          final spoken = spokenText(_plain(text));
          if (spoken.isEmpty) continue;
          if (current.isNotEmpty) current.write(' ');
          current.write(spoken);
        }
      } else if (line.isEmpty) {
        closeParagraph();
      }
    }
    closeSegment();
    return segments;
  }

  /// Fuentes de la tabla `## Fuentes` del README de la ruta.
  List<Source> parseSources(String readme) {
    final out = <Source>[];
    for (final line in _section(readme.split('\n'), 'Fuentes')) {
      final cells = line.split('|').map((c) => c.trim()).toList();
      if (cells.length < 6 || !RegExp(r'^F\d+$').hasMatch(cells[1])) continue;
      out.add(
        Source(
          id: cells[1],
          citation: _plain(cells[2]),
          kind: _plain(cells[3]),
          status: _plain(cells[4]),
        ),
      );
    }
    return out;
  }

  /// Título de la ruta: el texto entre comillas del encabezado del README.
  String parseRouteTitle(String readme) {
    final heading = readme.split('\n').firstWhere((l) => l.startsWith('# '));
    final quoted = RegExp('«(.+)»').firstMatch(heading);
    return quoted?.group(1) ?? heading.substring(2).trim();
  }

  static final _speaker = RegExp(r'^\*\*([^*:]+):\*\*\s*(.*)$');
  static final _direction = RegExp(r'\[[^\]]*\](?!\()\s*');

  /// Texto sin las acotaciones entre corchetes (`[tense]`, `[whispers]`…),
  /// que solo sirven para grabar la voz.
  static String spokenText(String text) =>
      text.replaceAll(_direction, '').replaceAll(RegExp(r'\s{2,}'), ' ').trim();

  static List<Nature> naturesOf(String label) {
    final l = label.toLowerCase();
    return [
      if (l.contains('hecho documentado')) Nature.documented,
      if (l.contains('leyenda')) Nature.legend,
      if (l.contains('interpretación')) Nature.interpretation,
      if (l.contains('recreación')) Nature.recreation,
      if (l.contains('ficción')) Nature.fiction,
      if (l.contains('orientación')) Nature.orientation,
    ];
  }

  Map<String, String> _tableFields(List<String> lines) {
    final fields = <String, String>{};
    for (final line in lines) {
      if (line.startsWith('## ')) break;
      if (!line.startsWith('|')) continue;
      final cells = line.split('|').map((c) => c.trim()).toList();
      if (cells.length >= 4) fields[cells[1]] = cells[2];
    }
    return fields;
  }

  ActivationMode _mode(String? value) {
    final v = (value ?? '').toLowerCase();
    if (v.startsWith('con confirmación')) return ActivationMode.semiAutomatic;
    if (v.startsWith('automático')) return ActivationMode.automatic;
    return ActivationMode.manual;
  }

  Duration _duration(String? value) {
    final m = RegExp(r'(\d+) min (\d+) s').firstMatch(value ?? '');
    if (m == null) return Duration.zero;
    return Duration(minutes: int.parse(m.group(1)!), seconds: int.parse(m.group(2)!));
  }

  String? _firstSentence(String? value) {
    if (value == null || value.isEmpty) return null;
    final text = _plain(value);
    final end = text.indexOf('. ');
    return end > 0 ? text.substring(0, end + 1) : text;
  }

  String? _observation(List<String> lines) {
    for (final line in lines) {
      const marker = '- **Qué mirar:**';
      if (!line.startsWith(marker)) continue;
      var text = _plain(line.substring(marker.length).trim());
      final end = text.indexOf('. ');
      if (end > 0) text = text.substring(0, end);
      if (text.endsWith('.')) text = text.substring(0, text.length - 1);
      return text[0].toUpperCase() + text.substring(1);
    }
    return null;
  }

  List<String> _section(List<String> lines, String name) {
    final start = lines.indexWhere((l) => l.trim() == '## $name');
    if (start < 0) return const [];
    final out = <String>[];
    for (final line in lines.skip(start + 1)) {
      if (line.startsWith('## ')) break;
      out.add(line);
    }
    return out;
  }

  /// Quita el marcado de Markdown que no se lee en voz alta.
  static String _plain(String text) => text
      .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]*\)'), (m) => m.group(1)!)
      .replaceAllMapped(RegExp(r'\*\*([^*]+)\*\*'), (m) => m.group(1)!)
      .replaceAllMapped(RegExp(r'\*([^*]+)\*'), (m) => m.group(1)!)
      .replaceAll('`', '');
}
