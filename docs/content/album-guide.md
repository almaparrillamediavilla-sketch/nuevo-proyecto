# Guía del álbum: cromos y pegatinas

Cómo se ilustran los cromos y las pegatinas del álbum del Pasaporte, y cómo entran en la app. Cómo se consiguen está en [gamificación](../product/gamification.md#álbum-de-cromos). El álbum (papel, portada, huecos, sello de ruta) lo dibuja la app; aquí solo se hacen las ilustraciones.

Las ilustraciones se hacen con Google Flow en el ordenador, con los prompts de esta guía. Mientras un cromo no tiene la suya, la app lo dibuja con el motivo de su sello, así que el álbum funciona sin ninguna.

## 1. Qué se dibuja y qué no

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
| Cromo | Vertical | Se recorta a 5:7 (600 × 840 px, WebP). El motivo, centrado y grande; el quinto de abajo, tranquilo: ahí va la banda con el nombre. |
| Pegatina de temática | Cuadrada | Se recorta en círculo, con borde blanco troquelado que pone la app. |
| Pegatina de nivel | Cuadrada | Se recorta en cuadrado de esquinas redondas, con el mismo borde. |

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

## 5. Pegatinas (cuando haya tiempo)

Hasta que haya ilustración, la app dibuja la de temática con su arte y la de nivel con su icono. Reglas para todas:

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

## 6. En Flow, paso a paso

**Coste.** Según la [ayuda de Google](https://support.google.com/flow/answer/16729550?hl=es) (consultada el 17 de diciembre de 2026), las imágenes de Flow no gastan créditos: cada plan tiene un tope diario por modelo, y sin plan son unas 20 al día con el modelo por defecto. Las que fallan o se bloquean no cuentan. Si Flow pide pagar o un plan, se para: no hace falta.

1. Entra en Flow, crea un proyecto («Andamira · álbum») y elige **imagen**, en **vertical**.
2. **Elegir el estilo:** haz el cromo 1 con los estilos A, B y C (motivo + reglas + estilo). Son tres imágenes.
3. Con el estilo elegido, haz los cromos 2 y 3. Si Flow te deja añadir una imagen de referencia, añade el cromo 1 que elegiste, para que salgan de la misma colección.
4. Si una imagen no cumple el §1 (letras, caras, algo que el guion no dice), se repite o se corrige en Flow. No se borran marcas de agua.
5. Descárgalas y ponles el nombre del archivo: `mm-01.png`, `mm-02.png`, `mm-03.png` (y en la prueba de estilos, `mm-01-a.png`, `mm-01-b.png`, `mm-01-c.png`).
6. Súbelas a una carpeta de Google Drive (por ejemplo, «Andamira álbum») y avisa. Yo las recorto, las paso a WebP y las meto en la app.

## 7. Cómo entra en la app

Las ilustraciones van en `content/cities/<ciudad>/album/`, ya recortadas (cromo 600 × 840, pegatina 512 × 512, WebP), y se apuntan en su `album.json`:

```json
{
  "made": "Google Flow",
  "cromos": [
    { "stop": "mision-malmuerta/01-pista-los-lados", "file": "mm-01.webp" }
  ],
  "stickers": [
    { "id": "topic:en-familia", "file": "tema-en-familia.webp" }
  ]
}
```

`made` dice con qué se hizo, y la app lo enseña; un cromo puede llevar su propio `made` si se hizo con otra cosa. Luego `dart run tool/sync_content.dart` desde `app/` las copia a los recursos de la app. Una parada repetida en el `album.json` es un error.

## 8. Antes de darlo por bueno

- [ ] Sale solo lo que dice el guion de esa parada.
- [ ] La leyenda se ve como leyenda.
- [ ] Sin letras, números ni caras.
- [ ] Se entiende a 100 px de ancho, y también a lápiz (en gris).
- [ ] El quinto de abajo no tapa nada importante.
- [ ] Combina con los otros cromos de la página.
