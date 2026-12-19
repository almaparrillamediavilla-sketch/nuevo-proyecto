# GPS Lab

Herramienta de campo de la Fase 0.5 A. **No es la app del producto**: no tiene diseño ni contenido. Graba trazas GPS en el móvil y aplica en vivo el motor de activación de [`packages/trigger_engine`](../../packages/trigger_engine), para medir el GPS en las calles de Córdoba y calibrar el motor.

**Estado:** Implementado y compilado. Probado con pruebas automáticas y GPS simulado (`flutter test`). El APK de la versión 0.1.0 se compiló el 5 de diciembre de 2026 en el entorno de Claude Code y se comprobaron su firma y sus permisos, pero **todavía no se ha instalado ni ejecutado en un móvil**.

El procedimiento de la prueba (qué rutas, cuántas pasadas, cómo marcar y cómo analizar) está en el [protocolo de campo](../../docs/development/field-test-protocol.md).

## Instalar el APK ya compilado

1. Descarga en el móvil el APK que te pasó Claude: `GPS-Lab-0.1.0-arm64.apk` para cualquier Android de los últimos años, o `GPS-Lab-0.1.0-universal.apk` si ese no se instala.
2. Ábrelo desde Descargas. Android pedirá permiso para instalar apps de origen desconocido en el navegador o en la app con la que lo abras: concédelo solo para esta instalación.
3. Google Play Protect puede avisar de que la app no es conocida, porque no viene de la tienda. Elige «Instalar de todas formas».

Requisitos: Android 7.0 o posterior.

## Compilar e instalar (Android)

Requisitos, todos gratuitos: Flutter estable con Dart 3.14 o posterior, Android Studio (incluye el SDK de Android) y un móvil Android con la depuración USB activada.

```bash
cd tools/gps_lab
flutter pub get
flutter test                  # 12 pruebas con GPS simulado
flutter run --release         # instala y abre la app en el móvil conectado por USB
# o, para pasar el APK por otro medio:
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```

Usa la versión `--release` para medir batería: la de depuración consume más. El APK va firmado con la clave de depuración de tu ordenador, que basta para instalarlo a mano; no sirve para Google Play.

## Permisos

- Ubicación precisa **solo mientras se usa la app**. No pide ubicación «siempre»: la grabación sigue con la pantalla apagada gracias a un servicio en primer plano con notificación (`geolocator`).
- Notificaciones (Android 13 o posterior): la app no las pide. Actívalas en Ajustes para ver el aviso de grabación.
- Algunos fabricantes cierran los servicios en segundo plano para ahorrar batería. Desactiva la optimización de batería para GPS Lab (consulta tu marca en [dontkillmyapp.com](https://dontkillmyapp.com)).

## Pantallas

- **Inicio:** estado del GPS (precisión, velocidad, posiciones aceptadas, batería), iniciar o detener, nota de campo, perfil GPS (precisión de 1 s o ahorro con filtro de 10 m) y modo de activación. Debajo, las paradas con su estado y distancia, y el registro de eventos. Durante la grabación, el botón flotante «Estoy en…» marca la llegada a la siguiente parada; el menú de cada parada permite marcar, activar a mano o saltar.
- **Puntos de prueba** (icono de chincheta): «Añadir aquí» mide 15 s quieto y guarda la media ponderada de las posiciones con precisión de 30 m o mejor. También se puede importar o copiar la lista en JSON y reordenarla.
- **Trazas grabadas** (icono de carpeta): compartir o borrar cada traza.

La app vibra al aproximarse, al llegar y ante avisos. Es solo informativo: lo que cuenta es la traza.

## Formato de los puntos

Lista JSON; solo `id`, `lat` y `lon` son obligatorios:

```json
[
  {
    "id": "p1",
    "title": "Nombre del punto de vista",
    "lat": 37.0,
    "lon": -4.0,
    "arrivalRadius": 30,
    "approachRadius": 100,
    "mode": "automatic"
  }
]
```

`mode` admite `automatic`, `semiAutomatic` (pide confirmación) o `manual`. Las coordenadas del ejemplo son ficticias: los puntos reales se toman en el sitio.

## Formato de las trazas

Un archivo `traza_AAAAMMDD_HHMMSS.jsonl` por grabación, en JSON Lines, con un registro por línea:

- `meta`: puntos y configuración del motor y del perfil GPS.
- `fix`: cada posición (hora, coordenadas, precisión y velocidad).
- `marker`: «estoy aquí», la verdad de campo.
- `battery`: nivel de batería cada minuto.
- `note`: notas de campo.
- `event`: lo que decidió el motor en vivo.

La traza no incluye nombre, cuenta ni identificador del móvil: solo la plataforma. Los tipos están en [`trace.dart`](../../packages/trigger_engine/lib/src/trace.dart).

## Limitaciones conocidas

- Solo Android: iOS no está configurado.
- No reproduce audio: cada activación se da por completada al instante para pasar a la siguiente parada.
- La vibración puede no notarse con el móvil en el bolsillo.
