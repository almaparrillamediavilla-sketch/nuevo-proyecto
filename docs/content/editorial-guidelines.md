# Normas editoriales

> Estado: **Propuesto** · Fase 0 · Última actualización: 2026-12-05
> Se aplican a todo contenido narrativo, visual y reconstruido. El validador automático (Fase 2) hará obligatorias las reglas marcadas con **[V]**.

## 1. Propósito

El contenido es el principal diferencial del producto y también su principal riesgo. Estas normas garantizan que las historias sean atractivas **y** honestas: el usuario siempre debe saber si escucha un hecho, una leyenda o una invención.

## 2. Clasificación editorial obligatoria

| Naturaleza | Definición | Requisito de fuentes | Marca verbal en el audio (ejemplos) |
|---|---|---|---|
| **1. Hecho histórico documentado** | Acreditado por fuentes primarias o por bibliografía académica | Al menos una fuente primaria o académica **[V]** | «Los documentos de la época dicen…», «Sabemos que…» |
| **2. Leyenda o tradición popular** | Relato transmitido sin respaldo documental de los hechos | Fuente que atestigüe **la existencia de la leyenda** (dónde se recoge) **[V]** | «Cuenta la leyenda…», «Dicen en el barrio…» |
| **3. Interpretación histórica** | Hipótesis o lectura razonada de los especialistas, con debate abierto | Fuente académica que la sostenga **[V]** | «Algunos historiadores creen que…», «Probablemente…» |
| **4. Recreación narrativa** | Escena imaginada sobre hechos reales (diálogos, ambiente) | Fuentes del hecho de base **[V]** | «Imaginemos esa noche…», cambio de voz o de ambiente |
| **5. Ficción** | Personajes o tramas inventados (por ejemplo, el misterio de una aventura) | Ninguna, pero debe declararse **[V]** | Presentación explícita al inicio de la experiencia |

**Reglas:**
- La clasificación se aplica a cada **segmento de guion**: un episodio puede mezclar naturalezas, pero cada fragmento tiene una sola **[V]**.
- La interfaz muestra el sello de la naturaleza de cada segmento o tarjeta ([design-system.md](../ux-ui/design-system.md#6-sellos-editoriales-componente-de-marca)).
- Como el usuario casi siempre **escucha** sin mirar, las marcas verbales son obligatorias en los cambios de naturaleza.
- Cuando una leyenda contradice los hechos, se cuentan ambos y se explica la diferencia. Esa tensión suele ser la mejor historia.
- **Orientación** es una etiqueta interna, sin sello visible, para los segmentos que no afirman nada histórico: lo que se ve hoy, las instrucciones de camino u observación y los resúmenes. No necesita fuentes.
- Se permite un **comentario breve del narrador** que saque una conclusión de lo ya contado (por ejemplo, el final de la Malmuerta). Se clasifica como **interpretación**, lleva su sello y se apoya en las fuentes de los segmentos que comenta.
- Lo que solo recoge un autor antiguo que mezcla documentos y tradiciones se **atribuye en voz** («según el historiador…»). Basta con esa atribución; no hay una marca verbal propia para ello.

## 3. Fuentes

- Jerarquía de fiabilidad: fuentes primarias (documentos, planos, prensa de la época) > bibliografía académica > divulgación de calidad > tradición oral recogida.
- Cada fuente se registra con su cita completa, su ubicación (URL, archivo, signatura) y la fecha de consulta **[V]**.
- Las webs turísticas y las enciclopedias colaborativas sirven para orientarse, no como única base de un «hecho documentado».
- Si las fuentes discrepan (fechas, nombres), se anota la discrepancia y no se elige una en silencio.

## 4. Estados de verificación

`borrador` → `documentado` (con fuentes) → `revisado` (segunda lectura con las fuentes delante) → `publicado`. Solo el contenido `revisado` puede entrar en un paquete publicable **[V]**.

## 5. Uso de IA en el contenido

- Claude puede ayudar a **estructurar** la investigación, **redactar** borradores de guion, **corregir** estilo y **comprobar la coherencia** entre guion, fuentes y clasificación.
- **Claude no es una fuente.** Puede cometer errores o inventar datos con apariencia verosímil. Todo dato que aporte debe comprobarse en una fuente citada antes de pasar a `documentado`.
- No se usan imágenes generadas por IA en rutas históricas; si se usan en ficción, se etiquetan como «Recreación artística».

## 6. Reconstrucciones (3D, AR, ilustraciones)

Cada reconstrucción declara su **nivel de evidencia** **[V]** y lo muestra con un sello:

| Nivel | Significado |
|---|---|
| **Documentada** | Basada en restos conservados, planos o fotografías del propio elemento |
| **Basada en evidencias parciales** | Parte documentada y parte completada por analogía, que debe señalarse |
| **Hipotética** | Propuesta razonada entre varias posibles |
| **Recreación artística o ficticia** | Evocación sin pretensión de exactitud |

Nunca se presenta una hipótesis como reconstrucción exacta. Las fuentes de cada modelo se enumeran en su ficha.

## 7. Crónica negra y temas sensibles

1. **Solo casos documentados** (actas judiciales, prensa de la época, estudios históricos) y **alejados en el tiempo** (propuesta: más de 100 años). No se tratan sucesos recientes ni con víctimas o descendientes fácilmente identificables.
2. **No inventar** hechos, culpables, motivos ni detalles. Las recreaciones se etiquetan como tales y nunca atribuyen actos o palabras no acreditados a personas reales.
3. **Distinguir** entre sentencia, acusación, rumor y leyenda.
4. **Sin morbo:** la violencia no se describe con regodeo. Se da voz y contexto a las víctimas.
5. **Violencia contra las mujeres:** historias como la de la Malmuerta, una leyenda sobre un asesinato por celos, se cuentan con mirada crítica, sin romantizar el crimen.
6. **Persecuciones religiosas y minorías** (Inquisición, conversos, moriscos, judíos): rigor, respeto y nada de estereotipos. Se evita también el mito simplificado de la «convivencia idílica»: se cuenta la complejidad.
7. Aviso de contenido en la ficha de la experiencia y recomendación de edad.

## 8. Escribir para el oído

- Frases cortas, una idea por frase; ritmo de locución orientativo de 140 a 160 palabras por minuto.
- Segunda persona y presente: «Delante de ti…», «Si levantas la vista…».
- **Anclar en lo que se ve:** cada parada conecta la historia con algo visible.
- Las fechas, solo las imprescindibles. Una fecha bien contada vale más que diez enumeradas.
- Duraciones orientativas: parada de 1,5 a 4 minutos; un tramo no debe durar más que el tiempo que se tarda en caminarlo.
- Los recursos dramáticos (pausas, silencios, ambiente, diálogo, humor, preguntas al oyente) se usan con intención.

### 8.1 Escenas narradas y diálogos

Las rutas de Misterio y los crímenes se cuentan **como una escena**, no como una explicación: con detalles, como si el oyente estuviera allí o fuera uno de los personajes (petición tuya del 5 de diciembre de 2026). La primera prueba es la escena del rey en la leyenda de la Malmuerta (ver D-03).

- **La escena es un segmento de Recreación,** con su sello y su marca verbal de entrada («Imaginemos la escena…») y de salida («Hasta aquí, la leyenda»).
- **Los detalles de ambiente** (el frío, la luz, el olor, el barro de las botas) se pueden imaginar: no afirman nada histórico. **Los hechos de la escena no:** quién, qué, cuándo y dónde salen de la leyenda o del documento que se recrea, sin añadir ni cambiar nada.
- **Diálogos:** cada personaje tiene su voz y su manera de hablar (el rey, pausado y seco; el caballero, roto). Se marca en el guion con `**Personaje:**` al inicio del párrafo, y la cabecera del guion dice qué voz hace cada uno.
- **Personajes de leyenda** (el caballero, doña Blanca) pueden hablar dentro de lo que cuenta la leyenda. **Personas reales** (Fernando Alfonso de Córdoba, el inquisidor Lucero) solo dicen palabras documentadas, citadas como tales; si no las hay, la escena se cuenta desde un testigo anónimo o desde el narrador. Así se cumple el §7.2.
- Sigue valiendo el §7.4: tensión y detalle, sí; violencia descrita con regodeo, no. La escena se corta antes del crimen.

### 8.2 Contar, no leer

El guion se escribe para que suene como un pódcast narrativo de crimen real y leyendas, el estilo que pediste como referencia (5 de diciembre de 2026): alguien que te cuenta una historia, no que lee una ficha. Se toma el estilo, nunca textos ni fórmulas de un programa concreto.

- **Empieza con un gancho.** Cada parada arranca con una imagen, una pregunta o un momento de la historia, no con «Estás en…». La orientación va después, en una frase.
- **Dosifica.** Se retiene un dato y se revela más tarde; la parada puede acabar con una pregunta que se resuelve en la siguiente.
- **Habla con quien escucha:** «Fíjate…», «¿Te imaginas…?», «Ahora date la vuelta». Lenguaje hablado, sin subordinadas largas ni cifras seguidas.
- **El ritmo cuenta:** frases muy cortas para la tensión y más largas para la calma.
- **El rigor no cambia:** un gancho no puede adelantar como hecho lo que luego es leyenda. Las marcas verbales del §2 siguen en su sitio.

**Tono de cada ruta.** El README de la ruta dice su tono, y el texto y las indicaciones lo siguen:

| Temática | Tono | Cómo suena |
|---|---|---|
| Misterio | Tensión | Voz baja, pausas largas, el ritmo se acelera hacia el final de cada escena |
| Capas de la historia | Asombro | Curiosidad de detective: pistas en la piedra que se van juntando |
| Amor y palabra | Intimidad | Cálido y lento; los versos se dicen, no se recitan |
| Oficios y sabores | Cercanía | Conversación de barra, con humor |
| Temporada | Fiesta | Energía y alegría; en Navidad, también nostalgia |
| En familia | Aventura | Misiones, retos y preguntas a los peques; mucha energía |

**Indicaciones de locución.** Van en el propio texto, entre corchetes y en inglés, que es lo que entiende el modelo de voz: `[whispers]`, `[slowly]`, `[pause]`, `[excited]`, `[laughs]`, `[sighs]`, `[deep voice]`, `[trembling voice]`. La app las quita: no se leen con la voz del móvil, no salen en pantalla y no cuentan en la duración. Una como mucho por frase, y solo donde cambia algo. Antes de grabar se comprueban en la guía del modelo, porque la lista puede cambiar.

**Voces.** El narrador cambia con el tono (en Misterio, Carmelo, D-03) y cada personaje de una escena tiene la suya (§8.1). La cabecera de cada parada con escenas dice qué voz hace cada personaje.

### 8.3 Guion sonoro: música, ambiente, efectos y diálogos

Las rutas se cuentan de forma teatral, como una pieza de radio: narrador, personajes con su voz, música, ambiente y efectos de lo que se va contando (petición tuya del 5 de diciembre de 2026). El sonido se añade al producir el audio (D-11), pero el guion ya lo deja escrito.

- **Formato.** Cada indicación de sonido va en su propia línea, fuera del texto locutado y con una línea en blanco antes y después:
  - `🎵 **Música:** …`: qué música entra, sube, baja o se corta.
  - `🔊 **Ambiente:** …`: el fondo que suena por debajo (lluvia, una plaza llena de gente).
  - `🔊 **Efecto:** …`: un sonido puntual (una puerta, un trueno).

  La app no las lee ni las muestra. [`content_test.dart`](../../app/test/content_test.dart) comprueba que no se cuelan en el texto.
- **El sonido tampoco inventa.** En un Hecho documentado solo suena lo que cuenta la fuente (los cohetes y los tambores de 1571 están en *Paseos*) o música de fondo. En una Leyenda o una Recreación, el ambiente (la tormenta, los cascos de un caballo) sigue el §8.1: se puede imaginar si no afirma nada histórico.
- **Diálogos.** Hablan los personajes de leyenda y los testigos anónimos de una Recreación (una vecina, un niño), y solo dicen lo que cuenta la fuente o lo que se ve y se siente. Si la fuente trae el diálogo, como *Paseos* en la leyenda del Potro, se usa, acortado y adaptado para que se entienda bien al oído. Las personas reales, solo con palabras documentadas (§7.2 y §8.1).
- **Sin violencia sonora:** ni gritos de víctimas ni golpes de una muerte (§7.4). Ahí cuentan más el silencio y la música.
- **La voz manda.** La música y el ambiente suenan siempre por debajo de la voz. Los efectos van entre frases, nunca encima de un dato.
- **Seguridad en la calle.** Nada que se pueda confundir con un peligro real (bocinas, sirenas, timbres de bicicleta, frenazos), y nunca tan alto que tape el tráfico.
- **En familia:** sonidos de aventura y de risa; nada que dé miedo.
- **Música** sin obras reconocibles ni derechos ajenos: de licencia libre con su crédito, o generada (D-11).

## 9. Observación del entorno

- Instrucciones concretas y orientadas: «Arriba a tu izquierda, sobre el balcón…».
- **Nunca** pedir que el usuario se sitúe en la calzada, bloquee un paso o entre en espacios privados.
- Toda observación tiene una **alternativa**: foto de referencia marcada y descripción verbal **[V]**.

## 10. Derechos

- Cada recurso registra el autor, la licencia y la atribución **[V]**. Se prioriza: obra propia > dominio público > licencias abiertas (CC0, CC BY) > permisos expresos.
- Las fotografías de archivo pueden tener condiciones de reproducción aunque la obra sea antigua: se revisan caso por caso.
- La música y los efectos sonoros solo con una licencia compatible con el uso comercial futuro.
- Las voces de TTS conservan la licencia de cada modelo de voz.

## 11. Lista de comprobación antes de publicar

- [ ] Todos los segmentos tienen naturaleza y marca verbal cuando cambia.
- [ ] Los hechos tienen fuentes primarias o académicas, y las discrepancias están anotadas.
- [ ] El estado es `revisado`, por una persona distinta del autor o en una segunda lectura con las fuentes.
- [ ] Las observaciones tienen alternativa y son seguras.
- [ ] Los recursos tienen licencia y atribución.
- [ ] Los temas sensibles cumplen la sección 7.
- [ ] Las duraciones son coherentes con los tramos a pie.
