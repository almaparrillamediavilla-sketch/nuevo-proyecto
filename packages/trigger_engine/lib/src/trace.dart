import 'dart:convert';

import 'location_fix.dart';
import 'stop.dart';

/// Formato de las trazas de campo: JSON Lines, un objeto por línea.
///
/// ```
/// {"type":"meta","version":1,"startedAt":"…","device":"…","stops":[…]}
/// {"type":"fix","t":"…","lat":37.88,"lon":-4.78,"acc":12.5,"spd":1.2}
/// {"type":"marker","t":"…","stopId":"p1"}      ← «estoy en el punto»
/// {"type":"battery","t":"…","level":87}
/// {"type":"note","t":"…","text":"…"}
/// {"type":"event","t":"…","event":{…}}           ← eventos vistos en vivo
/// ```
///
/// Los marcadores son la **verdad de campo**: la persona que prueba pulsa
/// «Estoy aquí» cuando se encuentra en el punto de vista de la parada.
const int traceFormatVersion = 1;

sealed class TraceRecord {
  const TraceRecord(this.timestamp);

  final DateTime timestamp;

  Map<String, Object?> toJson();

  String encode() => jsonEncode(toJson());

  static TraceRecord? decode(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return null;
    final json = (jsonDecode(trimmed) as Map).cast<String, Object?>();
    return switch (json['type']) {
      'meta' => TraceMeta.fromJson(json),
      'fix' => TraceFix(LocationFix.fromJson(json)),
      'marker' => TraceMarker(
        DateTime.parse(json['t']! as String),
        json['stopId']! as String,
      ),
      'battery' => TraceBattery(
        DateTime.parse(json['t']! as String),
        (json['level']! as num).toInt(),
      ),
      'note' => TraceNote(
        DateTime.parse(json['t']! as String),
        json['text']! as String,
      ),
      'event' => TraceLiveEvent(
        DateTime.parse(json['t']! as String),
        (json['event']! as Map).cast<String, Object?>(),
      ),
      _ => null,
    };
  }
}

final class TraceMeta extends TraceRecord {
  TraceMeta({
    required DateTime startedAt,
    required this.stops,
    this.device,
    this.settings = const {},
  }) : super(startedAt);

  final List<StopConfig> stops;
  final String? device;

  /// Ajustes de captura (perfil GPS, filtro de distancia…).
  final Map<String, Object?> settings;

  @override
  Map<String, Object?> toJson() => {
    'type': 'meta',
    'version': traceFormatVersion,
    'startedAt': timestamp.toUtc().toIso8601String(),
    if (device != null) 'device': device,
    'settings': settings,
    'stops': [for (final s in stops) s.toJson()],
  };

  factory TraceMeta.fromJson(Map<String, Object?> json) => TraceMeta(
    startedAt: DateTime.parse(json['startedAt']! as String),
    device: json['device'] as String?,
    settings: (json['settings'] as Map?)?.cast<String, Object?>() ?? const {},
    stops: [
      for (final s in (json['stops'] as List?) ?? const <Object?>[])
        StopConfig.fromJson((s! as Map).cast<String, Object?>()),
    ],
  );
}

final class TraceFix extends TraceRecord {
  TraceFix(this.fix) : super(fix.timestamp);

  final LocationFix fix;

  @override
  Map<String, Object?> toJson() => {'type': 'fix', ...fix.toJson()};
}

final class TraceMarker extends TraceRecord {
  const TraceMarker(super.timestamp, this.stopId);

  final String stopId;

  @override
  Map<String, Object?> toJson() => {
    'type': 'marker',
    't': timestamp.toUtc().toIso8601String(),
    'stopId': stopId,
  };
}

final class TraceBattery extends TraceRecord {
  const TraceBattery(super.timestamp, this.level);

  /// Porcentaje de batería (0–100).
  final int level;

  @override
  Map<String, Object?> toJson() => {
    'type': 'battery',
    't': timestamp.toUtc().toIso8601String(),
    'level': level,
  };
}

final class TraceNote extends TraceRecord {
  const TraceNote(super.timestamp, this.text);

  final String text;

  @override
  Map<String, Object?> toJson() => {
    'type': 'note',
    't': timestamp.toUtc().toIso8601String(),
    'text': text,
  };
}

final class TraceLiveEvent extends TraceRecord {
  const TraceLiveEvent(super.timestamp, this.event);

  final Map<String, Object?> event;

  @override
  Map<String, Object?> toJson() => {
    'type': 'event',
    't': timestamp.toUtc().toIso8601String(),
    'event': event,
  };
}

/// Una traza completa en memoria.
class Trace {
  Trace(this.records);

  factory Trace.parse(String content) => Trace([
    for (final line in const LineSplitter().convert(content))
      ?TraceRecord.decode(line),
  ]);

  final List<TraceRecord> records;

  TraceMeta? get meta => records.whereType<TraceMeta>().firstOrNull;
  List<LocationFix> get fixes => [
    for (final r in records.whereType<TraceFix>()) r.fix,
  ];
  List<TraceMarker> get markers => records.whereType<TraceMarker>().toList();
  List<TraceBattery> get battery => records.whereType<TraceBattery>().toList();

  String encode() => '${records.map((r) => r.encode()).join('\n')}\n';
}
