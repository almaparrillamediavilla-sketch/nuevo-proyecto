import 'package:flutter/services.dart';
import 'package:trigger_engine/trigger_engine.dart';
import 'package:url_launcher/url_launcher.dart';

/// Avisos físicos del recorrido. Los sonidos de marca (earcons) llegarán con
/// el diseño sonoro; de momento, vibración.
abstract interface class TourFeedback {
  void approaching();
  void arrived();
}

class HapticTourFeedback implements TourFeedback {
  @override
  void approaching() => HapticFeedback.mediumImpact();

  @override
  void arrived() async {
    for (var i = 0; i < 3; i++) {
      await HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }
  }
}

/// Abre un enlace fuera de la app (en la app de mapas, el navegador…).
/// Las pruebas lo cambian para no salir de la app.
Future<bool> Function(Uri uri) openExternal = (uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// Abre la app de mapas del móvil (gratuita, sin API): con el punto marcado o,
/// si no lo hay, buscando el lugar por su nombre en [city]. Sin [city], la
/// ciudad del piloto, como hasta ahora (el modo recorrido aún no la pasa).
Future<bool> openInMaps(String placeName, {GeoPoint? point, String? city}) {
  final label = Uri.encodeComponent('$placeName, ${city ?? 'Córdoba'}');
  final uri = point == null
      ? Uri.parse('geo:0,0?q=$label')
      : Uri.parse(
          'geo:${point.latitude},${point.longitude}'
          '?q=${point.latitude},${point.longitude}($label)',
        );
  return openExternal(uri);
}
