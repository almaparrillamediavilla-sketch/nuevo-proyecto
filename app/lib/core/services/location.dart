import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:trigger_engine/trigger_engine.dart';

enum LocationAccess { granted, denied, deniedForever, serviceDisabled }

/// Una posición con el rumbo del movimiento, si el sistema lo da.
class GpsReading {
  const GpsReading(this.fix, {this.heading});

  final LocationFix fix;

  /// Rumbo en grados (0 = norte) cuando el usuario se mueve.
  final double? heading;
}

abstract interface class LocationSource {
  Future<LocationAccess> ensurePermission();
  Stream<GpsReading> readings();
}

/// Ubicación precisa solo «mientras se usa la app». Durante el recorrido, un
/// servicio en primer plano con notificación mantiene el GPS con la pantalla
/// apagada (ADR-006), igual que en GPS Lab.
class GeolocatorLocationSource implements LocationSource {
  @override
  Future<LocationAccess> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceDisabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.whileInUse ||
      LocationPermission.always => LocationAccess.granted,
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      _ => LocationAccess.denied,
    };
  }

  @override
  Stream<GpsReading> readings() {
    final settings = Platform.isAndroid
        ? AndroidSettings(
            accuracy: LocationAccuracy.best,
            distanceFilter: 0,
            intervalDuration: const Duration(seconds: 1),
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationTitle: 'Recorrido en curso',
              notificationText: 'Te avisaré al llegar a cada parada.',
              notificationChannelName: 'Recorrido',
              enableWakeLock: true,
              setOngoing: true,
            ),
          )
        : const LocationSettings(accuracy: LocationAccuracy.best);
    return Geolocator.getPositionStream(locationSettings: settings).map(
      (p) => GpsReading(
        LocationFix(
          position: GeoPoint(p.latitude, p.longitude),
          accuracy: p.accuracy,
          speed: p.speed >= 0 ? p.speed : null,
          timestamp: p.timestamp.toUtc(),
        ),
        heading: p.speed > 0.7 && p.heading >= 0 ? p.heading : null,
      ),
    );
  }
}
