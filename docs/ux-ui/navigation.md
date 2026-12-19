# Arquitectura de información y navegación

> Estado: **Diseñado; Fase A de UX en la app (0.10.0)** · Última actualización: 2026-12-13
> Los flujos que recorren estas pantallas están en [user-journeys.md](../product/user-journeys.md).

## 1. Propuesta: cuatro pestañas y una acción destacada

Tu propuesta inicial tenía cinco secciones: Inicio, Crear, Mapa, Biblioteca y Perfil. Propongo **cuatro pestañas** y convertir **Crear** en una acción destacada:

| Pestaña | Contenido | Por qué |
|---|---|---|
| **Explorar** | Experiencias destacadas, temáticas, «de temporada», «cerca de ti», acceso a **Crear una experiencia** | Es la puerta de entrada y el lugar natural para empezar a crear |
| **Lugares** (antes «Mapa») | Los sitios de la ciudad elegida en un mapa de calles y en una lista, cada uno con las rutas que se cuentan en él; «Cerca de ti» los ordena por distancia | Expresa el concepto de capas: un lugar, varias historias |
| **Mis rutas** | Descargadas, en curso, guardadas, creadas por mí y terminadas | Es lo que el usuario consulta durante el viaje |
| **Pasaporte** | Nivel y un álbum de cromos por ciudad, con sus sellos de ruta y pegatinas: una colección ([gamificación](../product/gamification.md)) | Da identidad a la parte de juego sin ocupar una pestaña técnica («Perfil») |

**Regla de producto.** Explorar y Lugares enseñan **la ciudad elegida** (la misma píldora de ciudad en las dos). Mis rutas y Pasaporte son **de la persona y globales**: no cambian al cambiar de ciudad y llevan la ciudad en cada tarjeta o agrupan por ciudad. La **temática** es un filtro transversal, nunca una carpeta. **Crear** es la acción destacada de Explorar, no una quinta pestaña. La ciudad elegida a mano se guarda; si no se ha elegido, es la más cercana con rutas según la ubicación (solo si el permiso ya está concedido) o la primera del catálogo.

**Motivos:** crear es una acción ocasional, no un lugar al que se vuelva. Una pestaña dedicada se vería vacía el 95 % del tiempo y empujaría a crear antes de explorar. Si prefieres mantener cinco pestañas, la arquitectura lo admite sin problemas; es una decisión menor que puedes cambiar en la Fase 1.

## 2. Árbol de pantallas (inventario)

```
App
├── Explorar
│   ├── Colección temática (Misterio, Amor, Roma…)
│   ├── Ficha de experiencia
│   │   ├── Paradas (vista previa sin desvelar el contenido)
│   │   ├── Fuentes y créditos
│   │   └── Descargar → Preparación → Modo recorrido
│   └── Crear experiencia (asistente de 3 pasos + opciones) → Propuesta → Ajustes
├── Lugares
│   ├── Mapa de los lugares y lista (con más historias primero, o «Cerca de ti»)
│   └── Lugar: las rutas y paradas que pasan por él → ficha de la ruta o app de mapas del móvil
├── Mis rutas
│   ├── En curso → Continuar (abre la ficha)
│   ├── Guardadas
│   ├── Creadas
│   ├── Terminadas → ficha o Repetir
│   └── Descargadas (gestionar espacio; más adelante)
├── Pasaporte
│   └── Nivel (→ cómo se sube), cifras, «casi lo tienes» y «Mis álbumes», uno por ciudad (→ portada con novedades, una página por ruta con sus cromos y su sello → cromo → otras historias del sitio o ficha de la ruta; pegatinas)
├── Ajustes (la rueda de arriba de cada pestaña): apariencia, empezar cada parada al llegar, ver la intro, créditos de las fotos y de los mapas, versión; más adelante idioma, accesibilidad, almacenamiento
└── Modo recorrido (pantalla completa, fuera de las pestañas)
    ├── Tramo / Aproximación / Parada
    ├── Observación y alternativa
    ├── Lista de paradas (saltar, volver, «Ya estoy aquí»)
    ├── Pausa / Salir (guarda el progreso)
    └── Final → Resumen → Sello
```

| Pantalla | MVP | Más adelante |
|---|---|---|
| Explorar, Ficha, Preparación, Modo recorrido, Mis rutas, Ajustes | Sí | — |
| Lugares (mapa de calles y lista por lugar) | Sí | Capas históricas |
| Crear experiencia | Sí (motor v0: ajustar ruta de autor) | Motor v1 |
| Pasaporte | Sí (nivel, álbum de cromos, sellos de ruta, pegatinas) | Compartir una imagen del pasaporte |
| Ficha de lugar (hoja con sus rutas, 0.16.0) | Sí | Foto y texto propio del lugar |

## 3. Modo recorrido

Es la pantalla más importante del producto. Se abre a pantalla completa, por encima de las pestañas, y se diseña para **mirarla lo menos posible**.

**Jerarquía de la información** (de mayor a menor):

1. **Qué está pasando ahora:** la historia o episodio actual y su sello de naturaleza («Leyenda»).
2. **Control del audio:** reproducir o pausar, retroceder 15 segundos, avanzar o saltar. Botones grandes, fáciles de usar con una mano.
3. **Hacia dónde voy:** próximo destino, flecha de dirección, distancia y tiempo estimado.
4. **Dónde estoy en la ruta:** progreso (parada 3 de 8).
5. **El mapa:** se despliega a demanda (hoja deslizante); no ocupa la pantalla por defecto durante una parada, pero sí puede hacerlo durante un tramo.

**Estados visuales:**

| Estado | Prioridad en pantalla |
|---|---|
| Tramo | Destino, flecha y distancia; mapa visible; mensaje «puedes guardar el móvil» |
| Aproximación | Igual que el tramo, más el aviso «Estás llegando a…» |
| Parada | Título, sello editorial, imagen y reproductor; la instrucción de observación si la hay |
| Observación | Instrucción grande, botones «Lo veo», «Pista» y «No lo encuentro» |
| Sin GPS | Aviso discreto y botón «Ya estoy aquí» destacado |

**Fuera de la app** (con la pantalla bloqueada o desde la notificación): título del episodio, imagen, reproducir o pausar, saltar y «siguiente: Torre de la Malmuerta · 240 m».

## 4. Reglas de navegación

- Mientras hay un recorrido activo y el usuario navega por las pestañas, aparece un **minirreproductor persistente** sobre la barra de pestañas para volver al modo recorrido.
- Salir del modo recorrido **nunca** borra el progreso: pausa y guarda.
- «Atrás» desde el modo recorrido pide confirmación solo si el audio está sonando.
- Abrir la app con un recorrido en curso ofrece «Continuar» como primera opción.
- Enlaces profundos (compartir una experiencia o un lugar): en la Fase 5.

## 5. Estado en la app (0.10.0)

Lo que ya se ve en el móvil, para no confundirlo con lo diseñado:

- **Intro (0.13.0):** la primera vez que se abre la app, antes de Explorar, una portada que invita a ponerse los auriculares y un minuto narrado, con voz, ambiente, música y efectos, como las rutas. Siete escenas con dos o tres palabras grandes y una animación al ritmo de lo que se dice: las calles tienen historias; guarda el móvil y camina; historias, no fechas; un rincón, muchas historias; sabes qué es verdad; a tu ritmo, y «¿empezamos?». Se puede ver sin sonido (con subtítulos), silenciar, poner o quitar subtítulos, tocar para pasar de escena, saltar y volver a ver en *Ajustes → Ver la intro*. Sustituye a la bienvenida de cinco páginas de la 0.12.0: cómo se usa cada pestaña ya no se explica ahí. Desde la 0.14.0 sigue el modo claro u oscuro de la app, no nombra ninguna ciudad (la app irá sumando ciudades) y no promete que funcione sin conexión: eso solo será así con la app publicada y el paquete de la ciudad descargado.
- **Barra de pestañas:** píldora flotante con las cuatro pestañas y su nombre siempre a la vista; la elegida se rellena (fondo e icono relleno). Cada pestaña mide al menos 48 × 56 px; con el texto del sistema muy grande, los nombres se encogen en vez de cortarse.
- **Ajustes (0.14.0):** una rueda redonda con borde, arriba a la derecha de las cuatro pestañas, siempre en el mismo sitio (`SettingsButton`). Antes solo estaba en Pasaporte.
- **Pasaporte (0.14.0):** una colección. Arriba, el nivel en la ciudad elegida (emblema, ciudad, nombre, las paradas que faltan para el siguiente y la escalera de los seis; al tocarlo, cómo se sube y lo que pide hoy cada nivel en esa ciudad); tres cifras (sellos de parada, sellos de ruta y temáticas); «Casi lo tienes», la ruta empezada a la que menos le falta; por ciudad, una casilla por ruta con su sello de ruta, en hueco y con su avance mientras falte alguna parada (al tocarla, sus sellos de parada y «Ver la ruta»), y las seis temáticas, en color las que ya tienen una ruta completa. Al terminar un recorrido, la pantalla final estampa el sello de ruta y el nivel nuevo si los hay; si no, dice cuánto falta. Las reglas y su porqué están en [gamification.md](../product/gamification.md).
- **Álbum (0.17.0):** los sellos de parada pasan a ser cromos de un álbum por ciudad. En Pasaporte, por ciudad, la portada del álbum con lo conseguido y «Abrir el álbum» (hasta la 0.17.0, también una casilla por ruta). El álbum se hojea a pantalla completa: portada, una página por ruta (cromos numerados, huecos, el sello de ruta y una leyenda de color y lápiz) y las pegatinas. Al tocar un cromo, una hoja con el cromo en grande, cuándo se consiguió, cómo ponerlo en color y «Ver la ruta». Las páginas son de papel claro también en modo oscuro, porque es un objeto; las hojas siguen el tema de la app. Las temáticas de antes son ahora pegatinas. Al terminar un recorrido, la pantalla final enseña los cromos que se han sumado.
- **Álbum como la referencia (0.18.0):** papel crema, lila y fotos reales. La portada lleva el nombre de la ciudad subrayado, el sol y un collage de fotos de sus rutas recortadas con borde blanco. Cada página tiene un fondo propio a sangre (una escena dibujada según la temática, o el fondo hecho para esa ruta), una etiqueta de papel con la temática, el título y la cuenta, una polaroid con la foto de la ruta y su crédito, los cromos sin pie (el nombre va en su etiqueta lila; los huecos, con estrella y número), un ánimo en una mancha lila y el sello de ruta. Los cromos de un sitio con varias rutas llevan una marca con el número de rutas; al abrir uno, «Otras historias de este sitio» lleva a sus otros cromos. Las pegatinas van en tres apartados: de sitios con varias historias, de temáticas y de nivel. Lo nuevo lleva «Nuevo» en el cromo y en la pegatina, el número en la estantería, un punto en la pestaña y «Novedades» en la portada. En Pasaporte ya no se despliegan las páginas: solo «Mis álbumes», uno por ciudad, y un hueco que dice que ahí irán los de otras ciudades.
- **Acabados y pegatinas troqueladas (0.19.0):** los cromos y las pegatinas en color llevan su acabado: brillo, plateado, dorado, holográfico o purpurina, según lo que dibujan. Las pegatinas ya no son cuadradas: con ilustración, van recortadas por la silueta del dibujo con un borde blanco o de lámina; sin ella, tienen la forma de su clase (escarapela, estrella, escudo, arco, corazón, mancha o círculo). Fondo y botones en rosa y lila más pastel.
- **Explorar**, de arriba abajo: ciudad (con «Usar mi ubicación» y «Próximamente» dentro del selector) y la rueda de Ajustes; buscador (título, frase, temática y lugares); «Continuar donde lo dejaste» si hay una ruta de esa ciudad a medias; cabecera de la ciudad con tres fotos reales de sus rutas en formas orgánicas, su nombre y su frase; si la ciudad salió de la ubicación y queda lejos, un aviso con la más cercana y su distancia; «Crear mi ruta · Dime cuánto tiempo tienes»; filtros por temática (tarjetas con una foto y el número de rutas) y duración total, con recuento y «Quitar filtros»; tarjetas de ruta comparables; «Cómo se comprueba cada historia». Al escribir, la cabecera se oculta y los resultados suben. No hay ruta destacada: no hay un motivo real en los datos para destacar una.
- **Lugares (0.16.0):** antes repetía las paradas de cada ruta y no se veía para qué servía. Ahora es «un rincón, muchas historias»: las paradas se agrupan por el sitio donde ocurren (la clave `ref` de `places.json`), así que la Torre de la Malmuerta es un lugar con tres rutas y cinco paradas. Arriba, un mapa de calles con un punto por lugar (al tocarlo, se abre); al buscar, el mapa enseña y encuadra solo los que coinciden. Debajo, buscador (lugar, ruta o parada), «Con más historias» (los lugares con más rutas primero) y «Cerca de ti», que mira la ubicación una sola vez, no la guarda y ordena por distancia; si estás lejos de la ciudad o sin permiso, lo explica. Cada tarjeta dice cuántas rutas y paradas tiene, a qué distancia está si se sabe y qué rutas pasan; al tocarla, una hoja con cada ruta y sus paradas allí (marcadas si ya se escucharon), que abre la ficha de la ruta, y «Abrir en la app de mapas». Los puntos son aproximados y la pantalla lo dice.
- **Continuar** abre la ficha de la ruta con las paradas escuchadas marcadas: el recorrido aún no se reanuda a mitad (empieza por la presentación y se pueden saltar paradas).
- **Sin colecciones** («de temporada», «de noche»…): el contenido aún no tiene esos datos y repetirían los filtros.
- Las piezas en código están descritas en [design-system.md](design-system.md#componentes-de-navegación-y-listas).
