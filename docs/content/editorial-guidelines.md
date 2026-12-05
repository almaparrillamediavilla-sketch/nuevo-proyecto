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
