# Guía del álbum: cromos, pegatinas y fondos

Cómo se ilustran los cromos, las pegatinas y los fondos de página del álbum del Pasaporte, y cómo entran en la app. Cómo se consiguen está en [gamificación](../product/gamification.md#álbum-de-cromos).

El álbum sigue el estilo de la referencia elegida en diciembre de 2026: papel crema, lila, cromos con borde blanco y una etiqueta lila con el nombre, huecos con estrella y número, una onda lila al pie y cada página con su propio fondo. Todo eso lo dibuja la app, igual que el acabado de cada cromo, el troquel de las pegatinas y una escena de fondo para cada página según su temática. Aquí solo se hacen las ilustraciones.

Se hacen con Google Flow en el ordenador. **El prompt de cada una, listo para copiar y pegar, está en un archivo por ciudad**: [Córdoba](album-prompts-cordoba.md), con 68 cromos, 24 pegatinas y un fondo, y [Granada](album-prompts-granada.md), con 20 cromos, una pegatina y un fondo. Salen de `tools/album/ciudades/<ciudad>.json`, donde está qué dibuja cada cromo, pegatina de sitio y fondo de esa ciudad, y de [`tools/album/prompts.json`](../../tools/album/prompts.json), con lo común a todas (el estilo, las reglas y las pegatinas de temática y de nivel), con `python3 tools/album/prompts.py --ciudad <ciudad>` (sin `--ciudad`, Córdoba). Mientras un cromo no tiene la suya, la app lo dibuja con el motivo de su sello; mientras una página no tiene fondo hecho, lleva su escena dibujada. El álbum funciona sin ninguna. Las primeras, los cinco cromos de la Torre de la Malmuerta y su pegatina, entraron el 18 de diciembre de 2026, y ese mismo día 24 cromos más de nueve rutas; en los prompts van marcadas las que ya están en la app.

## 1. Qué se dibuja y qué no

- **Objetos, personajes o escenas, no símbolos.** Cada cromo es una ilustración de algo que cuenta su parada: un objeto (la hucha de las multas de la Malmuerta), un personaje (el sereno con su farol de la calle Osario) o una escena (las barcas por la calle Lineros en la riada). Nada de iconos.
- **Lo característico de la historia, no la postal.** Un cromo enseña lo que cuenta esa parada en esa ruta, no la imagen que todo el mundo espera del monumento. La Torre de la Malmuerta es una pista de un juego en «Misión Malmuerta», un crimen que la ciudad no olvidó y convirtió en coplas en «Crónica negra» y una leyenda contra unos documentos en «Lo que se cuenta y lo que se sabe»: tres cromos distintos (§5). Así no se sabe qué cromo va a salir hasta que se escucha la parada.
- **Las fotos reales ya están en el álbum:** en la portada y en la polaroid de cada página, con su crédito. Los cromos son ilustración: ni fotos ni imitaciones de foto.
- **Un cromo es una parada, y se dibuja solo con lo que cuenta su guion.** Si el guion no lo dice, no sale: ni escudos, ni banderas, ni gente que no esté en él, ni fechas.
- **Lo que es leyenda se dibuja como leyenda:** con línea clara, transparente o de sueño, que no parezca que pasó. Lo documentado se dibuja normal. Es la misma regla que el sonido ([normas, §8.3](editorial-guidelines.md)).
- **Personajes, sí; retratos, no.** Los personajes son de ilustración, con rasgos sencillos. Las personas reales (Séneca, Averroes, Góngora, una reina) no se retratan: se cuentan con sus cosas (un rollo, una montera, unos naipes) o salen pequeñas, de espaldas o en silueta. Nunca una cara que parezca la de verdad.
- **Con respeto.** Las imágenes de devoción (el Cristo de los Faroles, la imagen de una leyenda) no se dibujan: se dibuja lo que las rodea (los faroles, el pozo). Los temas sensibles (crímenes, la Inquisición) van sin violencia, sin sangre y sin armas: se cuenta lo de después ([normas, §7.5](editorial-guidelines.md)).
- **Nada que asuste de verdad.** Los fantasmas y esqueletos de las leyendas son de cuento, más graciosos que terroríficos. En las rutas En familia, nada que dé miedo.
- **Sin texto en la imagen:** ni letras, ni números, ni rótulos. La app pone el número y el nombre. Una lápida, una cartela o unos versos bordados se dibujan sin letras que se lean.
- **No son imágenes históricas.** La app lo dice en cada cromo: «Ilustración hecha con Google Flow: no es una imagen histórica».
- **Una sola imagen por cromo.** La versión a lápiz (escuchado desde otro sitio) la hace la app: la pasa a gris y le pone rayado.

### Acabados

La app pinta encima de cada cromo en color su acabado: **con brillo** (casi todos), **plateado**, **dorado**, **holográfico** o **con purpurina**. Va con lo que dibuja, no con la suerte:

- **Oro:** tesoros, coronas y reyes, premios, las luces de los faroles.
- **Plata:** la plata de los plateros, el agua y el río, la noche y la luna.
- **Holográfico:** leyendas, apariciones y lo que solo cuentan los textos.
- **Purpurina:** fiestas y flores.
- **Brillo:** el resto.

Se apunta en `album.json` (§9), y los prompts lo dicen junto a cada cromo. Las pegatinas de sitio son holográficas; las de temática, con purpurina; las de los dos niveles más altos, de plata y de oro. **La imagen de Flow va sin brillos, sin oro y sin marcos:** el acabado lo pone la app, y uno pintado se pisaría con el suyo.

## 2. Formato

| Pieza | En Flow | En la app |
|---|---|---|
| Cromo | Vertical | Se recorta a 5:7 (600 × 840 px, WebP). El motivo, centrado y grande; el quinto de abajo, tranquilo: ahí va la etiqueta lila con el nombre. |
| Pegatina | Cuadrada, sobre un fondo liso de croma | Se le quita el fondo y queda recortada por la silueta del dibujo, con transparencia (512 px por el lado largo, WebP). La app le pone el borde blanco troquelado (o de lámina, si es de plata, oro u holográfica), la sombra y el acabado. |
| Fondo de página | Vertical (9:16) | Se recorta a 720 × 1280 px, WebP. Arriba va la etiqueta con el título y la foto; en el centro, los cromos. Los detalles, en los bordes; el centro, claro y tranquilo. |

Un cromo mide en pantalla entre 100 y 190 px de ancho, y una pegatina entre 84 y 140: tienen que leerse en pequeño. Un motivo, no una escena llena.

**Las pegatinas no son cuadradas.** Con su ilustración, van troqueladas por la silueta del dibujo. Sin ella, la app les da una forma según lo que son: escarapela, estrella, escudo, arco, corazón, mancha o círculo. Para que el recorte salga limpio, el dibujo va junto y compacto, con el contorno cerrado y sin piezas sueltas, sobre un fondo de un solo color: verde croma, o azul croma si el dibujo lleva plantas o algo verde (el prompt de cada una ya lo dice). Si Flow pone sombras o degradados en el fondo, se repite.

## 3. El estilo: linograbado y acuarela

Se probaron tres estilos con el cromo 1 de «Misión Malmuerta» y el 18 de diciembre de 2026 se eligió el **B · Linograbado y acuarela** para todo el álbum, para que las páginas no parezcan de colecciones distintas. Es el último párrafo de cada prompt:

> Estilo cuaderno de viaje: línea de linograbado en tinta oscura, trazos gruesos y tallados, con aguadas de acuarela transparente en verde menta, lila y coral que se salen un poco de la línea; papel de acuarela crema con grano.

A lápiz pierde algo, porque la acuarela es suave, pero la línea de tinta lo sostiene: el cromo `mm-02`, a lápiz en la app, se sigue leyendo. Está apuntado en `prompts.json` (`estilo_elegido`), y `prompts.py` lo usa sin decirle nada. Los otros dos se quedan allí: **A · Serigrafía pop** (tintas planas y trama de puntos, como la app) y **C · Papel recortado** (parece hecho a mano, pero es el más difícil de mantener igual en todos los cromos); `--estilo a` o `--estilo c` escribe los prompts con ellos.

Granada no lo sigue: tiene estilo propio, para que su colección no se parezca a la de Córdoba. Sus cromos y su fondo son **E · Gouache de cuento** (gouache mate en manchas planas, como un libro ilustrado de los años cincuenta, en azul noche, rosa terracota, ocre, verde salvia y crema) y su pegatina, **F · Loza de Fajalauza** (pinceladas azules y verdes sobre esmalte blanco). Entraron el 21 de diciembre de 2026. Está en el `estilo` de `tools/album/ciudades/granada.json`, y `prompts.py` lo usa para esa ciudad.

## 4. Los cromos de cada ruta

Cada parada tiene su cromo en los prompts de su ciudad, ruta por ruta y en el orden del álbum, con su archivo, su título, si es un objeto, un personaje o una escena, su acabado y, cuando hace falta, un «Ojo» con lo que no se dibuja. El motivo sale solo de su guion; para cambiarlo, se cambia en `tools/album/ciudades/<ciudad>.json` y se vuelve a escribir el archivo.

El archivo de cada cromo es el código de su ruta y el número de la parada (`mm-01`):

| Código | Ruta | Código | Ruta |
|---|---|---|---|
| `r1` | Lo que se cuenta y lo que se sabe | `lq` | Lo que ya no está |
| `cn` | Crónica negra | `rm` | El río y sus molinos |
| `cl` | Calles con nombre de leyenda | `ha` | Historias de amor |
| `ac` | Tras el ángel custodio | `po` | Poetas en la calle |
| `te` | Tesoros y enigmas | `sa` | Los sabios de Córdoba |
| `fa` | A la luz de los faroles | `ma` | Manos de Córdoba |
| `cq` | De Corduba a Qurtuba | `ta` | Tabernas y mercados con historia |
| `qu` | Qurtuba, capital omeya | `my` | Mayo: cruces, patios y feria |
| `ci` | La ciudad después de 1236 | `na` | Córdoba en Navidad |
| `mm` | Misión Malmuerta | `gp` | Guardianes del puente |

Los de Granada no repiten ninguno de Córdoba:

| Código | Ruta | Código | Ruta |
|---|---|---|---|
| `ml` | La mano y la llave | `of` | Orejas, cuchillos y fuego |
| `tf` | Tres favores en el Realejo | `lp` | Los libros de plomo |
| `mi` | Misión: la mano y la llave | `ab` | Noches del Albaicín |

## 5. Un sitio, varias historias

En Córdoba, por 13 sitios pasa más de una ruta, y cada ruta cuenta allí otra cosa. Cada parada es un cromo distinto, y quien junta todos los de un sitio gana su pegatina de sitio (§6). En la app, esos cromos llevan una marca amarilla con un libro y el número de rutas; al abrir uno, salen sus otras historias y se puede saltar a ellas.

Por eso los cromos de un mismo sitio **no pueden parecerse**: cada uno sale de lo que dice su guion. En la Malmuerta, por ejemplo, `mm-01` es la torre y su arco; `mm-02`, la lápida y el jinete de la leyenda; `mm-03`, la hucha de las multas; `r1-01`, la leyenda contra los documentos, y `cn-01`, el pergamino y las coplas.

| Sitio | Rutas | Paradas |
|---|---|---|
| Sinagoga | 3 | `ciudad-1236/03-sinagoga`, `lo-que-ya-no-esta/02-calle-cairuan`, `sabios/01-seneca`, `sabios/02-averroes`, `sabios/03-maimonides` |
| Torre de la Malmuerta | 3 | `pilot-r1/01-torre-de-la-malmuerta`, `cronica-negra/01-torre-de-la-malmuerta`, `mision-malmuerta/01`, `02` y `03` |
| Puerta de Gallegos | 3 | `lo-que-ya-no-esta/01-puerta-de-gallegos`, `mayo/03-paseo-de-la-victoria`, `tesoros-y-enigmas/01-puerta-de-gallegos` |
| Plaza del Potro | 3 | `manos/01-lineros-y-badanas`, `pilot-r1/04-plaza-del-potro`, `poetas/01-calle-lucano` |
| Plaza de la Corredera | 3 | `manos/03-la-esparteria`, `navidad/02-la-navidad-de-1571`, `navidad/03-zambombas-y-turron`, `tabernas/02-la-corredera`, `tabernas/03-mercado-sanchez-pena` |
| Basílica de San Pedro | 2 | `angel-custodio/02-san-pedro`, `manos/02-callejas-de-san-eloy` |
| Triunfo de San Rafael (Puerta del Puente) | 2 | `angel-custodio/03-triunfo-puerta-del-puente`, `guardianes-del-puente/04-el-gran-angel` |
| Iglesia de Santa Marina | 2 | `ciudad-1236/01-santa-marina`, `mayo/01-calle-empedrada` |
| Puerta del Puente | 2 | `corduba-qurtuba/03-puerta-del-puente`, `guardianes-del-puente/01-la-puerta` |
| Triunfo de San Rafael (Puente romano) | 2 | `corduba-qurtuba/04-puente-romano`, `guardianes-del-puente/02-el-puente` |
| Cristo de los Faroles | 2 | `faroles/03-capuchinos-de-noche`, `pilot-r1/02-plaza-de-capuchinos` |
| Puerta de Sevilla | 2 | `lo-que-ya-no-esta/03-puerta-de-sevilla`, `poetas/04-ibn-hazm` |
| Iglesia de San Juan y Todos los Santos | 2 | `poetas/03-plaza-de-la-trinidad`, `tesoros-y-enigmas/03-calle-del-tesoro` |

En Granada, de momento, uno: la Puerta de la Justicia, en «La mano y la llave» (`mano-y-llave/03-puerta-de-la-justicia`) y en las tres pistas de «Misión: la mano y la llave». `ml-03` es la leyenda del hechizo, con la mano que baja y los tesoros; `mi-01`, la mano grabada; `mi-02`, la llave que la mano no alcanza, y `mi-03`, el soldado dormido con la lira.

La lista sale de `places.json` (paradas que comparten punto) y la app la calcula sola: si una ruta nueva pasa por un sitio que ya tiene otra, aparece aquí sin tocar nada, y la prueba `album_test.dart` avisa de que le falta su prompt.

## 6. Pegatinas

Son de tres clases, y sus prompts están con los de los cromos:

- **De sitio** (13 en Córdoba y una en Granada, archivo `sitio-…`): el sitio con un detalle pequeño de cada historia que se cuenta allí, sacado de sus guiones. Holográficas.
- **De temática** (6, `tema-…`): un objeto que reúne lo de esa temática (un farol con una llave para Misterio, un corte de tierra en capas para Capas). Con purpurina.
- **De nivel** (5, `nivel-1` a `nivel-5`): un objeto del camino, de las zapatillas del primer paso al libro del que salen estrellas. Las de Guía y Leyenda, de plata y de oro.

Las de sitio son de cada ciudad. Las de temática y de nivel son las mismas en todas: sus prompts van en los de Córdoba y sus ilustraciones, en su álbum (lo dice `compartidas_en` en `prompts.json`), y las demás ciudades las usan sin hacerlas de nuevo.

Todas son un solo dibujo compacto sobre fondo de croma liso, que se recorta por su silueta (§2).

## 7. Fondos de página (cuando haya tiempo)

Cada página ya tiene una escena dibujada por la app según la temática: cielo de noche con tejados para Misterio, estratos de tierra para Capas, letra de mano y corazones para Amor y palabra, azulejos para Oficios y sabores, guirnaldas y sol para De temporada y un mapa del tesoro para En familia. Un fondo hecho en Flow la sustituye en su página. El motivo sale de la ruta entera, no de una parada, y solo con lo que dicen sus guiones; los detalles van en los bordes y el centro queda claro, porque encima van los cromos. Hay dos, uno por ruta para familias: el de «Misión Malmuerta» y el de «Misión: la mano y la llave».

## 8. En Flow, paso a paso

**Coste.** Según la [ayuda de Google](https://support.google.com/flow/answer/16729550?hl=es) (consultada el 17 de diciembre de 2026), las imágenes de Flow no gastan créditos: cada plan tiene un tope diario por modelo, y sin plan son unas 20 al día con el modelo por defecto. Las que fallan o se bloquean no cuentan. Si Flow pide pagar o un plan, se para: no hace falta. Con unas 20 al día, el álbum entero son unos cinco días.

1. Entra en Flow, crea un proyecto («Andamira · álbum») y elige **imagen**.
2. El estilo ya está elegido (§3) y va en cada prompt. Si Flow deja añadir una imagen de referencia, añade `mm-01` a todos los demás, para que salgan de la misma colección.
3. **Cromos, en vertical,** ruta por ruta en el orden de los prompts de su ciudad, saltando los marcados como «ya está en la app». Para ir copiando uno detrás de otro, `python3 tools/album/prompts.py --ciudad granada --pendientes prompts-que-faltan.txt` escribe en texto plano solo los que faltan, numerados, con el nombre y el formato de cada uno; ese archivo se deja en la carpeta de Drive.
4. **Pegatinas, en cuadrado.** Comprueba que el fondo ha salido liso, de un solo color y sin sombra. Si Flow pinta además un borde blanco alrededor del dibujo, vale: al prepararla se quita, y la app le pone el suyo.
5. Si una imagen no cumple el §1 (letras, caras de verdad, algo que el guion no dice, oro pintado), se repite o se corrige en Flow. No se borran marcas de agua.
6. Descárgalas con el nombre de su archivo (`mm-01.png`, `sitio-malmuerta.png`), súbelas a una carpeta de Google Drive (por ejemplo, «Andamira álbum»), mejor en un `.zip` por tanda, y avisa. Yo las preparo (§9), las reviso en la app y te enseño cómo quedan.

## 9. Cómo entra en la app

Desde la raíz del repositorio, con las imágenes de Flow en una carpeta:

```
python3 tools/album/preparar.py CARPETA --ciudad granada
```

Sin `--ciudad`, es Córdoba. Por el nombre de cada archivo sabe qué es y adónde va (`tools/album/ciudades/<ciudad>.json` y, para las pegatinas de temática y de nivel, `tools/album/prompts.json`):

- Recorta los cromos a 600 × 840 por la altura donde hay más dibujo, sin dejar lo que importa debajo de la etiqueta del nombre, que tapa el quinto de abajo. Si el recorte no convence, `--encuadre mm-03=0.8` lo fija a mano (0, arriba del todo; 1, abajo del todo).
- Recorta los fondos a 720 × 1280.
- A las pegatinas les quita el fondo de croma, y también el borde blanco si Flow lo ha pintado, y las deja recortadas por su silueta (512 px, con transparencia).
- Lo guarda todo en WebP en `content/cities/<ciudad>/album/` y lo apunta en su `album.json`. Las pegatinas de temática y de nivel van siempre al álbum de Córdoba.

Si una imagen tiene un nombre que no conoce, o el fondo de una pegatina no es liso, la deja sin preparar y lo dice. Solo usa Pillow y numpy; no llama a ningún servicio. Luego, desde `app/`, `dart run tool/sync_content.dart` las copia a los recursos de la app, y `python3 tools/album/prompts.py --ciudad <ciudad>` marca en los prompts las que ya están.

El `album.json` queda así:

```json
{
  "made": "Google Flow",
  "cromos": [
    { "stop": "mision-malmuerta/01-pista-los-lados", "file": "mm-01.webp" },
    { "stop": "mision-malmuerta/02-pista-la-lapida", "file": "mm-02.webp", "finish": "oro" }
  ],
  "stickers": [
    { "id": "place:Torre de la Malmuerta (Córdoba)", "file": "sitio-malmuerta.webp" },
    { "id": "topic:en-familia", "shape": "roseta" }
  ],
  "pages": [
    { "route": "mision-malmuerta", "file": "fondo-mision-malmuerta.webp" }
  ]
}
```

- `file`: la ilustración. Un cromo puede llevar su propio `made` si se hizo con otra cosa.
- `finish`: el acabado, si no es el de siempre: `brillo`, `plata`, `oro`, `holo` o `purpurina`.
- `shape`, en las pegatinas: la forma, si no es la de siempre (troquel con dibujo; sin él, la de su clase): `troquel`, `circulo`, `roseta`, `estrella`, `escudo`, `arco`, `corazon` o `mancha`. Con una forma que no es el troquel, el dibujo se recorta con esa forma.
- En `pages`, `route` es la carpeta de la ruta.

Una parada, pegatina o ruta repetida, o un acabado o forma que no existe, es un error.

## 10. Antes de darlo por bueno

- [ ] Es un objeto, un personaje o una escena de esa historia, no un símbolo ni la postal del sitio.
- [ ] Sale solo lo que dice el guion de esa parada.
- [ ] Si el sitio sale en otras rutas, no se parece a sus otros cromos.
- [ ] La leyenda se ve como leyenda.
- [ ] Sin letras ni números, sin retratos de personas reales y sin nada que asuste de verdad.
- [ ] Sin brillos, oro ni marcos pintados: el acabado lo pone la app.
- [ ] Se entiende a 100 px de ancho, y también a lápiz (en gris).
- [ ] El quinto de abajo no tapa nada importante.
- [ ] Combina con los otros cromos de la página.
- [ ] Una pegatina es un solo dibujo compacto, sobre un fondo liso que se ha quitado limpio.
- [ ] Un fondo deja el centro claro: los cromos se leen encima.
