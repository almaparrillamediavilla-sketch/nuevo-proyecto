# Piloto de contenido: R1 «Lo que se cuenta y lo que se sabe»

Guiones de la **prueba de contenido de la Fase 0.5 B**: tres paradas y una opcional de la ruta R1 (Leyendas y misterios), para grabarlas y recorrerlas con personas reales antes de programar nada. El procedimiento de la prueba está en el [plan de la prueba de contenido](../../../../docs/product/content-test-plan.md).

**Estado:** guiones en `borrador` y `documentado` en parte. **No están revisados ni probados.** Cada parada termina con su lista de comprobaciones pendientes. Está grabada con Carmelo y su guion sonoro antes de cerrarlas, como las demás rutas (ver [Audio](#audio)): si una comprobación obliga a cambiar un párrafo, ese bloque se vuelve a grabar.

## Recorrido

| # | Archivo | Parada | Audio | Modo |
|---|---|---|---|---|
| 0 | [00-presentacion.md](00-presentacion.md) | Presentación, antes de la torre | ≈ 0:50 | Manual |
| 1 | [01-torre-de-la-malmuerta.md](01-torre-de-la-malmuerta.md) | Torre de la Malmuerta | ≈ 3:25 | Con confirmación |
| 2 | [02-plaza-de-capuchinos.md](02-plaza-de-capuchinos.md) | Plaza de Capuchinos y Cristo de los Faroles | ≈ 2:55 | Con confirmación |
| 3 | [03-cuesta-del-bailio.md](03-cuesta-del-bailio.md) | Cuesta del Bailío | ≈ 1:15 | Automático |
| 4 | [04-plaza-del-potro.md](04-plaza-del-potro.md) | Plaza del Potro (opcional) | ≈ 1:45 | Automático |
| 5 | [05-cierre.md](05-cierre.md) | Cierre (dos versiones) | ≈ 0:25 | — |

Unos 10 minutos y medio de voz con la parada opcional y casi 9 sin ella, sin contar las pausas ni el sonido. Las distancias, los puntos de vista y las indicaciones de los tramos se fijarán en la pasada de marcado del [protocolo de campo](../../../../docs/development/field-test-protocol.md). Hasta entonces, los tramos van sin audio.

El orden sigue el terreno según las fuentes: la Cuesta del Bailío desemboca en la plaza de Capuchinos (F3, F6). El tramo de la Malmuerta a Capuchinos y el del Bailío al Potro están por medir.

## Audio

Grabada con ElevenLabs el 6 de diciembre de 2026, con el plan Creator ([D-03](../../../../docs/development/technical-decisions.md)), y mezclada con su guion sonoro ([D-11](../../../../docs/development/technical-decisions.md), [plan de la mezcla](../../../../tools/audio/escena/planes/pilot-r1.json)). Narra Carmelo. En la escena de la Malmuerta, el caballero es «Danny» y el rey, «Juanjo Relatos»; Carvajal no habla, porque es una persona real. Lleva ambiente de día en todo el paseo; en la escena del rey, la cuerda grave del Potro y una sala de piedra con antorchas, que se cortan en seco tras «morirás en ella»; un galope lejano tras «un tesoro escondido»; en la escena de Carvajal, la noche de «A la luz de los faroles», dos campanadas y unos pasos que huyen; y en la plaza del Potro, un mercado de ganado. Sustituye a la grabación provisional del 5 de diciembre (voz Gloria, plan gratuito), que tenía los guiones anteriores.

[audio/manifest.json](audio/manifest.json) recoge cada bloque: archivo, identificadores de ElevenLabs, créditos, duración, dónde empieza y acaba cada párrafo, qué suena debajo y una huella del texto grabado. Si cambia el texto de un bloque, la app lo lee con la voz del móvil hasta que se vuelva a grabar, y la prueba `app/test/recordings_test.dart` falla para avisar. Los MP3 van en esa misma carpeta.

ElevenLabs dio el momento de cada palabra en la presentación, los cierres y las piezas cortas de la escena del rey. En las tomas largas los sacó Scribe (`eleven_scribe_v1`), alineando la toma con su texto. Comprobada midiendo: cada corte entre párrafos cae en un silencio de la voz y todos los bloques quedan a unos -17 LUFS. Falta escucharla en un móvil y en la calle.

## Convenciones de los guiones

- El texto locutado va en citas (`>`). El resto es para el equipo.
- Cada segmento indica su **naturaleza** ([normas editoriales](../../../../docs/content/editorial-guidelines.md#2-clasificación-editorial-obligatoria)) y sus fuentes (`F1`…).
- **Orientación** marca los segmentos que no afirman nada histórico: lo que se ve hoy, instrucciones o el resumen final. No lleva sello visible (cuestión E-1).

## Fuentes

Consultadas el 5 de diciembre de 2026.

| ID | Fuente | Tipo | Cómo se consultó |
|---|---|---|---|
| F1 | Jaén González, P. J. (2009). «Estudio sobre la torre de la Malmuerta: ¿historia o leyenda? Aplicaciones didácticas para alumnos de 2º de Bachillerato». *Revista digital CSI-CSIF*, nº 21, agosto de 2009. ISSN 1988-6047. [PDF](https://archivos.csif.es/archivos/andalucia/ensenanza/revistas/csicsif/revista/pdf/Numero_21/PEDRO%20JACINTO_JAEN_GONZALEZ01.pdf) | Artículo docente; transcribe la inscripción a partir de F11 | Leída completa |
| F2 | Montero de Espinosa Reina, R. (2023, 4 de julio). «Rincones y lugares de Córdoba: la Torre de la Malmuerta». *El Patio Colorao*, Universidad Pablo de Olavide. [Enlace](https://www.upo.es/patio-colorado/2023/07/04/la-torre-de-la-malmuerta/) | Divulgación universitaria (cita blogs y webs). Da 1488 y 1448 para el crimen; el 1488 es un error (F13) | Leída completa |
| F3 | Montero de Espinosa Reina, R. (2023, 3 de julio). «Rincones y lugares de Córdoba: la plaza de los Capuchinos y el Cristo de los Faroles». *El Patio Colorao*, UPO. [Enlace](https://www.upo.es/patio-colorado/2023/07/03/rincones-y-lugares-de-cordoba-la-plaza-de-los-capuchinos-y-el-cristo-de-los-faroles/) | Divulgación universitaria basada en F4 y en *ABC* | Leída completa |
| F4 | Pérez García, F. M. (2014). «La Plaza de los Capuchinos de Córdoba. El origen de un espacio emblemático». *Ámbitos. Revista de estudios de ciencias sociales y humanidades*, 31, 95-103. [hdl:10396/12425](http://hdl.handle.net/10396/12425) | Académica | **No consultada:** el repositorio pide un paso de navegador. Se cita a través de F3 |
| F5 | Turismo de Córdoba. «The Malmuerta Tower». [Enlace](https://turismodecordoba.org/the-malmuerta-tower) | Institucional divulgativa | Leída |
| F6 | Turismo de Córdoba. «Cuesta del Bailío (The Bailio Steps)». [Enlace](https://turismodecordoba.org/cuesta-del-bailio-the-bailio-steps) | Institucional divulgativa | Leída |
| F7 | Turismo de Córdoba. «Cuesta del Bailío fountain». [Enlace](https://www.turismodecordoba.org/cuesta-del-bailio-fountain) | Institucional divulgativa | Leída |
| F8 | Turismo de Córdoba. «Fountain of la Plaza del Potro». [Enlace](https://www.turismodecordoba.org/fountain-of-la-plaza-del-potro) | Institucional divulgativa | Leída |
| F9 | Turismo de Córdoba. «Triumphal statues». [Enlace](https://turismodecordoba.org/triumphal-statues) | Institucional divulgativa | Leída |
| F10 | Cervantes, M. de. *El ingenioso hidalgo don Quijote de la Mancha*, primera parte, capítulo III. Texto de [Project Gutenberg, eBook nº 2000](https://www.gutenberg.org/ebooks/2000) | Primaria | Cotejado el fragmento. Falta repasar la puntuación en una edición crítica |
| F11 | Ramírez de Arellano, T. *Paseos por Córdoba, ó sean apuntes para su historia*. Córdoba: Imprenta de R. Arroyo, 1873-1877, 3 vols. Digitalizados por la Boston Public Library: [vol. 1](https://archive.org/details/paseosporcrdobas01ramr), [vol. 2](https://archive.org/details/paseosporcrdobas02ramr), [vol. 3](https://archive.org/details/paseosporcrdobas03ramr) | Testimonio del siglo XIX y recopilación de tradiciones; casi nunca cita documentos | Leídos en el texto digitalizado (OCR) los pasajes citados: vol. 1, pp. 185-189; vol. 2, pp. 218-219, 299 y 316; vol. 3, pp. 138-147 y 156-158 |
| F12 | Guías turísticas que afirman que Cervantes se alojó en la Posada del Potro (por ejemplo, [GPSmyCity](https://gpsmycity.com/attractions/posada-del-potro-(potro-inn)-60693.html)) | Atestigua la tradición, no el hecho | Vista solo en resultados de búsqueda |
| F13 | López Martín, I. (2017). «*Los comendadores de Córdoba*, de Lope, desde la agnición y el simbolismo». *Anuario de Estudios Filológicos*, XL, 81-97. ISSN 0210-8178. [PDF en Dialnet](https://dialnet.unirioja.es/descarga/articulo/6163119.pdf) | Académica (estudio literario que resume el caso histórico y remite a la edición de Laplana Gil, 1998) | Leída la parte histórica |
| F14 | Instituto Andaluz del Patrimonio Histórico. «Fuente Cuesta del Bailío en Cuesta del Bailío». Fotografías del proyecto PAMUA, 2015. [hdl:11532/317748](https://hdl.handle.net/11532/317748) | Registro institucional del patrimonio | Leída la ficha; describe la fuente con la materia «Mármol», no granito |
| F15 | Real Academia Española. *Diccionario de la lengua española*, en línea, «bailío». [Enlace](https://dle.rae.es/bail%C3%ADo) | Diccionario normativo | Consultada en un navegador; la web bloquea el acceso automático |

Las fuentes divulgativas sirven para orientarse. Según las normas, un hecho documentado necesita una fuente primaria o académica. F4 no se ha podido consultar, así que el guion ya no depende de ella: la apertura de la plaza de Capuchinos se data «en la primera mitad del siglo dieciocho» (plan B); cotejar el año en F4 queda como mejora opcional antes de publicar. El crimen de los comendadores ya tiene fuente académica (F13), la cita del *Quijote* está cotejada (F10) y F11 confirma la mayoría de los datos. Lo que solo cuenta F11 va atribuido en el guion («según Ramírez de Arellano»).

## Cuestiones editoriales que plantea el piloto

Decididas el 5 de diciembre de 2026 según la recomendación propuesta; las reglas generales están en las [normas editoriales](../../../../docs/content/editorial-guidelines.md#2-clasificación-editorial-obligatoria).

- **E-1. Segmentos sin naturaleza histórica.** Las cinco naturalezas no cubren lo que se ve hoy, las instrucciones ni un comentario del narrador como el 1.7 sobre la víctima de la Malmuerta. **Decisión:** etiqueta **Orientación** sin sello visible para lo que no afirma nada histórico; el comentario del narrador se permite y se marca como interpretación.
- **E-2. Decir «no lo sabemos».** El 1.4 (el origen del nombre de la Malmuerta) y el 4.2 (Cervantes en la posada) reconocen lo que no se sabe. **Decisión:** se mantiene, y la prueba de contenido pregunta si da confianza o decepciona (pregunta 8).
- **E-3. Tono de la violencia contra la mujer** en la Malmuerta. **Decisión:** se mantiene el tono actual (sin detalles de la violencia y terminando con el recuerdo de ella), y la entrevista pregunta si se percibe respetuoso y sin morbo (pregunta 7).
- **E-4. Lo que cuenta un historiador antiguo.** Varias afirmaciones (el origen del nombre del Bailío, la historia de Francisco Carvajal) solo están en F11, que mezcla documentos y tradiciones. El guion las atribuye, pero la presentación solo explica tres señales («cuenta la leyenda», «los documentos dicen», «no está claro»). **Decisión:** basta con la atribución; no se añade una cuarta señal.
