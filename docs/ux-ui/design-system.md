# Dirección artística y sistema de diseño

> Estado: **versión 2, «pop editorial»**, a partir de las dos referencias que enviaste el 5 de diciembre de 2026 (titulares grandes en minúscula, formas orgánicas, píldoras con contador y fondo de puntos; rosa pastel, mayúsculas condensadas, etiquetas monoespaciadas y pegatinas giradas). Se toma el estilo, no las marcas de las referencias. Sustituye a la versión 1 (cal, almagre y serifa) · Última actualización: 2026-12-17
> Aplicada en la app 0.3.0 ([`theme.dart`](../../app/lib/core/ui/theme.dart) y [`pop.dart`](../../app/lib/core/ui/pop.dart)). Componentes de navegación y listas añadidos en la 0.10.0 (Fase A de UX, 2026-12-13); movimiento, en la 0.12.0; intro narrada, en la 0.13.0; mapa de calles y cabecera de ciudad con fotos, en la 0.15.0.

## 1. Concepto: «una identidad, dos registros, un tinte por temática»

- **Una identidad.** Tipografías, píldoras, pegatinas, sellos editoriales, iconos y voz son constantes en todas las ciudades y temáticas. **No hay nada cordobés en el sistema**: la ciudad aporta contenido, no estilo.
- **Dos registros.** *Explorar* (rosa claro, tarjetas blancas, tinta negra) y *Recorrido* (negro con retícula de puntos y acento lila). El cambio de fondo marca que has entrado en la historia.
- **Un tinte por temática.** Cada temática tiene un color y un dibujo generativo propio; no cambia las tipografías ni los componentes.

## 2. Arquitectura

```
Marca (constante: tipografías, componentes, sellos)
  └── Temática (tinte y dibujo; común a todas las ciudades)
        └── Ciudad (solo contenido: rutas, lugares, textos)
              └── Ruta
```

Las temáticas y su color están en [`content/catalog.json`](../../content/catalog.json); el dibujo de cada una, en `TopicArt`. Añadir una ciudad no toca el diseño.

## 3. Registros

| | Explorar | Recorrido |
|---|---|---|
| Fondo | Rosa pastel `#FBE1EE` | Negro `#0E0E0E` con puntos `#2C2C2C` cada 18 px |
| Superficies | Tarjetas blancas, radio 28–32 | Gris `#1B1B1B`, borde `#3A3A3A` |
| Texto | Tinta `#111111`, secundario `#4D3F49` | Claro `#F7F3EE`, secundario `#A9A4A0` |
| Acento | El tinte de la temática en pegatinas y puntos | Lila `#B9A6FF` |
| Titulares | Grotesca en minúscula («rutas») o mayúsculas condensadas (nombre de la ciudad, de la ruta) | Mayúsculas condensadas |

## 4. Color

| Token | Hex | Uso |
|---|---|---|
| `rosa` | `#FBE1EE` | Fondo de las pestañas en claro (más suave desde el 18 de diciembre de 2026; antes `#F6C6E7`) |
| `boton` | `#D3C7FF` | Botones principales y lo elegido en claro: lila pastel |
| `papel` | `#FFFFFF` | Tarjetas |
| `tinta` | `#111111` | Texto, bordes de 1,5 px y botones principales |
| `tintaSuave` | `#4D3F49` | Texto secundario |
| `rojo` | `#D13A40` | Error y tinta de los sellos del pasaporte |

Tintes de temática (siempre con texto en tinta encima):

| Temática | Tinte | Dibujo |
|---|---|---|
| Misterio | Lila `#B9A6FF` | Arcos concéntricos sobre negro, con estrellas |
| Capas | Amarillo `#FFDA47` | Franjas de estratos |
| Amor y palabra | Coral `#FF7D5E` | Dos círculos superpuestos |
| Oficios y sabores | Lima `#CFF25B` | Damero de puntos |
| De temporada | Celeste `#8FD6FF` | Sol de rayos |
| En familia | Menta `#8FE3B8` | Zigzags |

Contraste calculado con la fórmula de WCAG 2.2 (no medido en pantalla): tinta sobre rosa 15,4:1; secundario sobre rosa 8,1:1; tinta sobre cualquier tinte, más de 8,9:1; claro sobre negro 17,5:1; secundario del recorrido 7,8:1; lila sobre negro 9,2:1; rojo sobre blanco 4,8:1. Los nombres de las próximas ciudades van en tinta al 50 % (3,2:1), solo en titulares grandes.

### 4.1. Modo oscuro

Explorar, Lugares, Mis rutas, Pasaporte, Ajustes, las fichas y el creador de rutas tienen una versión oscura. Se elige en *Ajustes (la rueda de cada pestaña) → Apariencia*: **según el móvil** (por defecto), **siempre claro** o **siempre oscuro**. La elección se guarda en el móvil y se aplica al momento. Al abrir la app con el móvil en oscuro, el fondo de arranque ya es ciruela. El recorrido no cambia: sigue siendo negro con puntos en los dos modos, para que se note la entrada en la historia.

| Token | Claro | Oscuro | Uso |
|---|---|---|---|
| Fondo | `rosa` `#FBE1EE` | `ciruela` `#1A1218` | Fondo de las pestañas |
| Tarjetas | `papel` `#FFFFFF` | `ciruelaPapel` `#2A1F28` | Tarjetas, barra inferior, píldoras sin elegir |
| Texto y bordes | `tinta` `#111111` | `tintaClara` `#F8EEF4` | Texto, iconos y bordes de 1,5 px |
| Secundario | `tintaSuave` `#4D3F49` | `tintaClaraSuave` `#D2BFCB` | Texto secundario |
| Elegido y botón principal | `boton` `#D3C7FF` (lila pastel) con borde de tinta de 1,5 px y texto en tinta | `rosaVivo` `#F6C6E7` con texto en tinta | Botones, pestaña y píldora elegidas, «Crear mi ruta» |
| Error | `rojo` `#D13A40` | `rojoClaro` `#FF8F87` | Errores |

En claro no hay botones negros (decidido el 14 de diciembre de 2026): lo elegido y los botones principales son lila con texto en tinta y borde de tinta. Desde el 18 de diciembre de 2026, el fondo es un rosa más pastel y el lila de los botones también (texto en tinta 12,0:1), y las tarjetas grandes con el color de una temática, como «Casi lo tienes», usan ese color aclarado (`AppColors.soft`). El lila pastel solo contrasta 1,6:1 con el blanco y 1,3:1 con el rosa; el borde de tinta (18,9:1 sobre blanco) marca el contorno. «Continuar donde lo dejaste» es una tarjeta blanca en claro y negra con puntos en oscuro. Siguen en tinta el texto, los iconos, los números de las paradas y la marca de las opciones elegidas.

No cambian, porque son objetos de color encima del fondo: las pegatinas (tinte o blanco, con borde y texto en tinta), los dibujos de las temáticas, el contorno de las portadas y los sellos del pasaporte, que siguen en papel blanco con su nombre en tinta.

Contraste en oscuro, con la misma fórmula: texto sobre el fondo 16,2:1 y sobre las tarjetas 14,0:1; secundario 10,5:1 y 9,1:1; tinta sobre el rosa de los botones 12,7:1; error sobre el fondo 8,3:1; próximas ciudades al 50 %, 4,8:1. Una prueba comprueba los mínimos.

Las formas de las ilustraciones son tres: **squircle** (superelipse), **flor** (borde festoneado) y **guijarro** (orgánica). Cada ruta tiene siempre la misma forma, calculada a partir de su identificador (`coverShapeOf`), así que se ve igual en Explorar, Mis rutas y la ficha. En el recorrido cada parada sigue cambiando de forma.

## 5. Tipografía

Las tres familias tienen licencia SIL Open Font License y van **dentro de la app** (sin descargas). Son instancias estáticas de las fuentes variables publicadas en Fontsource.

| Uso | Familia | Pesos |
|---|---|---|
| Titulares en mayúsculas | Archivo ExtraCondensed | 700 y 900 |
| Texto, interfaz y titulares en minúscula | Archivo | 400, 600 y 800 |
| Etiquetas y datos («4 PARADAS · A PIE») | Space Mono | 400 y 700 |

Las etiquetas monoespaciadas miden **12 px como mínimo** (`monoLabel`). La barra de pestañas limita el aumento de su texto a 1,3 veces y encoge la palabra si no cabe, para que nunca se corte; el resto de pantallas crece con el texto del sistema. Una prueba abre las cuatro pestañas con el texto al 200 % y comprueba que nada se desborda; las capturas de texto grande usan el 160 % (en el ordenador de pruebas, no en un móvil).

Pendiente para la Fase 1: probar la legibilidad al sol.

## 6. Sellos editoriales (componente de marca)

Cada contenido muestra su naturaleza ([editorial-guidelines.md](../content/editorial-guidelines.md#2-clasificación-editorial-obligatoria)) con un **sello** que combina forma, icono y palabra, nunca solo color:

| Naturaleza | Sello (propuesta de forma) |
|---|---|
| Hecho documentado | Sello circular con un documento |
| Leyenda o tradición | Sello ondulado con una llama de vela |
| Interpretación histórica | Sello hexagonal con una lupa |
| Recreación narrativa | Sello con una máscara de teatro |
| Ficción | Sello con una pluma |

Para las reconstrucciones 3D y AR hay un sello paralelo con el **nivel de evidencia** (documentada, evidencia parcial, hipotética, artística).

## 7. Componentes clave (inventario para la Fase 1)

1. Tarjeta de experiencia (en ambos registros). Hechas: tarjeta de ruta comparable (`RouteCard`) y ficha de ruta. Ver [Componentes de navegación y listas](#componentes-de-navegación-y-listas).
2. Sello editorial y sello de nivel de evidencia.
3. Reproductor: mini, completo y pantalla bloqueada.
4. Panel de próximo destino (flecha, distancia, tiempo).
5. Mapa: estilo editorial, estilo nocturno y marcadores propios. Hecho en la 0.15.0: `StreetMapView` (ver la tabla de abajo).
6. Indicador de mirada («mira hacia arriba a tu izquierda»), con brújula cuando sea fiable.
7. Comparador pasado/presente (deslizador o fundido).
8. Tarjeta de reto con pistas escalonadas y alternativa.
9. Pasaporte y sellos.
11. Hechos en la versión 0.3.0: pegatina (`Sticker`), pegatina de estado, marca de verificación de un lugar (`CheckBadge`), barra de pestañas redonda (`PopNavBar`), fondo de puntos (`DotGrid`) e ilustración de temática (`TopicArt`), en [`pop.dart`](../../app/lib/core/ui/pop.dart). La píldora con contador pasó a `PopPill` en la 0.10.0.
10. Avisos de seguridad (calor, cruce, noche, batería).

### Componentes de navegación y listas

Añadidos en la 0.10.0 para la Fase A de UX. Todos usan los colores del tema (funcionan en claro y en oscuro) y tienen como mínimo 48 px de alto para tocarlos.

| Componente | Archivo | Uso |
|---|---|---|
| `PopNavBar` + `PopNavItem` | [`pop.dart`](../../app/lib/core/ui/pop.dart) | Barra flotante de 4 pestañas con la palabra siempre visible; la elegida va rellena (lila con borde de tinta, o rosa en oscuro) y con el icono lleno, las demás con el icono de contorno. |
| `PopPill` y `PillRow` | [`controls.dart`](../../app/lib/core/ui/controls.dart) | Píldora de filtro o de opción, con marca ✓ al elegirla, contador y punto de color opcionales. Sustituye a los chips de Material en Explorar, Lugares, Mis rutas y el creador. |
| `PopSearchField` | `controls.dart` | Buscador en forma de píldora con botón para borrar. |
| `PopProgress` | `controls.dart` | Barra de progreso «x de y» con valor para el lector de pantalla. |
| `FoldSection` | `controls.dart` | Tarjeta plegable (Lugares) que anuncia si está abierta o cerrada. |
| `SettingsButton` | [`settings_page.dart`](../../app/lib/features/settings/settings_page.dart) | Rueda redonda con borde que abre Ajustes, arriba a la derecha de las cuatro pestañas. |
| `RouteSealArt` | [`route_seal.dart`](../../app/lib/core/ui/route_seal.dart) | Sello de ruta: escarapela del color de la temática con cintas y el dibujo de la temática. Sin completar, en hueco (contorno discontinuo del color apagado de su temática) con un arco que se llena con las paradas escuchadas. Distinto a propósito de los sellos de parada, que son tinta sobre papel. |
| `LevelEmblem` | `route_seal.dart` | Emblema octogonal de un nivel, con su icono, su color y tantos puntos como nivel; en hueco si aún no se ha alcanzado. |
| `CromoCard` | [`cromo.dart`](../../app/lib/core/ui/cromo.dart) | Cromo del álbum (proporción 5:7): borde blanco, número, ilustración (o trama y motivo del sello si aún no tiene) y una etiqueta lila con el nombre. Tres estados: hueco discontinuo y translúcido con estrella y número, a lápiz (en gris con rayado, etiqueta blanca) y en color, con su acabado. Se inclina un poco según su número, como pegado a mano. `NewBadge` es la etiqueta coral «Nuevo». |
| `FinishPainter`, `FinishLight`, `FrameSparkle` | [`finish.dart`](../../app/lib/core/ui/finish.dart) | Acabado de cromos y pegatinas en color, dibujado encima de la ilustración: brillo (casi todos), plateado, dorado, holográfico y purpurina. La luz se mueve un poco al inclinar el móvil y se queda quieta con «quitar animaciones». `FrameSparkle` pone los destellos de la purpurina en el borde, siga la forma que siga. Solo en el álbum (ver §11). |
| `StickerArt`, `AlbumCover` | `cromo.dart`, [`album_view.dart`](../../app/lib/features/passport/album_view.dart) | Pegatina (ninguna cuadrada) y portada del álbum en papel crema, con sol, nombre subrayado y collage de fotos reales recortadas. Papel, tinta, lila y sol tienen sus propios colores (`AlbumColors`), iguales en claro y en oscuro: el álbum es un objeto. |
| `DieCutSticker`, `StickerBorder`, `stickerPath` | [`sticker_shape.dart`](../../app/lib/core/ui/sticker_shape.dart) | Con ilustración, la pegatina va troquelada por la silueta del dibujo: borde blanco (o de lámina, si es de plata, oro u holográfica) y sombra que siguen su contorno. Sin ella, una forma según lo que es: escarapela, estrella, escudo, arco, corazón, mancha o círculo. Sin conseguir, la silueta o la forma en hueco. |
| `PageScene`, `WavyEdge`, `Tape`, `Burst`, `Swash` | [`album_scene.dart`](../../app/lib/core/ui/album_scene.dart) | Fondo de cada página del álbum, dibujado según la temática y distinto en cada ruta (noche y tejados, estratos, cartas, azulejos, guirnaldas, mapa del tesoro); la onda lila del pie, la cinta adhesiva, los trazos a mano y el subrayado de rotulador. Los tejados son genéricos, de ninguna ciudad. |
| `EmptyNote` | `controls.dart` | Estado vacío con icono, título, explicación y una acción. |
| `CityPill` | `controls.dart` | Ciudad elegida y botón para cambiarla. |
| `TopicDot` y `SectionLabel` | `controls.dart` | Punto con el tinte de la temática y título de sección en mono. |
| `StreetMapView` y `MapPalette` | [`street_map.dart`](../../app/lib/core/ui/street_map.dart) | Mapa de la ruta dibujado en el móvil. En claro: tierra rosa pálido, edificios rosa, parques verde menta, río celeste, calles blancas con borde, la ruta en lila con borde de tinta y las paradas numeradas en lila. En oscuro, lo mismo sobre negro. Traza el camino al abrirse (sin animación con «quitar animaciones»), con zoom de dos dedos, pantalla completa, volver a centrar, escala y «© OpenStreetMap». |
| `CityHero` | [`explore_hero.dart`](../../app/lib/features/explore/explore_hero.dart) | Cabecera de Explorar: tres fotos reales de rutas de la ciudad, una por temática, recortadas en formas orgánicas con el borde de su color, y el nombre de la ciudad en mayúsculas condensadas. |
| `TopicStrip` | `explore_hero.dart` | Filtro por temática en tarjetas desplazables: foto de una ruta de esa temática (o su dibujo), nombre y «N RUTAS»; la elegida, rellena y con ✓. «Todas» lleva el total en una flor lila. |
| `RouteCard` y `RouteFactsLine` | [`route_card.dart`](../../app/lib/core/ui/route_card.dart) | Tarjeta de ruta comparable: temática y ciudad, título, frase, duración total, paradas, lugar de salida, progreso y botón de guardar. |

## 8. Sonido y háptica como parte del sistema

- **Earcons de marca** (sonidos breves reconocibles): aproximación, llegada, pista, logro y error. Son la interfaz principal con la pantalla apagada.
- Patrones de vibración distintos para «llegando» y «has llegado».
- Normalización de volumen para que voz, música y ambiente no obliguen a tocar el volumen.

## 9. Movimiento

Pocas animaciones, cortas, que suenan una vez y se quedan quietas; ninguna se repite sin fin. Cada una cuenta algo de la experiencia, no adorna (desde la 0.12.0, en [`motion.dart`](../../app/lib/core/ui/motion.dart)):

| Gesto | Qué transmite | Dónde |
|---|---|---|
| **Estampar** (`StampIn`): el sello cae girado, aprieta con un rebote pequeño y deja un cerco de tinta | Lo vivido se queda, como en un pasaporte de verdad | Sellos al terminar el recorrido, uno tras otro, y después el sello de ruta y el nivel nuevo si se consiguen; emblema del nivel al abrir el pasaporte; sello grande del pasaporte; nombre de la app en la portada de la intro y todo lo que aparece en sus escenas |
| **Avisar** (`PulseRings`): tres ondas que salen del punto y se apagan | El lugar llama con calma, sin insistir | «Ya estás cerca» al llegar a una parada |
| **Trazar**: el camino se dibuja de la primera parada a la última y cada parada aparece cuando llega el trazo | El paseo, a ritmo de caminar | Plano de «Ver la ruta» (el pequeño de la ficha sale ya dibujado) |
| **Aparecer** (`RiseIn`) y fundido | Calma, sin sobresaltos | Duraciones de la intro; paso de la intro a la app |

- **Duraciones:** 220 ms para cambios pequeños, 560 ms para estampar, 1,5 s para trazar y 1,4 s por latido de onda. Curvas: `easeOutBack` al estampar y `easeInOutCubic` al trazar.
- **Quitar animaciones:** con la opción del móvil activada, todo aparece ya en su estado final y no hay nada en movimiento (`Motion.reduced`).
- **Al ritmo de otro reloj:** `StampFrame`, `RiseFrame` y `PulseFrame` dibujan un fotograma de estampar, aparecer y avisar a partir de un avance de 0 a 1. `StampIn`, `RiseIn` y `PulseRings` los usan con su propio reloj; la intro, con el del audio.
- **Intro de la primera vez** (`features/welcome`): un minuto narrado (voz, ambiente, música y efectos), en oscuro como el modo recorrido o, con la app en claro, en rosa, papel y tinta, con el lila más oscuro en los trazos finos. La pantalla lee en cada fotograma dónde va el audio y cada cosa aparece cuando el narrador la nombra: las historias de una calle salen a lo largo de su camino; un punto camina hasta la parada, que avisa con ondas; «escenas, voces, sonido» se pegan alrededor de unos auriculares que laten; cuatro temáticas del catálogo caen como capas y un camino elige una; los tres sellos de veracidad se estampan con el sonido de un sello; se tachan los horarios y los grupos y aparecen las duraciones; y al final se pegan tres cromos del álbum (uno llega a lápiz y se pone en color, «en color, allí»; los otros dos, con acabado) y una pegatina troquelada, sin nombrar ninguna ciudad. Poco texto: dos o tres palabras grandes y una línea corta por escena; lo que dice la voz va en subtítulos, que se ponen solos al verla sin sonido. Sin audio, la intro lleva el tiempo ella misma. Todo con piezas de la app (manchas, sellos, pegatinas, retícula de puntos); las únicas imágenes generadas son las ilustraciones de Flow de esos cromos y esa pegatina, las mismas del álbum.

## 10. Accesibilidad (principios; el detalle irá en `accessibility.md`, Fase 1)

- WCAG 2.2 nivel AA como mínimo; tamaño de texto dinámico sin romper la composición.
- Compatible con TalkBack y VoiceOver en todas las pantallas.
- **Transcripción** de todos los audios (personas sordas y calles ruidosas).
- **Descripción verbal** como alternativa a cada tarea visual.
- **Modo sol:** contraste reforzado para exteriores, muy relevante en Córdoba.
- Respeto a «reducir movimiento»; información nunca transmitida solo por color.
- Uso con una mano: controles principales en la mitad inferior.

## 11. Qué evitar

- Todo oscuro «porque es inmersivo».
- Sepia, pergaminos, papiros y fuentes «antiguas» de disfraz.
- Degradados dorados, brillos y cristal esmerilado decorativo. La excepción es el álbum: los acabados de cromos y pegatinas imitan los de los cromos de papel, y solo están ahí.
- Fotografía de banco de imágenes turística y genérica.
- Iconos de emoji y estética de plantilla.
- Imágenes generadas por IA presentadas como históricas.
