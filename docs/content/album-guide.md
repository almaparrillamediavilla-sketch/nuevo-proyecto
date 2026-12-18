# Guía del álbum: cromos, pegatinas y fondos

Cómo se ilustran los cromos, las pegatinas y los fondos de página del álbum del Pasaporte, y cómo entran en la app. Cómo se consiguen está en [gamificación](../product/gamification.md#álbum-de-cromos).

El álbum sigue el estilo de la referencia elegida en diciembre de 2026: papel crema, lila, cromos con borde blanco y una etiqueta lila con el nombre, huecos con estrella y número, una onda lila al pie y cada página con su propio fondo. Todo eso lo dibuja la app, igual que una escena de fondo para cada página según su temática. Aquí solo se hacen las ilustraciones.

Se hacen con Google Flow en el ordenador, con los prompts de esta guía. Mientras un cromo no tiene la suya, la app lo dibuja con el motivo de su sello; mientras una página no tiene fondo hecho, lleva su escena dibujada. El álbum funciona sin ninguna.

## 1. Qué se dibuja y qué no

- **Lo característico de la historia, no la postal.** Un cromo enseña lo que cuenta esa parada en esa ruta, no la imagen que todo el mundo espera del monumento. La Torre de la Malmuerta es una pista de un juego en «Misión Malmuerta», un crimen que la ciudad no olvidó y convirtió en coplas en «Crónica negra» y una leyenda contra unos documentos en «Lo que se cuenta y lo que se sabe»: tres cromos distintos (§5). Así no se sabe qué cromo va a salir hasta que se escucha la parada.
- **Las fotos reales ya están en el álbum:** en la portada y en la polaroid de cada página, con su crédito. Los cromos son ilustración: ni fotos ni imitaciones de foto.
- **Un cromo es una parada, y se dibuja solo con lo que cuenta su guion.** Si el guion no lo dice, no sale: ni escudos, ni banderas, ni personajes, ni fechas.
- **Lo que es leyenda se dibuja como leyenda:** con línea clara, transparente o de sueño, que no parezca que pasó. Lo documentado se dibuja normal. Es la misma regla que el sonido ([normas, §8.3](editorial-guidelines.md)).
- **Sin texto en la imagen:** ni letras, ni números, ni rótulos. La app pone el número y el nombre.
- **Sin personas realistas ni caras reconocibles.** Si hace falta alguien, una silueta sencilla, sin cara.
- **En familia, nada que dé miedo.**
- **No son imágenes históricas.** La app lo dice en cada cromo: «Ilustración hecha con Google Flow: no es una imagen histórica».
- **Una sola imagen por cromo.** La versión a lápiz (escuchado desde otro sitio) la hace la app: la pasa a gris y le pone rayado.

## 2. Formato

| Pieza | En Flow | En la app |
|---|---|---|
| Cromo | Vertical | Se recorta a 5:7 (600 × 840 px, WebP). El motivo, centrado y grande; el quinto de abajo, tranquilo: ahí va la etiqueta lila con el nombre. |
| Pegatina de sitio | Cuadrada | Se recorta en cuadrado y la app la pone como un sello de correos, con borde dentado. |
| Pegatina de temática | Cuadrada | Se recorta en círculo, con borde blanco troquelado que pone la app. |
| Pegatina de nivel | Cuadrada | Se recorta en cuadrado de esquinas redondas, con el mismo borde. |
| Fondo de página | Vertical (9:16) | Se recorta a 720 × 1280 px, WebP. Arriba va la etiqueta con el título y la foto; en el centro, los cromos. Los detalles, en los bordes; el centro, claro y tranquilo. |

Un cromo mide en pantalla entre 100 y 190 px de ancho: tiene que leerse en pequeño. Un motivo, no una escena llena.

## 3. Tres estilos para elegir

Se prueban con el cromo 1 de «Misión Malmuerta» y se elige uno para todo el álbum, para que las páginas no parezcan de colecciones distintas. Cada estilo es un bloque que va al final de cada prompt.

**A · Serigrafía pop.** Es el que recomiendo: es el mismo lenguaje que la app (tintas planas, trama de puntos) y, a lápiz, sigue leyéndose porque las formas son grandes y con contraste.

```
Estilo serigrafía pop de cartel: tintas planas superpuestas en verde menta, lila, coral y una tinta casi negra, sobre papel crema; trama de puntos de semitono en las sombras; el registro de las tintas un poco desplazado; formas simples y redondeadas; textura de papel.
```

**B · Linograbado y acuarela.** Más de cuaderno de viaje y más clásico. Pierde algo a lápiz, porque la acuarela es suave.

```
Estilo cuaderno de viaje: línea de linograbado en tinta oscura, trazos gruesos y tallados, con aguadas de acuarela transparente en verde menta, lila y coral que se salen un poco de la línea; papel de acuarela crema con grano.
```

**C · Papel recortado.** El más de objeto: parece hecho a mano. Es el más difícil de mantener igual en todos los cromos.

```
Estilo collage de papel recortado: capas de cartulina mate en verde menta, lila, coral y amarillo, con bordes irregulares cortados a tijera y sombras suaves entre capas, como un diorama plano visto de frente; luz suave.
```

Las reglas que van siempre, con cualquier estilo:

```
Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Sin personas realistas ni caras. Un solo motivo, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.
```

Cada prompt se monta así: **el motivo** (abajo) + **las reglas** + **el bloque del estilo**.

## 4. «Misión Malmuerta»: los tres cromos

La ruta es de En familia: la tinta principal es el verde menta. Todo sale de los guiones; no se añade nada que no digan.

### Cromo 1 · Pista 1: los lados de la torre

- **Parada:** `mision-malmuerta/01-pista-los-lados` · **Archivo:** `mm-01`
- **Lo que dice el guion** ([01-pista-los-lados.md](../../content/cities/cordoba/mision-malmuerta/01-pista-los-lados.md)): la torre tiene ocho caras; está separada de la muralla y solo la une un arco; si un enemigo tomaba la torre, se derribaba el arco y se quedaba aislada. Es un hecho documentado.

```
Una torre de ocho caras, vista un poco desde abajo, con las caras alternando luz y sombra para que se note que es octogonal. A un lado, un tramo de muralla; la torre no toca la muralla: entre las dos solo hay un arco que las une. Cielo limpio. Ambiente alegre de juego de pistas.
```

### Cromo 2 · Pista 2: la lápida del arco

- **Parada:** `mision-malmuerta/02-pista-la-lapida` · **Archivo:** `mm-02`
- **Lo que dice el guion** ([02-pista-la-lapida.md](../../content/cities/cordoba/mision-malmuerta/02-pista-la-lapida.md)): en el arco hay una lápida con letras tan gastadas que casi no se leen. La leyenda: si alguien pasa bajo el arco al galope y la lee entera, la torre se derrumba y aparece un tesoro. Lo que dice la lápida (el rey Enrique, 1406-1408) no se dibuja: son letras y fechas.

```
Primer plano de un arco de piedra con una lápida rectangular empotrada; la lápida tiene marcas tan gastadas que no se lee nada. Delante del arco, como un sueño, la silueta de un jinete al galope, sin cara, dibujada solo con una línea clara y transparente, y un pequeño brillo de monedas que asoma bajo la piedra: que se vea que es una leyenda y no algo que pasa. Divertido, nada inquietante.
```

### Cromo 3 · Pista 3: quién pagó la torre

- **Parada:** `mision-malmuerta/03-pista-quien-pago` · **Archivo:** `mm-03`
- **Lo que dice el guion** ([03-pista-quien-pago.md](../../content/cities/cordoba/mision-malmuerta/03-pista-quien-pago.md)): la pagaron la ciudad y el rey, y una parte con multas: en 1405 el rey mandó usar el dinero de las multas del juego. El guion bromea con que la torre «crecía un poquito» con cada multa, y suena una hucha. La leyenda del caballero no se dibuja: es triste y el guion la deja sin efectos.
- **Ojo:** los dados son el símbolo del juego, no un dato; la torre a medio hacer es la broma del guion, no cómo se construyó.

```
Una hucha de barro sencilla en primer plano; desde arriba caen monedas y un par de dados. Detrás, la torre de ocho caras a medio construir, con piedras apiladas, como si creciera con cada moneda. Tono de broma, alegre y luminoso.
```

## 5. Un sitio, varias historias

Por 13 sitios pasa más de una ruta, y cada ruta cuenta allí otra cosa. Cada parada es un cromo distinto, y quien junta todos los de un sitio gana su pegatina de sitio (§6). En la app, esos cromos llevan una marca amarilla con un libro y el número de rutas; al abrir uno, salen sus otras historias y se puede saltar a ellas.

Por eso los cromos de un mismo sitio **no pueden parecerse**: cada uno sale de lo que dice su guion. Antes de hacer uno, se leen también los guiones de los otros cromos del sitio.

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

La lista sale de `places.json` (paradas que comparten punto) y la app la calcula sola: si una ruta nueva pasa por un sitio que ya tiene otra, aparece aquí sin tocar nada.

### La Malmuerta, en las otras dos rutas

Los tres cromos de «Misión Malmuerta» están en el §4. Estos son los otros dos de la torre, y los cinco tienen que distinguirse.

**«Lo que se cuenta y lo que se sabe» · Torre de la Malmuerta**

- **Parada:** `pilot-r1/01-torre-de-la-malmuerta` · **Archivo:** `r1-01`
- **Lo que dice el guion** ([01-torre-de-la-malmuerta.md](../../content/cities/cordoba/pilot-r1/01-torre-de-la-malmuerta.md)): lo propio de esta parada es el choque entre la leyenda y los documentos. La leyenda: un rey manda a un caballero levantar la torre y morir en ella al terminarla, y por eso tardó tanto. Los documentos: la lápida dice que se empezó en 1406 y se acabó en 1408. «Dos años. No una vida entera de penitencia.»
- **Ojo:** tema sensible (normas, §7.5). No se dibuja el crimen, ni a la esposa, ni al caballero. El reloj de arena es un símbolo del tiempo de la leyenda, no un objeto de la historia. Las fechas no se dibujan: son números.

```
La imagen partida en dos mitades que se tocan. A la izquierda, dibujado solo con una línea clara y transparente, como un sueño: una corona sobre un trono vacío y un gran reloj de arena que apenas deja caer arena. A la derecha, en tinta firme: la torre de ocho caras ya terminada, unida por un arco a un tramo de muralla, y bajo el arco una lápida de piedra con marcas tan gastadas que no se lee nada. Tono de misterio, sereno, sin nada violento.
```

**«Crónica negra» · Torre de la Malmuerta: el crimen de los comendadores**

- **Parada:** `cronica-negra/01-torre-de-la-malmuerta` · **Archivo:** `cn-01`
- **Lo que dice el guion** ([01-torre-de-la-malmuerta.md](../../content/cities/cordoba/cronica-negra/01-torre-de-la-malmuerta.md)): el crimen real, hacia 1448; al año siguiente el rey indulta al culpable con un privilegio real; la ciudad no lo llora, lo canta en coplas, y Lope de Vega lo lleva al teatro; con el tiempo, la leyenda une el crimen a la torre, terminada cuarenta años antes.
- **Ojo:** tema sensible (normas, §7.5). No se dibuja el crimen ni a nadie: el cromo cuenta lo que la ciudad hizo después. Sin armas ni sangre.

```
La torre de ocho caras al anochecer, sobria y en penumbra. En primer plano, un pergamino enrollado con un sello de cera que cuelga de un cordón, y hojas de papel sueltas que el viento lleva hacia la torre, como coplas que corren por la ciudad. Sin personas. Tono serio y respetuoso, de crónica.
```

## 6. Pegatinas (cuando haya tiempo)

Hasta que haya ilustración, la app dibuja la de sitio con el motivo de su sello, la de temática con su arte y la de nivel con su icono. Reglas para todas:

```
Ilustración cuadrada para una pegatina. Sin texto, sin letras, sin números, sin borde. Un solo motivo, grande y centrado, que se entienda a 80 píxeles, sobre un fondo liso de color [color].
```

Más el mismo bloque de estilo que los cromos.

| Pegatina | Id | Archivo | Color | Motivo |
|---|---|---|---|---|
| Misterio | `topic:misterio` | `tema-misterio` | lila | Una luna creciente entre arcos concéntricos y estrellas pequeñas |
| Capas | `topic:capas` | `tema-capas` | amarillo | Franjas de tierra una sobre otra, con una piedra, una teja y una moneda en capas distintas |
| Amor y palabra | `topic:amor-y-palabra` | `tema-amor-y-palabra` | coral | Dos círculos que se cruzan como dos anillos, con una pluma de escribir |
| Oficios y sabores | `topic:oficios-y-sabores` | `tema-oficios-y-sabores` | verde lima | Un cuenco humeante y un martillo de artesano cruzados |
| De temporada | `topic:temporada` | `tema-temporada` | celeste | Un sol de rayos con flores pequeñas alrededor |
| En familia | `topic:en-familia` | `tema-en-familia` | verde menta | Una lupa sobre un mapa con un camino en zigzag |
| Paseante | `level:1` | `nivel-1` | verde menta | Unas zapatillas dando el primer paso |
| Caminante | `level:2` | `nivel-2` | verde lima | Una mochila pequeña y un camino que sube |
| Cronista | `level:3` | `nivel-3` | coral | Un cuaderno abierto con un lápiz, sin letras |
| Guía | `level:4` | `nivel-4` | lila | Una brújula |
| Leyenda | `level:5` | `nivel-5` | amarillo | Una estrella grande con destellos |

**Pegatinas de sitio.** Una por cada sitio del §5. Su id es `place:` y el nombre del punto tal como está en `places.json` (por ejemplo, `place:Torre de la Malmuerta (Córdoba)`), y el archivo, `sitio-` y el nombre corto (`sitio-malmuerta`). El motivo junta el sitio con un detalle pequeño de cada historia que se cuenta allí, sacado de sus guiones. Por ejemplo, la de la Malmuerta:

```
La torre de ocho caras, pequeña y centrada, como en un sello de correos. Alrededor, tres detalles pequeños: una lupa (el juego de pistas), un pergamino con sello de cera (el indulto) y una lápida gastada sin letras (la leyenda y los documentos). Sobre un fondo liso de color lila.
```

## 7. Fondos de página (cuando haya tiempo)

Cada página ya tiene una escena dibujada por la app según la temática: cielo de noche con tejados para Misterio, estratos de tierra para Capas, letra de mano y corazones para Amor y palabra, azulejos para Oficios y sabores, guirnaldas y sol para De temporada y un mapa del tesoro para En familia. Un fondo hecho en Flow la sustituye en su página. Reglas:

```
Fondo vertical para una página de un álbum de cromos. Sin texto, sin letras, sin números, sin personas. Los detalles, en los bordes y abajo; el centro, claro, liso y tranquilo, porque encima van los cromos. Colores suaves que no compitan con los cromos.
```

Cada prompt: **el motivo** + **las reglas** + **el bloque del estilo**. El motivo sale de la ruta entera, no de una parada, y solo con lo que dicen sus guiones.

**«Misión Malmuerta»** (archivo `fondo-mision-malmuerta`):

```
Un mapa del tesoro dibujado a mano sobre papel crema: un camino de puntos que da vueltas entre manchas verdes de jardín, una brújula en una esquina de abajo, una cruz roja pequeña abajo a la derecha y, arriba en un rincón, la silueta pequeña de una torre de ocho caras unida a un tramo de muralla por un arco. Ambiente alegre de juego de pistas.
```

## 8. En Flow, paso a paso

**Coste.** Según la [ayuda de Google](https://support.google.com/flow/answer/16729550?hl=es) (consultada el 17 de diciembre de 2026), las imágenes de Flow no gastan créditos: cada plan tiene un tope diario por modelo, y sin plan son unas 20 al día con el modelo por defecto. Las que fallan o se bloquean no cuentan. Si Flow pide pagar o un plan, se para: no hace falta.

1. Entra en Flow, crea un proyecto («Andamira · álbum») y elige **imagen**, en **vertical**.
2. **Elegir el estilo:** haz el cromo 1 con los estilos A, B y C (motivo + reglas + estilo). Son tres imágenes.
3. Con el estilo elegido, haz los cromos 2 y 3 y los otros dos de la Malmuerta (§5). Si Flow te deja añadir una imagen de referencia, añade el cromo 1 que elegiste, para que salgan de la misma colección.
4. Si quedan imágenes del día: el fondo de «Misión Malmuerta» en vertical (§7) y la pegatina de la Malmuerta en cuadrado (§6).
5. Si una imagen no cumple el §1 (letras, caras, algo que el guion no dice), se repite o se corrige en Flow. No se borran marcas de agua.
6. Descárgalas y ponles el nombre del archivo: `mm-01.png`, `mm-02.png`, `mm-03.png`, `r1-01.png`, `cn-01.png`, `fondo-mision-malmuerta.png`, `sitio-malmuerta.png` (y en la prueba de estilos, `mm-01-a.png`, `mm-01-b.png`, `mm-01-c.png`).
7. Súbelas a una carpeta de Google Drive (por ejemplo, «Andamira álbum») y avisa. Yo las recorto, las paso a WebP y las meto en la app.

## 9. Cómo entra en la app

Las ilustraciones van en `content/cities/<ciudad>/album/`, ya recortadas (cromo 600 × 840, pegatina 512 × 512, fondo 720 × 1280, WebP), y se apuntan en su `album.json`:

```json
{
  "made": "Google Flow",
  "cromos": [
    { "stop": "mision-malmuerta/01-pista-los-lados", "file": "mm-01.webp" }
  ],
  "stickers": [
    { "id": "topic:en-familia", "file": "tema-en-familia.webp" },
    { "id": "place:Torre de la Malmuerta (Córdoba)", "file": "sitio-malmuerta.webp" }
  ],
  "pages": [
    { "route": "mision-malmuerta", "file": "fondo-mision-malmuerta.webp" }
  ]
}
```

`made` dice con qué se hizo, y la app lo enseña; un cromo puede llevar su propio `made` si se hizo con otra cosa. Luego `dart run tool/sync_content.dart` desde `app/` las copia a los recursos de la app. En `pages`, `route` es la carpeta de la ruta. Una parada o una ruta repetida en el `album.json` es un error.

## 10. Antes de darlo por bueno

- [ ] Sale solo lo que dice el guion de esa parada, y es lo propio de esa historia, no la postal del sitio.
- [ ] Si el sitio sale en otras rutas, no se parece a sus otros cromos.
- [ ] La leyenda se ve como leyenda.
- [ ] Sin letras, números ni caras.
- [ ] Se entiende a 100 px de ancho, y también a lápiz (en gris).
- [ ] El quinto de abajo no tapa nada importante.
- [ ] Combina con los otros cromos de la página.
- [ ] Un fondo deja el centro claro: los cromos se leen encima.
