# Dirección artística y sistema de diseño

> Estado: **dirección aprobada** el 5 de diciembre de 2026 a partir de la [muestra de estética](https://claude.ai/artifact/L15ocBd1fPwGNRAiAJk4aw) (cuatro pantallas de R1 y la hoja de estilo; página privada); los valores concretos se validarán en la Fase 1 · Última actualización: 2026-12-05
> Los colores hexadecimales son **valores de partida**: su contraste se comprobará con herramientas antes de fijarlos.

## 1. Concepto creativo: «una identidad, dos registros, muchos tintes»

El sistema nace del concepto de **ciudad como palimpsesto** ([vision.md](../product/vision.md#2-concepto-rector-la-ciudad-como-palimpsesto)):

- **Una identidad.** Tipografía, retícula, iconos, sellos editoriales, voz y sonidos de marca son constantes. Así se reconoce el producto en cualquier pantalla, ciudad o temática.
- **Dos registros.** *Exploración* (editorial, luminoso, sereno) y *Aventura* (cinematográfico, atmosférico, en movimiento). El cambio de registro marca que el usuario ha «entrado» en una historia.
- **Muchos tintes.** Cada temática aporta una paleta secundaria, una fotografía y un ambiente sonoro, pero **no puede cambiar** la tipografía, la estructura ni los componentes.

La metáfora visual de las **capas** (veladuras, papel vegetal, transparencias que dejan ver lo de debajo) se usará con moderación: en las transiciones entre presente y pasado, en el comparador fotográfico y en los mapas históricos. No es una textura decorativa para todo.

## 2. Arquitectura de tokens

```
Marca (plataforma, constante)
  └── Ciudad (acento local opcional: Córdoba)
        └── Temática (paleta secundaria, imagen, ambiente)
              └── Experiencia (imagen de portada, ajustes puntuales)
```

| Elemento | ¿Lo cambia la temática? |
|---|---|
| Familias tipográficas, escala y retícula | No |
| Iconos y sellos editoriales | No (solo su color de acento) |
| Colores de estado (error, aviso, éxito) y colores de accesibilidad | No |
| Color de acento, superficies del registro Aventura y gradientes de imagen | Sí |
| Fotografía y tratamiento de imagen | Sí |
| Ambiente sonoro y música | Sí |
| Movimiento | Solo la intensidad, dentro de los límites del registro |

**La marca de plataforma no es cordobesa.** Para que el producto sirva en otras ciudades, la identidad base es neutral y editorial; Córdoba aporta un acento local.

## 3. Registros

### Exploración (editorial y cultural)

- Fondos claros cálidos (cal) y tinta oscura; **no todo oscuro**.
- Titulares en serifa con carácter; mucho espacio en blanco; fotografía editorial con encuadres cuidados y pies de foto.
- Mapa editorial: fondo apagado, pocas etiquetas, recorrido en tinta y lugares con marcadores propios.
- Movimiento sobrio: fundidos y desplazamientos cortos.

### Aventura (cinematográfico)

- Imagen a sangre, contraste alto, superficies oscuras **o** luminosas según la temática (Navidad y Romántica no tienen por qué ser oscuras).
- Rótulos de capítulo tipográficos, como los créditos de una película: la misma serifa, con versalitas e interletrado amplio.
- Transiciones con intención: «revelado» de fotografías como en un cuarto oscuro, encadenados entre pasado y presente, ligero zoom lento sobre las imágenes.
- Diseño sonoro y háptica como parte de la interfaz.

## 4. Paleta base (propuesta)

Inspirada en materiales y no en tópicos: la cal de las fachadas, la piedra dorada, el almagre de las dovelas, el azul de las macetas y la tinta.

| Token | Nombre | Hex | Uso |
|---|---|---|---|
| `surface.base` | Cal | `#F6F1E7` | Fondo del registro Exploración |
| `surface.raised` | Cal sombra | `#ECE4D6` | Tarjetas y superficies elevadas |
| `ink.primary` | Tinta | `#1F1B17` | Texto principal |
| `ink.secondary` | Tinta suave | `#5A524A` | Texto secundario (verificar contraste) |
| `brand.accent` | Almagre | `#A8432F` | Acento de marca y acciones principales |
| `city.cordoba.stone` | Piedra dorada | `#C9A877` | Acento local de Córdoba (decorativo, no para texto) |
| `city.cordoba.blue` | Azul maceta | `#2F5D8A` | Enlaces e información (verificar contraste) |
| `support.green` | Verde patio | `#3E5B45` | Éxito y vegetación en los mapas |

## 5. Paletas temáticas (tintes)

| Temática | Paleta propuesta | Imagen y ambiente |
|---|---|---|
| **Misterio** | Granate `#5E1A24`, negro cálido `#141113`, oro envejecido `#A88B4A`, hueso `#E8DFCF` | Fotografía nocturna, sombras largas, farolas; silencios y ecos |
| **Romántica** | Marfil `#F4ECDD`, rosa empolvado `#D9A6A0`, terracota `#B86B4B`, tinta `#2B2320` | Luz cálida de atardecer, patios, detalles florales; composición delicada |
| **Histórica** | Piedra `#CFC3AE`, pizarra `#4A5560`, ocre `#A97C3A`, verde óxido `#5F7A6B` | Planos antiguos, texturas documentales, fotografía de archivo **sin envejecer artificialmente** |
| **Navidad** | Azul nocturno `#142340`, dorado `#C9A45C`, rojo cálido `#A3312B`, blanco cálido `#FFF7EA` | Iluminación urbana, ambientes luminosos; nada de clichés nórdicos |
| **Aventura / enigma** | Derivada de la temática de la ruta, con un acento de «pista» común `#E0B341` | Iconografía de pistas y sellos coherente en todas las aventuras |

## 6. Tipografía (propuesta)

Todas las familias propuestas tienen licencia abierta (SIL Open Font License, a verificar al incorporarlas). Se **empaquetan dentro de la app**: sin descargas en tiempo de ejecución, por privacidad y para funcionar sin conexión.

| Opción | Titulares | Texto e interfaz | Carácter |
|---|---|---|---|
| **A (recomendada)** | Fraunces (serifa variable con carácter) | Atkinson Hyperlegible Next (diseñada para máxima legibilidad) | Editorial cálida y muy legible al sol |
| B | Newsreader | Inter | Clásica, más sobria y más «estándar» |

En la Fase 1 se probarán las dos con textos reales, en exteriores y con tamaño de texto aumentado.

## 7. Sellos editoriales (componente de marca)

Cada contenido muestra su naturaleza ([editorial-guidelines.md](../content/editorial-guidelines.md#2-clasificación-editorial-obligatoria)) con un **sello** que combina forma, icono y palabra, nunca solo color:

| Naturaleza | Sello (propuesta de forma) |
|---|---|
| Hecho documentado | Sello circular con un documento |
| Leyenda o tradición | Sello ondulado con una llama de vela |
| Interpretación histórica | Sello hexagonal con una lupa |
| Recreación narrativa | Sello con una máscara de teatro |
| Ficción | Sello con una pluma |

Para las reconstrucciones 3D y AR hay un sello paralelo con el **nivel de evidencia** (documentada, evidencia parcial, hipotética, artística).

## 8. Componentes clave (inventario para la Fase 1)

1. Tarjeta de experiencia (en ambos registros).
2. Sello editorial y sello de nivel de evidencia.
3. Reproductor: mini, completo y pantalla bloqueada.
4. Panel de próximo destino (flecha, distancia, tiempo).
5. Mapa: estilo editorial, estilo nocturno y marcadores propios.
6. Indicador de mirada («mira hacia arriba a tu izquierda»), con brújula cuando sea fiable.
7. Comparador pasado/presente (deslizador o fundido).
8. Tarjeta de reto con pistas escalonadas y alternativa.
9. Pasaporte y sellos.
10. Avisos de seguridad (calor, cruce, noche, batería).

## 9. Sonido y háptica como parte del sistema

- **Earcons de marca** (sonidos breves reconocibles): aproximación, llegada, pista, logro y error. Son la interfaz principal con la pantalla apagada.
- Patrones de vibración distintos para «llegando» y «has llegado».
- Normalización de volumen para que voz, música y ambiente no obliguen a tocar el volumen.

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
- Degradados dorados, brillos y cristal esmerilado decorativo.
- Fotografía de banco de imágenes turística y genérica.
- Iconos de emoji y estética de plantilla.
- Imágenes generadas por IA presentadas como históricas.
