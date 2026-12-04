import 'dart:convert';
import 'dart:io';

import 'package:trigger_engine/trigger_engine.dart';

const _usage = '''
Reproduce una traza de campo (JSON Lines) con el motor de activación.

Uso:
  dart run trigger_engine:replay <traza.jsonl> [opciones]

Opciones:
  --radio <m>             Radio de llegada para todas las paradas.
  --consecutivas <n>      Posiciones consecutivas requeridas (por defecto 2).
  --precision-max <m>     Error máximo aceptado (por defecto 50).
  --preferencia <p>       recommended | automatic | alwaysConfirm | manual
  --libre                 Exploración libre (sin orden de paradas).
  --barrido               Prueba varias combinaciones de radio y consecutivas.
  --json                  Salida en JSON en lugar de Markdown.
''';

void main(List<String> args) {
  if (args.isEmpty || args.contains('-h') || args.contains('--help')) {
    stdout.write(_usage);
    exit(args.isEmpty ? 64 : 0);
  }

  String? path;
  double? radius;
  var config = const TriggerConfig();
  var sequential = true;
  var sweep = false;
  var asJson = false;

  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    String value() {
      if (i + 1 >= args.length) _fail('Falta el valor de $a');
      return args[++i];
    }

    switch (a) {
      case '--radio':
        radius = double.tryParse(value()) ?? _fail('Radio no válido');
      case '--consecutivas':
        config = config.copyWith(
          requiredConsecutiveFixes:
              int.tryParse(value()) ?? _fail('Número no válido'),
        );
      case '--precision-max':
        config = config.copyWith(
          maxAccuracy: double.tryParse(value()) ?? _fail('Valor no válido'),
        );
      case '--preferencia':
        final name = value();
        final pref =
            ActivationPreference.values
                .where((p) => p.name == name)
                .firstOrNull ??
            _fail('Preferencia desconocida: $name');
        config = config.copyWith(preference: pref);
      case '--libre':
        sequential = false;
      case '--barrido':
        sweep = true;
      case '--json':
        asJson = true;
      default:
        if (a.startsWith('--')) _fail('Opción desconocida: $a');
        path = a;
    }
  }

  if (path == null) _fail('Indica el archivo de traza');
  final file = File(path);
  if (!file.existsSync()) _fail('No existe: $path');
  final trace = Trace.parse(file.readAsStringSync());

  if (sweep) {
    final rows = sweepTrace(trace, base: config);
    if (asJson) {
      stdout.writeln(
        const JsonEncoder.withIndent('  ').convert([
          for (final r in rows)
            {
              'arrivalRadius': r.arrivalRadius,
              'consecutiveFixes': r.consecutiveFixes,
              ...r.report.toJson(),
            },
        ]),
      );
    } else {
      stdout.write(sweepToMarkdown(rows));
    }
    return;
  }

  final stops = trace.meta?.stops ?? const <StopConfig>[];
  final report = replayTrace(
    trace,
    config: config,
    stops: radius == null ? null : withArrivalRadius(stops, radius),
    sequential: sequential,
  );
  stdout.write(
    asJson
        ? const JsonEncoder.withIndent('  ').convert(report.toJson())
        : report.toMarkdown(),
  );
}

Never _fail(String message) {
  stderr
    ..writeln('Error: $message')
    ..writeln()
    ..write(_usage);
  exit(64);
}
