# Andamira: prototipo de la app

Prototipo en Flutter con el aspecto y el comportamiento de la app final, hecho para recorrer las 20 rutas de Córdoba con sus guiones reales ([`content/cities/cordoba`](../content/README.md#rutas-que-se-pueden-recorrer)). No es aún la app del producto: sirve para probar los recorridos completos en la calle.

**Estado:** implementado y compilado (APK 0.9.0, con las 20 rutas grabadas, el creador de rutas, el modo oscuro, «Ver la ruta», también en Google Maps, y aviso de llegada desde el primer recorrido). Pruebas automáticas del contenido y del recorrido en verde. **Sin ejecutar todavía en un móvil:** en el entorno de compilación no hay emulador de Android.

## Qué hace

- **Pestañas:** Explorar, Mapa, Mis rutas y Pasaporte, con el [sistema de diseño](../docs/ux-ui/design-system.md) «pop editorial» (rosa y tinta, negro con puntos en el recorrido, Archivo, Archivo ExtraCondensed y Space Mono).
- **Explorar:** lee el [catálogo](../content/README.md): ciudad (con selector; las propuestas se ven pero no se abren), ruta destacada, píldoras por temática con su número de rutas y todas las rutas con su estado. Cada ruta tiene de portada una foto real de Wikimedia Commons con licencia libre, recortada con la forma de su temática y con un borde de su color; el crédito va bajo la foto y en «Créditos de las fotos».
- **Ficha de una ruta en preparación:** qué quiere contar, aviso de temas delicados, en qué punto está y los lugares candidatos con su estado de verificación.
- **Ficha de la ruta:** paradas, duración, el recorrido en pequeño, sellos de naturaleza editorial y fuentes con su estado de consulta, leídos de los guiones.
- **Ver la ruta antes de empezar:** desde la ficha («Ver la ruta», junto a «Empezar»), desde la propuesta de «Tu ruta» y al tocar una ruta guardada en «Mis rutas», que ya no empieza sola. Muestra un plano esquemático dibujado en el móvil, sin conexión y sin calles (las paradas numeradas en su sitio aproximado, unidas en orden, con la salida si se eligió, escala y norte) y el paso a paso: el audio de cada parada, los metros y minutos a pie de cada tramo y un botón para abrir cada parada en la app de mapas. **Ver la ruta en Google Maps** (en la ficha, en «Ver la ruta» y en la propuesta) abre la ruta a pie con las paradas en orden, por las calles: es un enlace normal de Google Maps, sin clave ni cuenta, así que no genera gastos. Cada enlace lleva hasta 11 puntos, lo que Google Maps admite al abrirse en su app, así que las rutas más largas van en tramos que se solapan en una parada; en el navegador del móvil Google solo admite 3 paradas intermedias por enlace. Google Maps recibe el punto aproximado de cada parada, no su nombre. «Empezar el recorrido» lleva al aviso de siempre. El cálculo está en `lib/core/routing/route_plan.dart` y da las mismas cifras que el creador de rutas.
- **Modo recorrido:** presentación, tramos, paradas y cierre. El texto se lee en voz alta párrafo a párrafo, con la palabra en curso resaltada, la parte y el sello de cada segmento, «Para mirar», pausa, repetir y siguiente parte, y el texto completo.
- **Llegadas:** la primera vez, el punto aproximado de la parada ([`places.json`](../content/README.md#citiesciudadplacesjson)) hace vibrar el móvil al acercarse (150 m, 200 m si es el de un lugar cercano) y, al llegar (50 m u 80 m), la voz dice «Estás cerca» y la app pregunta si se empieza; nunca empieza sola, porque el punto puede estar en medio del monumento. «Ya estoy aquí» sigue sirviendo si no avisa. Al empezar la parada se guarda el punto si el GPS da ±25 m o mejor. Las siguientes veces, el motor de activación (`packages/trigger_engine`) avisa al acercarse y activa la parada al llegar, con confirmación en las dos primeras. Si llega una parada mientras suena otra cosa, espera a que termine.
- **Parada anterior:** durante el recorrido, «Volver a la parada anterior» (o a la presentación) la hace sonar otra vez desde el principio, sin terminar la ruta; después el recorrido sigue desde ahí.
- **Parada opcional:** en las rutas que la tienen (R1, «Poetas en la calle», «Mayo»), antes de ella pregunta si se sigue; el cierre cambia según la respuesta.
- **Pasaporte:** un sello por parada escuchada entera, guardado en el móvil. Cada sello es distinto: la forma cambia de una parada a la siguiente, el dibujo sale del lugar (una torre, un puente, una fuente…) o, si no hay pista, de la temática, y lleva el nombre de la parada, la ciudad y la fecha.
- **Crear mi propia ruta** (en Explorar): temática o «Sorpréndeme», 45 a 120 minutos y punto de partida (me da igual, mi ubicación una vez o un sitio de la lista), con el ritmo como opción. Propone una ruta que junta historias enteras de las 20 rutas, explica por qué las eligió y qué dejó fuera, y deja quitar y añadir historias y cambiar el tiempo. Se puede empezar o guardar en «Mis rutas» («Creadas por mí»). Funciona sin conexión y sin IA: el motor está en `lib/core/routing` ([diseño](../docs/architecture/architecture.md#5-motor-de-rutas-sin-ia-generativa)).
- **Modo oscuro:** en *Mis rutas → Apariencia* (o el icono de arriba), según el móvil, siempre claro o siempre oscuro ([colores](../docs/ux-ui/design-system.md#41-modo-oscuro)). El recorrido es negro en los dos modos.
- **Mapa:** abre cada lugar en la app de mapas del móvil (por su punto, si está marcado, o por su nombre).

## Límites de esta versión

- **Voz:** la app usa las grabaciones de ElevenLabs que lleva dentro, párrafo a párrafo, y lee con la voz del móvil lo que no está grabado o cuyo guion cambió desde la grabación ([audio del piloto](../content/cities/cordoba/pilot-r1/README.md#audio)). El APK 0.6.0 lleva grabadas las 20 rutas: R1, regrabada con Carmelo y sus guiones actuales, «Tabernas y mercados» y «A la luz de los faroles», con Carmelo, las cuatro rutas de misterio de día («Crónica negra», «Tras el ángel custodio», «Tesoros y enigmas» y «Calles con nombre de leyenda»), con Carmelo, «Misión Malmuerta», con Elena, «Mayo: cruces, patios y feria», con Alexis, «Córdoba en Navidad», con Alexis y las voces de una abuela y su nieto, «Guardianes del puente», con Elena, «Manos de Córdoba», con Carmelo, y las cinco de «Capas de la historia» («De Corduba a Qurtuba», «Qurtuba, capital omeya», «La ciudad después de 1236», «Lo que ya no está» y «El río y sus molinos»), con Mario, y las tres de «Amor y palabra» («Historias de amor», «Poetas en la calle» y «Los sabios de Córdoba»), con Martin Osborne. Parte del audio de 11 rutas se generó con el plan gratuito de ElevenLabs y solo sirve para probar, no para publicar ([D-03](../docs/development/technical-decisions.md#d-03-voz-de-las-narraciones--aceptada-2026-12-05-elevenlabs)). La palabra resaltada es aproximada: se calcula por el tiempo, no por la palabra que suena. En las tomas largas, el corte entre párrafos sale de alinear el audio con su texto; si alguno quedara corrido, el audio suena igual de completo y solo se resalta el párrafo equivocado unos segundos. Si el móvil no tiene voz en español y falta alguna grabación, la app lo dice y se puede leer el texto.
- **Paradas sin punto exacto:** el creador de rutas, «Ver la ruta» y el primer aviso de llegada usan un punto aproximado por parada ([`places.json`](../content/README.md#citiesciudadplacesjson)), sacado de Wikipedia. Sus radios (50 y 80 m) son una hipótesis: falta comprobar en la calle si avisan a tiempo o demasiado pronto, sobre todo en paradas muy juntas.
- **Distancias y tiempos estimados** (creador de rutas y «Ver la ruta»): el camino se calcula en línea recta más un 35 %, sin el callejero; los minutos de escucha salen de las grabaciones. Falta comprobarlos andando. El plano no es un mapa de calles: el mapa de la ciudad sin conexión sigue en preparación.
- **Sin fotos por parada:** solo la portada de cada ruta tiene foto; las paradas llevan dibujos generativos por temática.
- **Guiones en borrador:** las 20 rutas se pueden recorrer, pero sus guiones no se han revisado ni probado sobre el terreno, y muchas paradas se apoyan en fuentes orientativas marcadas como pendientes.
- **Sin probar en un móvil:** falta comprobar sobre todo que la voz (grabada o del móvil) siga encadenando párrafos con la pantalla apagada y que el aviso de llegada funcione con el servicio en primer plano.
- **Firma de depuración:** sirve para instalar a mano, no para Google Play. Un APK compilado con otra clave no se instala encima: hay que desinstalar antes, y entonces se pierden los puntos marcados y los sellos.

## Privacidad y coste

Sin cuentas, sin servidor, sin analítica y sin permiso de Internet: las rutas, sus fotos y sus audios van dentro de la app (el reproductor pide ver el estado de la red, que no permite conectarse). La ubicación se pide «mientras se usa la app» y no sale del móvil. Todas las dependencias son gratuitas y de licencia libre; ninguna llama a servicios de pago.

## Desarrollo

```sh
dart run tool/sync_content.dart   # copia catálogo, guiones y audios a assets/ (no se versiona)
flutter analyze
flutter test
flutter build apk --release --split-per-abi   # el que se instala es app-arm64-v8a-release.apk
```

Compila siempre con `--split-per-abi`: los APK que se reparten son por arquitectura y su número de versión interno lleva sumado 2000 en arm64 (0.5.0 = 2006). Un APK universal queda por debajo (0.5.1 = 7) y Android no lo instala encima: se queda en «Preparando la aplicación».

Capturas de todas las pantallas: `SCREENSHOTS_DIR=/ruta flutter test test/screenshots_test.dart`.
