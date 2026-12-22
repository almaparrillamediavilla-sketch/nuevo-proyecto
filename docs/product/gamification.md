# Gamificación: el pasaporte como colección

> Estado: investigación y diseño aplicados en la app 0.14.0 · 17 de diciembre de 2026

El encargo: un pasaporte que motive a completar rutas, una colección que a una persona adulta le parezca que vale la pena llenar, quizá con niveles, y pensada para un público familiar o general. Aquí está lo que dice la investigación publicada, lo que hacen las colecciones de sellos que ya funcionan fuera de las apps y cómo se aplica en Andamira. La [visión](vision.md#5-lo-que-el-producto-no-es) ya decía que la gamificación es una capa opcional: nada de esto bloquea una ruta ni cambia lo que se cuenta.

## 1. Lo que dice la investigación

### Que funciona, con matices

- **Revisiones de estudios empíricos.** La primera revisión de estudios con datos encontró que la gamificación suele tener efectos positivos, con tres salvedades: el contexto, cómo son las personas que la usan y el efecto de la novedad, que se gasta ([Hamari, Koivisto y Sarsa, 2014](https://ieeexplore.ieee.org/abstract/document/6758978)). La revisión ampliada de 2019 analiza 273 estudios empíricos ([Koivisto y Hamari, 2019](https://webpages.tuni.fi/gamification/2019/06/24/the-rise-of-motivational-information-systems-a-review-of-gamification-research/)).
- **Insignias.** En un experimento de campo de un año en un mercado de intercambio, quienes tenían insignias publicaron, comerciaron y comentaron más que quienes no las tenían ([Hamari, 2017](https://research.utu.fi/converis/portal/detail/Publication/27336812?lang=en_US)). En un estudio anterior en el mismo servicio, el aumento solo se vio en quienes miraban sus insignias. **Consecuencia:** la colección tiene que verse nada más entrar al pasaporte, no esconderse.
- **Metaanálisis en aprendizaje.** Efectos pequeños y positivos en lo cognitivo, en la motivación y en la conducta. Para la conducta, ayudan dos cosas: una ficción de juego (un relato que da sentido a los puntos) y combinar competición con colaboración ([Sailer y Homner, 2020](https://link.springer.com/article/10.1007/s10648-019-09498-w)). Los propios autores avisan de que la muestra es pequeña.

### Por qué engancha completar una tarjeta de sellos

- **Progreso dotado.** En un lavado de coches se dieron 300 tarjetas de fidelidad: unas pedían 8 sellos y otras 10 con 2 ya puestos, así que había que hacer lo mismo. Completaron la tarjeta el 34 % de quienes tenían la de 10 con 2 sellos y el 19 % de quienes empezaban de cero ([Nunes y Drèze, 2006](https://msbfile03.usc.edu/digitalmeasures/jnunes/intellcont/Endowed%20Progress%20Effect-1.pdf)). El efecto depende de cómo se presente: con compras, el adelanto necesita un motivo. **Consecuencia:** enseñar siempre los huecos que faltan junto a los sellos que ya se tienen, para que se vea lo andado. No se regalan sellos falsos: cada uno es una parada escuchada.
- **Gradiente de meta.** En una cafetería con tarjeta de «diez cafés, uno gratis», la clientela compraba más a menudo cuanto más cerca estaba del premio: un 20 % menos de tiempo entre compras del primer sello al último ([Kivetz, Urminsky y Zheng, 2006](https://business.columbia.edu/faculty/research/goal-gradient-hypothesis-resurrected-purchase-acceleration-illusionary-goal)). **Consecuencia:** el pasaporte señala lo que está más cerca de completarse («te falta 1 sello para el sello de la ruta»).
- **Las necesidades que cubre un buen juego.** Según la teoría de la autodeterminación, los juegos atraen sobre todo cuando dan sensación de **competencia** (mejorar), **autonomía** (elegir) y **relación** con otras personas ([Ryan, Rigby y Przybylski, 2006](https://link.springer.com/content/pdf/10.1007%2Fs11031-006-9051-8.pdf)). **Consecuencia:** niveles que suben con lo vivido (competencia), varias colecciones para que cada cual elija qué completar (autonomía) y nada que enfrente a unas personas con otras (relación).

### Lo que conviene evitar

- **Premios materiales.** Un metaanálisis de 128 experimentos encontró que los premios tangibles que se esperan reducen las ganas de hacer algo por el gusto de hacerlo ([Deci, Koestner y Ryan, 1999](https://pubmed.ncbi.nlm.nih.gov/10589297/)). Es una conclusión discutida, pero apunta a lo mismo que el resto: el sello vale como recuerdo y como prueba de lo vivido, no como moneda. **Nada de descuentos ni premios.**
- **Clasificaciones.** Los puestos bajos de una tabla desmotivan a muchas personas, sobre todo a las poco competitivas ([revisión en Internet Research, 2022](https://www.emerald.com/insight/content/doi/10.1108/INTR-12-2021-0897/full/html)). En un producto familiar y de paseo, **sin rankings**.
- **Presión.** El código de diseño para menores del regulador británico pide no usar «empujones» que exploten sesgos y sí los que favorecen el bienestar, como tomarse descansos ([ICO, norma 13](https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/childrens-information/childrens-code-guidance-and-resources/age-appropriate-design-a-code-of-practice-for-online-services/13-nudge-techniques/)). Una racha que se pierde por no salir un día casa mal con eso (es deducción nuestra, el código no habla de rachas). **Sin rachas, sin cuentas atrás, sin avisos que insistan y sin perder sellos.**

### Público familiar

- Las familias que jugaban juntas a Pokémon GO contaron más ejercicio, más tiempo al aire libre y más ratos en común; también, que el juego enganchaba y que pedían jugar a todas horas ([Universidad de Washington, CHI 2017](https://www.washington.edu/news/2017/03/28/parents-who-play-pokemon-go-with-kids-it-wasnt-really-about-the-pokemon/)). Con pulseras de actividad, quienes empezaron a jugar dieron unos 1.473 pasos más al día, más de un 25 %, y el juego llegó a gente poco activa ([Althoff, White y Horvitz, 2016](https://pmc.ncbi.nlm.nih.gov/articles/PMC5174727)). Son efectos a corto plazo y en buena parte autodeclarados.
- **Consecuencia:** un pasaporte por móvil, que se llena en compañía; las rutas «En familia» cuentan como cualquier otra y entran en la colección de temáticas.

## 2. Colecciones de sellos que ya funcionan

- **Pasaporte de los parques nacionales de Estados Unidos (desde 1986).** Cada parque tiene su sello de goma con el nombre y la fecha de la visita; es gratis y la gente adulta lo colecciona durante años ([Passport To Your National Parks](https://en.wikipedia.org/wiki/Passport_to_Your_National_Parks)).
- **Sellos de estación en Japón (desde 1931).** Casi todas las estaciones con personal tienen el suyo, gratis; las compañías organizan «rallies» temáticos con cuadernillo, y hay uno de los 100 castillos famosos desde 2007 ([Eki stamp](https://en.wikipedia.org/wiki/Eki_stamp), [Stamp rally](https://en.wikipedia.org/wiki/Stamp_rally)).
- **Credencial del peregrino.** Dos sellos al día en los últimos 100 km a pie dan derecho a la Compostela ([Oficina del Peregrino](https://oficinadelperegrino.com/en/?p=292)).
- **Local Guides de Google Maps.** Diez niveles con umbrales que crecen (15, 75, 250, 500… puntos) y una insignia distinta para cada nivel a partir del cuarto ([ayuda de Google](https://support.google.com/maps/answer/6225851?hl=en)).

Lo que tienen en común las tres primeras, que son de adultos: **el sello prueba que estuviste allí**, lleva el lugar y la fecha, cada uno es distinto y completar un conjunto (un parque, una línea, un camino) tiene nombre propio. No hay premio aparte del propio sello.

## 3. Cómo se aplica en Andamira

| Pieza | Qué es | Por qué |
|---|---|---|
| **Cromos** | Uno por parada escuchada entera (68 en Córdoba), pegado en la página de su ruta del álbum. En color si se escuchó allí; a lápiz si se escuchó desde otro sitio, y se pone en color al escucharla en la parada | La prueba de haber estado, como en los pasaportes reales, sin castigar a quien escucha desde casa |
| **Sellos de ruta** | Uno por ruta completa (todas sus paradas no opcionales), más grande, con el color de la temática; los que faltan se ven en hueco, con el color apagado de su temática y un arco con su avance | Un conjunto con nombre propio que completar; los huecos y el avance aprovechan el progreso dotado y el gradiente de meta |
| **Pegatinas** | Una por cada sitio por el que pasan varias rutas, al juntar todos sus cromos (13 en Córdoba); una por temática en cuanto se completa una ruta de ella (seis) y una por nivel alcanzado (cinco) | Autonomía y variedad: invita a probar algo distinto sin obligar a hacerlo todo, y a volver a un sitio por otra historia |
| **Niveles** | Seis por ciudad, según la parte de sus paradas no opcionales escuchadas: Oyente (ninguna), Paseante (la primera), Caminante (10 %), Cronista (25 %), Guía (50 %) y Leyenda (todas sus rutas con sello). Lo que pide cada nivel se recalcula cuando la ciudad gana rutas, y el nivel alcanzado se guarda y no baja nunca. Nombres que no cambian con el género | Competencia que se nota pronto (el primer sello ya sube de nivel) y metas lejanas para quien quiera más. Reglas a la vista, sin sorpresas, y sin perder lo conseguido |
| **«Casi lo tienes»** | Lo más cercano a completarse: el siguiente sello y cuántos faltan para el sello de la ruta | Gradiente de meta |
| **Celebración al acabar** | Al terminar una ruta, si se completa o se sube de nivel, se estampa en la pantalla final | El momento en que se consigue es cuando más se disfruta |

**Lo que no se hace:** rankings, rachas, cuentas atrás, avisos para volver, premios o descuentos, sobres o repetidos, sellos regalados y perder lo conseguido. Todo se guarda solo en el móvil.

### Álbum de cromos

Desde la 0.17.0, el pasaporte de cada ciudad es un álbum que se hojea: la portada, una página por ruta y una de pegatinas al final. Cada página tiene los cromos de sus paradas, numerados en todo el álbum, con hueco para los que faltan, y el sello de la ruta, que se estampa al completarla. Un cromo abierto dice cuándo se consiguió y, si está a lápiz, cómo ponerlo en color.

- **En color o a lápiz.** Un cromo es en color si, mientras sonaba la parada, el GPS la detectó al llegar o dio una lectura dentro de su radio de llegada con un error de 50 m o menos. «Ya estoy aquí» no basta: solo cuenta lo que dice el GPS. Si no, el cromo es a lápiz, y se pone en color cuando se escucha allí. Se guardan el id de la parada y la fecha, nunca la posición ([geolocalización](../architecture/geolocation.md)).
- **Las ilustraciones** son de Google Flow: un objeto, un personaje o una escena de lo que cuenta cada parada, con el prompt de cada cromo y pegatina en un archivo por ciudad ([Córdoba](../content/album-prompts-cordoba.md), [Granada](../content/album-prompts-granada.md)) y las reglas en la [guía del álbum](../content/album-guide.md). Mientras una parada no tiene la suya, el cromo lleva el dibujo de su sello. Se avisa en cada cromo de que no es una imagen histórica.
- **El papel, la portada y los huecos** los dibuja la app: el álbum parece un objeto en papel en modo claro y en oscuro.
- **Un sitio, varias historias (0.18.0).** Cuando un sitio sale en varias rutas (la Torre de la Malmuerta, en tres), cada ruta cuenta allí otra historia y cada una es un cromo distinto. Sus cromos llevan una marca con el número de rutas; al abrir uno, salen sus otras historias y se salta a ellas. Juntar todos los de un sitio da su pegatina de sitio. Los cromos dibujan lo propio de cada historia, no la postal del sitio, para que no salgan siempre los esperados ([guía](../content/album-guide.md#5-un-sitio-varias-historias)).
- **Lo nuevo, marcado (0.18.0).** Un cromo conseguido o puesto en color y una pegatina ganada desde la última vez que se miró llevan «Nuevo»; el álbum en la estantería dice cuántos hay, la pestaña Pasaporte lleva un punto y la portada tiene «Novedades», con un acceso a cada página. Deja de ser nuevo al cerrar el álbum después de ver su página. Lo visto se guarda en el móvil (`passport.seen`: id y estado); al actualizar, todo lo que ya había se da por visto.
- **Estantería de álbumes (0.18.0).** Pasaporte enseña solo los álbumes, uno por ciudad, sin desplegar sus páginas: cuando lleguen ciudades, sus álbumes aparecerán ahí.
- **Acabados (0.19.0).** Un cromo en color tiene su acabado: con brillo casi todos, y plateado, dorado, holográfico o con purpurina según lo que cuenta su historia, no por suerte: oro para tesoros, coronas, premios y luces; plata para la plata de los plateros, el agua y la noche; holográfico para leyendas y lo que solo cuentan los textos; purpurina para fiestas y flores. Lo dice `album.json`. A lápiz no se ve, pero el cromo avisa de cuál tendrá. Las pegatinas de sitio son holográficas, las de temática llevan purpurina y las de los dos niveles más altos son de plata y de oro. En grande, el reflejo cruza una vez y luego sigue al dedo.
- **Pegatinas que no son cuadradas (0.19.0).** Con su ilustración, una pegatina va troquelada por la silueta del dibujo, con borde blanco (o de lámina) y sombra. Sin ella, tiene forma de escarapela, estrella, escudo, arco, corazón, mancha o círculo, según lo que es. `album.json` puede elegir otra.

**En el código:** las reglas están en [`collection.dart`](../../app/lib/core/collection.dart) y el álbum en [`album.dart`](../../app/lib/core/album.dart) (las páginas en [`album_view.dart`](../../app/lib/features/passport/album_view.dart) y los cromos en [`cromo.dart`](../../app/lib/core/ui/cromo.dart)). Se calculan con los sellos de parada que ya se guardaban, los cromos en color y el nivel más alto de cada ciudad, que se guarda para que no baje; el dibujo del sello de ruta y de los niveles, en [`route_seal.dart`](../../app/lib/core/ui/route_seal.dart). Las pruebas están en `collection_test.dart`, `album_test.dart`, `tour_controller_test.dart` y `fase_a_screens_test.dart`.

**Con más ciudades y más rutas:** cada ciudad tiene su álbum, sus sellos de ruta y sus seis niveles, que no dependen de las demás: empezar una ciudad nueva no exige volver a la primera. Los niveles se miden en porcentaje de las paradas de esa ciudad, así que valen igual para una ciudad con 5 rutas que con 40. Cuando llegan rutas nuevas sube lo que pide cada nivel, pero el nivel ya alcanzado está guardado en el móvil y no baja; a quien era Leyenda se le indica cuántas rutas nuevas le quedan sin sello. Al actualizar desde la 0.14, se conserva el nivel que daban las reglas antiguas. Las temáticas sí se cuentan con rutas de cualquier ciudad.

## 4. Lo que falta

- **Probarlo con personas.** Nada de esto se ha probado con público. La app no mide uso, así que la prueba de contenido es la ocasión: ¿se entiende qué falta?, ¿apetece completar?, ¿a alguien le agobia?
- **Ideas para después, sin decidir:** compartir una imagen del pasaporte; un sello físico en algún lugar colaborador; rutas de temporada con su propio sello, que se pueden hacer cualquier día.
