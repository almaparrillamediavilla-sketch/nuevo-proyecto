# Rutas a pie (nombre provisional): prototipo de la app

Prototipo en Flutter con el aspecto y el comportamiento de la app final, hecho para recorrer la ruta piloto R1 («Lo que se cuenta y lo que se sabe») con los guiones reales de [`content/cities/cordoba/pilot-r1`](../content/cities/cordoba/pilot-r1/README.md). No es aún la app del producto: sirve para probar el recorrido completo en la calle.

**Estado:** implementado y compilado (APK 0.3.0). Pruebas automáticas del contenido y del recorrido en verde. **Sin ejecutar todavía en un móvil:** en el entorno de compilación no hay emulador de Android.

## Qué hace

- **Pestañas:** Explorar, Mapa, Mis rutas y Pasaporte, con el [sistema de diseño](../docs/ux-ui/design-system.md) «pop editorial» (rosa y tinta, negro con puntos en el recorrido, Archivo, Archivo ExtraCondensed y Space Mono).
- **Explorar:** lee el [catálogo](../content/README.md): ciudad (con selector; las propuestas se ven pero no se abren), ruta destacada, píldoras por temática con su número de rutas y todas las rutas con su estado.
- **Ficha de una ruta en preparación:** qué quiere contar, aviso de temas delicados, en qué punto está y los lugares candidatos con su estado de verificación.
- **Ficha de la ruta:** paradas, duración, sellos de naturaleza editorial y fuentes con su estado de consulta, leídos de los guiones.
- **Modo recorrido:** presentación, tramos, paradas y cierre. El texto se lee en voz alta párrafo a párrafo, con la palabra en curso resaltada, la parte y el sello de cada segmento, «Para mirar», pausa, repetir y siguiente parte, y el texto completo.
- **Llegadas:** la primera vez, «Ya estoy aquí» empieza la parada y guarda el punto si el GPS da ±25 m o mejor. Las siguientes veces, el motor de activación (`packages/trigger_engine`) avisa al acercarse y activa la parada al llegar, con confirmación en las dos primeras. Si llega una parada mientras suena otra cosa, espera a que termine.
- **Parada opcional:** al acabar la Cuesta del Bailío pregunta si se sigue hasta la plaza del Potro; el cierre cambia según la respuesta.
- **Pasaporte:** un sello por parada escuchada entera, guardado en el móvil.
- **Mapa:** abre cada lugar en la app de mapas del móvil (por su punto, si está marcado, o por su nombre).

## Límites de esta versión

- **Voz:** la app usa las grabaciones de ElevenLabs que lleva dentro, párrafo a párrafo, y lee con la voz del móvil lo que no está grabado o cuyo guion cambió desde la grabación ([audio del piloto](../content/cities/cordoba/pilot-r1/README.md#audio)). El APK lleva las 7 grabaciones (unos 11 MB). La palabra resaltada es aproximada: se calcula por el tiempo, no por la palabra que suena. En cuatro bloques, el corte entre párrafos se ha calculado alineando el audio; si alguno quedara corrido, el audio suena igual de completo y solo se resalta el párrafo equivocado unos segundos. Si el móvil no tiene voz en español y falta alguna grabación, la app lo dice y se puede leer el texto.
- **Sin coordenadas de las paradas:** no se han podido consultar fuentes de coordenadas desde el entorno, así que no se inventan. Se marcan con «Ya estoy aquí» en el primer recorrido.
- **Ilustraciones provisionales:** dibujos generativos por temática en lugar de las fotos de cada parada, que están por hacer.
- **Una sola ruta jugable:** el catálogo tiene 20 rutas de Córdoba, pero solo R1 tiene guiones; el resto enseña su ficha de preparación.
- **Sin probar en un móvil:** falta comprobar sobre todo que la voz (grabada o del móvil) siga encadenando párrafos con la pantalla apagada y que el aviso de llegada funcione con el servicio en primer plano.
- **Firma de depuración:** sirve para instalar a mano, no para Google Play. Un APK compilado con otra clave no se instala encima: hay que desinstalar antes, y entonces se pierden los puntos marcados y los sellos.

## Privacidad y coste

Sin cuentas, sin servidor, sin analítica y sin permiso de Internet: la ruta y sus audios van dentro de la app (el reproductor pide ver el estado de la red, que no permite conectarse). La ubicación se pide «mientras se usa la app» y no sale del móvil. Todas las dependencias son gratuitas y de licencia libre; ninguna llama a servicios de pago.

## Desarrollo

```sh
dart run tool/sync_content.dart   # copia catálogo, guiones y audios a assets/ (no se versiona)
flutter analyze
flutter test
flutter build apk --release        # APK universal; --split-per-abi para uno por arquitectura
```

Capturas de todas las pantallas: `SCREENSHOTS_DIR=/ruta flutter test test/screenshots_test.dart`.
