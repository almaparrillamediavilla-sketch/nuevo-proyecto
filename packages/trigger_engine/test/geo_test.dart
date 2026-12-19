import 'package:test/test.dart';
import 'package:trigger_engine/trigger_engine.dart';

void main() {
  const origin = GeoPoint(37.8840, -4.7790);

  test('un grado de latitud mide unos 111,2 km', () {
    final d = origin.distanceTo(const GeoPoint(38.8840, -4.7790));
    expect(d, closeTo(111195, 50));
  });

  test('desplazar y medir son operaciones inversas', () {
    for (final bearing in [0.0, 45.0, 90.0, 180.0, 270.0, 333.0]) {
      final p = origin.offset(125, bearing);
      expect(origin.distanceTo(p), closeTo(125, 0.01));
      expect(origin.bearingTo(p), closeTo(bearing % 360, 0.1));
    }
  });

  test('la distancia a sí mismo es cero', () {
    expect(origin.distanceTo(origin), 0);
  });

  test('serialización JSON', () {
    expect(GeoPoint.fromJson(origin.toJson()), origin);
  });
}
