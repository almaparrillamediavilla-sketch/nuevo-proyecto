import 'dart:async';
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
  /// Estado del permiso y de la ubicación del móvil, sin preguntar nada.
  Future<LocationAccess> checkPermission();

  /// Pide el permiso «mientras se usa la app» si aún se puede preguntar.
  Future<LocationAccess> ensurePermission();

  /// Abre los ajustes del móvil que lo resuelven: la ubicación, si está
  /// apagada, o los permisos de la app, si se denegó para siempre.
  Future<void> openSettings(LocationAccess access);

  Stream<GpsReading> readings();

  /// Dónde está el móvil, a grandes rasgos, una sola vez: la última posición
  /// que conoce el sistema o, si no hay, una nueva de poca precisión. Null si
  /// no se sabe en unos segundos. Necesita el permiso ya concedido.
  Future<GeoPoint?> roughPosition();

  /// Dónde está el móvil ahora, con la precisión del GPS, una sola vez (para
  /// «Cerca de ti»). Si no llega en unos segundos, la de [roughPosition].
  /// Necesita el permiso ya concedido. No se guarda.
  Future<GeoPoint?> currentPosition();
}

/// Ubicación precisa solo «mientras se usa la app». Durante el recorrido, un
/// servicio en primer plano con notificación mantiene el GPS con la pantalla
/// apagada (ADR-006), igual que en GPS Lab.
class GeolocatorLocationSource implements LocationSource {
  @override
  Future<LocationAccess> checkPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceDisabled;
    }
    return _access(await Geolocator.checkPermission());
  }

  @override
  Future<LocationAccess> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceDisabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return _access(permission);
  }

  static LocationAccess _access(LocationPermission permission) => switch (permission) {
    LocationPermission.whileInUse || LocationPermission.always => LocationAccess.granted,
    LocationPermission.deniedForever => LocationAccess.deniedForever,
    _ => LocationAccess.denied,
  };

  @override
  Future<void> openSettings(LocationAccess access) async {
    if (access == LocationAccess.serviceDisabled) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  @override
  Future<GeoPoint?> currentPosition() async {
    try {
      final now = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return GeoPoint(now.latitude, now.longitude);
    } on Object {
      return roughPosition();
    }
  }

  @override
  Future<GeoPoint?> roughPosition() async {
    try {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return GeoPoint(last.latitude, last.longitude);
      final now = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return GeoPoint(now.latitude, now.longitude);
    } on Object {
      return null;
    }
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
