# Registro de decisiones

> Última actualización: 2026-12-05
> **Estados:** `Pendiente` (necesita tu decisión) · `Propuesta` (recomendación mía, se acepta si no la objetas) · `Aceptada` · `Descartada` · `Sustituida`.
> El detalle técnico está en [architecture.md](../architecture/architecture.md); aquí solo se registra qué se decide y por qué.

## Decisiones de producto

Son las decisiones que cambian el plan, el coste o el alcance. Solo queda pendiente la D-06 (nombre).

### D-01. Plataformas del piloto · `Aceptada` para el piloto (2026-12-05): Android

- **Decisión:** el piloto se hace en Android, porque las pruebas se hacen con vuestros móviles Android. Lo que sigue abierto es cuándo añadir iOS; mi recomendación es la opción C, y no cuesta nada hasta que se decida.
- **Opciones que se plantearon:**
  - **A.** Solo Android en el piloto: 0 € (APK directo a los testers). El código sigue siendo multiplataforma.
  - **B.** Android e iOS desde el inicio: 99 USD al año para TestFlight o la App Store, más un Mac o el plan gratuito de Codemagic para compilar.
  - **C.** Android en el piloto e iOS en cuanto se valide.
- **Recomendación:** **C.** Flutter permite añadir iOS sin rehacer la app; solo se paga cuando haya algo validado que publicar.

### D-02. Equipo disponible y pruebas de campo · `Aceptada` (2026-12-05)

- **Decisión:** las pruebas de campo en Córdoba las hacéis tú y tu pareja.
- **Móviles:** Android los dos (confirmado el 5 de diciembre de 2026), así que podéis instalar GPS Lab en ambos y grabar dos trazas por recorrido.

### D-03. Voz de las narraciones · `Aceptada` (2026-12-05): ElevenLabs

- **Decisión:** voces sintéticas de ElevenLabs para el piloto.
- **Condiciones para mantener los 0 €** (consultado el 5 de diciembre de 2026 en la [página de precios](https://elevenlabs.io/pricing) y la [documentación de facturación](https://elevenlabs.io/docs/overview/administration/billing); hay fuentes que no coinciden en los detalles, así que hay que confirmarlo en la cuenta):
  - El plan gratuito da 10.000 créditos al mes, que no se acumulan. Los guiones del piloto suman unos 8.500 caracteres locutados, así que caben en un mes solo si casi no hay que repetir tomas. Por eso se generan cuando los guiones estén cerrados, y antes se prueban las voces con un fragmento corto.
  - Con el plan gratuito el audio solo puede usarse sin fines comerciales y citando a ElevenLabs. Sirve para la prueba de contenido; **para publicar haría falta un plan de pago** (el más barato, unos 6 USD al mes) o volver a locutar. Se decidirá con la D-08 antes de publicar.
  - La cuenta no debe tener activada la facturación por exceso de uso.
- **Estado (5 de diciembre de 2026):** confirmado por ti que la cuenta tiene el plan gratuito (el conector sigue sin permiso para consultarlo). Generados los 7 bloques del piloto, una toma por bloque: 8.557 créditos contando la prueba inicial. Si el plan sigue dando 10.000 al mes, quedaban unos 1.400 hasta la renovación. Se grabaron **antes de cerrar las comprobaciones de los guiones**, a petición tuya, para el prototipo de la app; la grabación de la prueba de contenido sigue esperando a cerrarlas. Los MP3 y los datos de cada audio están junto a los guiones ([manifiesto de audio](../../content/cities/cordoba/pilot-r1/audio/manifest.json)), y el APK 0.2.0 los lleva dentro.
- **Reparto de voces (5 de diciembre de 2026):** la voz cambia según lo que se cuente.
  - **Misterio:** narra «Carmelo – Mature, Mysterious» (`5egO01tkUjEzu7xSSE8M`), elegida por ti en un muestrario de siete voces con la misma frase del guion.
  - **Personajes de las escenas** ([normas, §8.1](../content/editorial-guidelines.md#81-escenas-narradas-y-diálogos)): en la prueba de la Malmuerta, el caballero es «Danny» (`wnKyx1zkUEUnfURKiuaP`) y el rey una voz grave de la biblioteca (`sDuUJMeNJR828mXTRrDh`). Al grabar R1, el 6 de diciembre de 2026, esa voz ya no salía en la búsqueda de voces y el rey pasó a ser «Juanjo Relatos» (`DdKbXdRlBmj7Ty7N0FVr`). Las escenas se generan con el modelo `eleven_v4`, que acepta indicaciones de interpretación entre corchetes (`[trembling voice]`, `[slowly]`); cuestan lo mismo por carácter que `eleven_multilingual_v2`, contando los corchetes.
  - **Muestra del Potro (6 de diciembre de 2026):** narra Carmelo; el Mesonero es «Toribio» (`iQXWnPwmu2KxbSS9c8R6`), el Capitán «Fernando» (`qCpeKeRp8nkdJgckZbTo`) y la Muchacha «Candela» (`2utNeJvKaTOYbyCrKTZk`), todas con `eleven_v4`.
  - **Otras temáticas (6 de diciembre de 2026):** las elegí yo, de forma provisional, por la descripción de cada voz en la biblioteca de ElevenLabs y el tono de cada temática ([normas, §8.2](../content/editorial-guidelines.md#82-contar-no-leer)). No puedo escucharlas: diste el visto bueno a que las eligiera. Cada ruta grabada te llega para escucharla antes de seguir; si una voz no convence, se cambia y se regraban las rutas de esa temática.
    - **En familia:** «Elena – Resolute, Engaging and Lively» (`tXgbXPnsMpKXkuTgvE3h`), castellana, pensada para libros infantiles.
    - **Temporada:** «Alexis – Friendly, Clear and Confident» (`8UbiFq3k6A8UHMAoH2qK`). En la escena de 1571 de «Córdoba en Navidad», la abuela es «Grandmother Española · Cuentos y audiolibros» (`M9RTtrzRACmbUzsEMq8p`) y el nieto «Maite – Bubbly and Impish» (`xIAbv0BYZ5cojoDC3CXk`), una voz joven de mujer: en la biblioteca no encontré voces de niño en castellano de España.
    - **Capas:** «Mario – Warm and Deep Storyteller» (`8lbMAldPdNgaVy6tKwSs`).
    - **Amor y palabra:** «Martin Osborne – Intimate and Warm» (`W5JElH3dK1UYYAiHH7uh`).
    - **Oficios y sabores:** Carmelo, como en «Tabernas y mercados».
  - R1 se regrabó con Carmelo el 6 de diciembre de 2026; la grabación con «Gloria» es la que llevan los APK hasta el 0.5.4.
- **Plan Creator (6 de diciembre de 2026):** has contratado tú el plan Creator de ElevenLabs para grabar las rutas. La cuenta da 121.002 créditos hasta la renovación, el 6 de enero de 2027; el 6 de diciembre iban 10.774 gastados. La facturación por exceso de uso está a 0 y debe seguir desactivada. Con el plan de pago el audio se puede publicar, según la página de precios citada arriba; queda por comprobar qué pasa con lo grabado antes con el plan gratuito («Tabernas», «Faroles» y el sonido de «Misión Malmuerta», «Mayo» y la fiesta de 1571 de «Córdoba en Navidad»; R1 ya se regrabó con el plan Creator).
- **Tiempos de las palabras:** en las tomas largas de `eleven_v4`, ElevenLabs no devuelve cuándo suena cada palabra, y la app los necesita para cortar entre párrafos. Se sacan alineando la toma con su texto con Scribe (`eleven_scribe_v1`), que no ha gastado créditos: el saldo no cambió tras alinear tres tomas.
- **Créditos (5 de diciembre de 2026):** el muestrario y la escena de prueba gastaron 1.294 créditos. Si el plan da 10.000 al mes, quedan unos 150 hasta la renovación. La regrabación de R1 con Carmelo y escenas espera a la renovación y a que reescriba los guiones con escenas.
- **Cuánto cuesta grabarlo todo (5 de diciembre de 2026):** las 20 rutas de Córdoba suman unos 85.500 caracteres locutados. La cuenta incluye las indicaciones entre corchetes y las dos versiones de los cierres que las tienen. Una ruta media son unos 4.300 caracteres y la más larga, R1, unos 8.300. A un crédito por carácter, con los 10.000 créditos gratuitos al mes caben **unas dos rutas al mes** si casi no hay que repetir tomas: unos nueve meses para todo, más si hay repeticiones. Mientras tanto, cada ruta sin grabar se oye con la voz del móvil, que suena a lectura: la interpretación con emoción (§8.2 de las normas) solo llega con la grabación.
- **Créditos (6 de diciembre de 2026, consultado con el conector):** plan gratuito, sin exceso de uso. De los 10.000 de este mes se han gastado 9.652: 3.942 en la muestra teatral de la posada del Potro (D-11), 2.291 en el resto de «Tabernas y mercados» y 3.419 en «A la luz de los faroles» (3.356 la voz de Carmelo y 63 el ambiente y los efectos), las dos rutas narradas por Carmelo. Quedan 348 hasta el 5 de enero de 2027: no da para otra ruta este mes.
- **Últimos créditos gratuitos (6 de diciembre de 2026):** decidiste pasar al plan Creator, así que los 348 que quedaban se gastaron en sonido, que no caduca: 345 créditos en 18 ambientes y efectos para «Misión Malmuerta», «Mayo» y la fiesta de 1571 de «Córdoba en Navidad» (D-11). Quedan 3. La transcripción para comprobar tiempos (Scribe) no descontó créditos con «Faroles», pero esta vez pidió 138 por 15 segundos de audio y no se hizo por falta de saldo: con el plan de pago hay que mirar cuánto cuesta antes de usarla.
- **Orden de grabación (aceptado el 6 de diciembre de 2026):** primero lo que tiene fecha y lo corto, y R1 cuando sus guiones estén cerrados. Con un ajuste: los créditos se renuevan el 5 de enero, así que «Córdoba en Navidad» ya no llegaría a esta Navidad. Pasa al otoño de 2027 y su sitio lo ocupa «Mayo».
  1. Con la renovación del 5 de enero: elegir con un fragmento corto la voz de **Temporada** y la de **En familia** (unos 1.000 créditos). Después, grabar «Misión Malmuerta» (unos 2.900) y «Mayo: cruces, patios y feria» (unos 3.200).
  2. Al mes siguiente: R1 con Carmelo y sus escenas (unos 8.300).
  3. Después, dos rutas al mes; «Córdoba en Navidad» antes de noviembre de 2027.
- **Alternativas para ir más rápido** (las dos las decides tú):
  - Un plan de pago, que además permite el uso comercial (ver arriba).
  - Una voz sintética libre que se genere en el entorno de trabajo, sin coste. No está probada: habría que comprobar su licencia y su calidad en español, y si entiende las indicaciones de interpretación (probablemente no).

### D-04. Idiomas del MVP · `Aceptada` (2026-12-05)

- **Decisión:** MVP en español, con la arquitectura preparada para varios idiomas; el inglés, justo después de validar.
- **Opciones que se plantearon:** español solo, o español e inglés.
- **Implicaciones:** el inglés duplica el trabajo de guion y locución, pero abre el segmento internacional, que es muy relevante en Córdoba.
- **Recomendación:** MVP en español con la arquitectura preparada para varios idiomas, e inglés como prioridad inmediatamente después de validar.

### D-05. Rutas del piloto · `Aceptada` (2026-12-05)

- **Decisión:** R1 (Leyendas y misterios), que ya tiene guiones, y después R2 (Capas de Córdoba).
- **Opciones:** ver [cordoba-research.md §6](../content/cordoba-research.md#6-recomendación-para-el-piloto).
- **Recomendación:** R1 (Leyendas y misterios) y R2 (Capas de Córdoba).

### D-06. Nombre y marca · `Aceptada` (2026-12-05): Andamira

- **Decisión:** **Andamira**, de «anda» y «mira», que es también la exclamación de quien descubre algo («¡anda, mira!»). Sale de tus propuestas *Camira* (camina y mira) y *Mira y andurrea*. Corto y sin ciudad, sirve para todas.
- **Icono:** un ojo negro y lila sobre rosa, generado con [`make_icon.py`](../../app/tool/make_icon.py). Sustituye al arco de herradura, que era cordobés.
- **Descartados:** *Capas*, *Palimpsesto*, *Umbral*, *Ecos de ciudad*, *Trasluz*, *Andanzas*, *A pie de historia*, *Ciudad contada*, *Se cuenta*, *Callejea*, *Sotovoz*, *Cuentacalles*, *Soplo*, *Legajo*, *Dicen*, *Trama*, *Rumor*, *Hilo*, *Pista* y *Oído*. *Camira* ya lo usan dos apps de cámara de iPhone y una marca británica de tejidos; *Farol*, una app de guías de ciudades.
- **Comprobado:** una búsqueda web no encontró apps, marcas ni empresas llamadas Andamira; solo una cueva de Guatemala, «Andá Mirá».
- **Pendiente:** buscar en los registros de marcas (OEPM y EUIPO, por ejemplo en TMview). Desde este entorno no se puede: la red no llega a esas webs. Registrar la marca cuesta dinero y queda fuera mientras rija D-08; el nombre se puede usar sin registrar, con el riesgo de que otro lo registre antes.

### D-07. Tipo de prototipo de la Fase 1 · `Aceptada` (2026-12-05)

- **Decisión:** opción A para decidir el diseño y B a partir de la Fase 2. Ya hay una primera muestra de estética (cuatro pantallas y la hoja de estilo) publicada como página privada, y te gusta.
- **Cambio (5 de diciembre de 2026):** pediste el APK «como si fuera la app final», así que se adelantó la opción B: [`app`](../../app/README.md) es un prototipo en Flutter con esa estética y la ruta R1 completa. La muestra HTML sigue sirviendo para decidir cambios de diseño antes de programarlos.
- **Opciones:**
  - **A.** Prototipo HTML interactivo publicado como página privada, para abrirlo en el móvil: rápido de iterar y sin coste.
  - **B.** Prototipo directamente en Flutter: reutilizable, pero más lento de iterar.
  - **C.** Figma: requiere tu cuenta y, en este entorno, la conexión con Figma falla ahora mismo.
- **Recomendación:** **A** para decidir el diseño y **B** a partir de la Fase 2.

### D-08. Tolerancia a gastos mínimos · `Aceptada` (2026-12-05): 0 € estrictos por ahora

- **Decisión:** 0 € estrictos. Se volverá a plantear solo cuando toque publicar (Google Play, plan comercial de voz).
- **Cambio (6 de diciembre de 2026):** decidiste pagar tú el plan Creator de ElevenLabs para grabar las rutas ([D-03](#d-03-voz-de-las-narraciones--aceptada-2026-12-05-elevenlabs)). Es el único gasto: la app sigue sin llamar a ningún servicio de pago, los audios van dentro, y todo lo demás sigue en 0 €.
- **Pregunta que se planteó:** ¿«sin gastos» significa 0 € estrictos o aceptas gastos únicos pequeños y justificados, como los 25 USD de la cuenta de Google Play cuando toque publicar?
- **Por qué importa:** cambia el plan de distribución del piloto (APK directo frente a Google Play con su prueba cerrada obligatoria).

### D-09. Cómo compilar la app de campo (APK) · `Aceptada` (2026-12-05)

- **Decisión:** el APK lo compila Claude en su entorno y te lo pasa para instalarlo en el móvil. Sin GitHub Actions ni otros servicios.
- **Cómo:** se añadió `dl.google.com` a la red del entorno, con tu aprobación, para descargar el SDK de Android, que es gratuito. El APK va firmado con la clave de depuración: sirve para instalarlo a mano, no para Google Play.
- **Estado:** GPS Lab 0.1.0 compilado y comprobado (firma, permisos y Android 7.0 o posterior). Falta instalarlo y probarlo en vuestros móviles.

### D-10. Qué ciudades van después de Córdoba · `Propuesta`, por decidir

- **Contexto:** pediste que la app no sea solo de Córdoba. El [catálogo](../../content/README.md) ya separa las temáticas (comunes) de las ciudades (solo contenido).
- **Propuesta:** Toledo, Granada y Sevilla, como candidatas de partida: cascos históricos que se recorren a pie y con leyendas conocidas. No están investigadas; la investigación dirá si hay historias con fuentes suficientes. Están en el catálogo como `propuesta` y la app las enseña como «próximas ciudades, por decidir».
- **Necesito:** que confirmes, cambies o quites ciudades, y cuál iría primero. Antes de añadir rutas de una ciudad hace falta su documento de investigación con fuentes, como el de Córdoba.

### D-11. Producción del sonido: música, ambiente y efectos · `Aceptada` (2026-12-06)

- **Contexto:** pediste contar las rutas de forma teatral, con música, ambiente, efectos y diálogos ([normas, §8.3](../content/editorial-guidelines.md#83-guion-sonoro-música-ambiente-efectos-y-diálogos)). Los guiones ya marcan cada sonido; falta decidir de dónde sale y cómo se mezcla.
- **Decisión (6 de diciembre de 2026):** te gusta el estilo de las dos muestras, la posada del Potro y «A la luz de los faroles». Todas las rutas llevarán su guion sonoro al grabarse. Por defecto, como en «Faroles»: ambiente bajo toda la ruta y efectos de lo que se cuenta, que cuestan poco; música de ElevenLabs generada una vez por atmósfera y reutilizada entre rutas, porque es cara; y diálogos con una voz por personaje donde el guion los tenga. Las bibliotecas libres quedan como alternativa si faltan créditos, después de comprobar su licencia.
- **Cómo se hace, sin coste:**
  - **Voces y diálogos:** ElevenLabs, como en D-03, con una voz por personaje. Los diálogos alargan el texto: las dos paradas de muestra tienen ahora la mitad más de palabras, y gastarían la mitad más de créditos.
  - **Ambientes y efectos:** generados con ElevenLabs (unos 3,3 créditos por segundo de sonido; la estimación que da el conector antes de generar marca seis veces más, pero lo cobrado es esto) o de bibliotecas de licencia libre, como Freesound. Antes de usar una biblioteca hay que comprobar su licencia, sus límites y si pide cuenta; desde aquí aún no lo he podido mirar.
  - **Música:** el conector de ElevenLabs ya genera música, pero es cara: 60 segundos cuestan 900 créditos. En la muestra se generó un minuto y se repite en bucle. La alternativa gratuita es música de licencia libre, con su crédito.
  - **Mezcla:** con ffmpeg, libre y gratuito, en el entorno de trabajo ([`mezcla.py`](../../tools/audio/escena/mezcla.py) para el Potro, [`faroles.py`](../../tools/audio/escena/faroles.py) para «A la luz de los faroles» y, desde «Crónica negra», [`ruta.py`](../../tools/audio/escena/ruta.py) para cualquier ruta, con el guion sonoro de cada una en un [plan](../../tools/audio/escena/planes/)). Sale un audio por parada, con la música y el ambiente por debajo de la voz y los efectos entre frases. La app lo reproduce como las grabaciones de ahora: el manifiesto da dónde empieza y acaba cada párrafo.
- **Mientras tanto:** la app lee las rutas con la voz del móvil, sin música, sin efectos y sin voces distintas para cada personaje.
- **Estado (6 de diciembre de 2026):** la leyenda de la [posada del Potro](../../content/cities/cordoba/tabernas/01-posada-del-potro.md) ya está mezclada y dentro de la app ([manifiesto](../../content/cities/cordoba/tabernas/audio/manifest.json)): 4 min 18 s, con 4 voces, música, tormenta, amanecer y 9 efectos, todo de ElevenLabs. Costó 3.942 créditos: 2.222 el narrador, 577 los personajes, 900 la música y 243 ambientes y efectos. Se generó una toma de cada pieza, sin repetir ninguna. Está comprobada midiendo niveles: la voz queda al menos 9 dB por encima del fondo en todos los párrafos. Falta escucharla en un móvil y en la calle. La otra muestra, la [fiesta de 1571 en la Corredera](../../content/cities/cordoba/navidad/02-la-navidad-de-1571.md), está sin grabar y ya no cabe este mes.
- **Estado de «A la luz de los faroles» (6 de diciembre de 2026):** grabada entera con Carmelo y mezclada ([manifiesto](../../content/cities/cordoba/faroles/audio/manifest.json)). Lleva ambiente de noche en todas las paradas; en la leyenda del Osario, la música del Potro, reutilizada, y un bramido y dos aullidos en silencios abiertos para ellos, sin mover la voz. Comprobada midiendo: cada corte entre párrafos cae en silencio de la voz y las cinco paradas quedan a unos -17 LUFS, como las de «Tabernas». Falta escucharla en un móvil y de noche en la calle.
- **Sonido adelantado (6 de diciembre de 2026):** con los últimos créditos gratuitos se generaron el ambiente y los efectos de [«Misión Malmuerta»](../../content/cities/cordoba/mision-malmuerta/sonido/sonido.json), [«Mayo»](../../content/cities/cordoba/mayo/sonido/sonido.json) y la fiesta de 1571 de [«Córdoba en Navidad»](../../content/cities/cordoba/navidad/sonido/sonido.json), una toma de cada uno: 345 créditos por 104 segundos de sonido. Se guardan en una carpeta `sonido` junto a los guiones, que la app no empaqueta, y se mezclan al grabar la voz. Están medidos (ninguno sale vacío ni cortado), pero nadie los ha escuchado todavía. Faltan la música de Navidad y la voz de las tres rutas.
- **Guion sonoro de las rutas de misterio de día (6 de diciembre de 2026):** escrito en «Crónica negra», «Calles con nombre de leyenda», «Tras el ángel custodio» y «Tesoros y enigmas», que ya tienen narrador (Carmelo) y se pueden grabar en cuanto haya créditos. Reutilizan la cuerda grave del Potro y la noche de «Faroles», y comparten un ambiente de día del casco antiguo. Falta generar ese ambiente, una música de asombro para las leyendas de milagros y doce efectos y ambientes de escena: unos 260 créditos de sonido y unos 450 de música, aparte de la voz. En «Crónica negra» la violencia no suena: la música se corta y se cuenta en silencio.
- **Estado de «Crónica negra» (6 de diciembre de 2026):** grabada entera con Carmelo y el plan Creator, y mezclada ([manifiesto](../../content/cities/cordoba/cronica-negra/audio/manifest.json), [plan de la mezcla](../../tools/audio/escena/planes/cronica-negra.json)). La cuerda grave del Potro, reutilizada, se corta antes de cada crimen; en el Alcázar, una puerta lejana y una cárcel en invierno; en la Puerta del Río, una multitud que se acerca, y una puerta que se cierra despacio con el río detrás. 6.064 créditos de voz y 217 de sonido; 23 de ellos fueron una primera puerta al río que casi no se oía y se cambió. Comprobada midiendo: cada corte entre párrafos cae en silencio de la voz y las cinco paradas quedan a unos -17 LUFS. Al probarla salió un fallo de la app: «Hasta aquí, la escena.» está en dos paradas y sonaba siempre la grabación de la segunda. Ya está arreglado: suena la de la parada en curso. Falta escucharla en un móvil y en la calle.
- **Estado de «Tras el ángel custodio» (6 de diciembre de 2026):** grabada entera con Carmelo y mezclada ([manifiesto](../../content/cities/cordoba/angel-custodio/audio/manifest.json), [plan de la mezcla](../../tools/audio/escena/planes/angel-custodio.json)). Con ella se generaron el ambiente de día del casco antiguo, que comparten las rutas de misterio de día, y la música de asombro para las leyendas de milagros (60 s, 900 créditos), las dos para reutilizar. En la leyenda de Roelas suenan la noche de «Faroles», unos caballos, un silencio total tras «Y desaparecieron» y el pozo de «Mayo». 4.584 créditos de voz y 994 de sonido y música. Comprobada midiendo, como «Crónica negra». Falta escucharla en un móvil y en la calle.
- **Estado de «Tesoros y enigmas» (6 de diciembre de 2026):** grabada entera con Carmelo y mezclada ([manifiesto](../../content/cities/cordoba/tesoros-y-enigmas/audio/manifest.json), [plan de la mezcla](../../tools/audio/escena/planes/tesoros-y-enigmas.json)). Un libro viejo se abre antes de la primera palabra y se cierra en el cierre; en el duelo de la Puerta de Gallegos, la noche de «Faroles» y tres choques de dagas, y la noche se corta para que el final de la escena vaya en silencio; la cuerda grave del Potro en la historia de Herrera y en la leyenda del Condenado, cortada en seco tras «estaba vacío»; y unas campanadas en la calle del Tesoro. El generador dio un solo toque de campana y la mezcla lo repite tres veces. Para el libro del principio, [`ruta.py`](../../tools/audio/escena/ruta.py) acepta ya un efecto en un segundo fijo, antes de la voz. 4.610 créditos de voz y 48 de efectos; ambiente, noche y música reutilizados. Comprobada midiendo, como «Crónica negra». Falta escucharla en un móvil y en la calle.
- **Estado de «Calles con nombre de leyenda» (6 de diciembre de 2026):** grabada entera y mezclada ([manifiesto](../../content/cities/cordoba/calles-con-leyenda/audio/manifest.json), [plan de la mezcla](../../tools/audio/escena/planes/calles-con-leyenda.json)). Narra Carmelo; Gonzalo Gustioz, el padre de los infantes de Lara, tiene voz propia: «Alejandro - Old, Deep & Wise Storyteller», de la biblioteca de ElevenLabs, castellano y mayor, con la voz temblorosa. La parada de la calle Cabezas son tres tomas (narrador, Gonzalo, narrador) unidas con silencio. En la Calleja del Pañuelo el ambiente se apaga tras «Escucha el agua» para que se oiga la fuente de verdad; la cuerda grave del Potro suena en las dos leyendas y se corta en seco tras las palabras de Gonzalo; un pergamino tras «que él no sabe leer», un carro bajo el Arco del Portillo y la noche de «Faroles» al final de las Siete Revueltas. 5.670 créditos de voz y 27 de efectos; ambiente, noche y música reutilizados. Comprobada midiendo, como las otras. Falta escucharla en un móvil y en la calle.
- **Estado de «Lo que se cuenta y lo que se sabe», R1 (6 de diciembre de 2026):** reescrita al estilo de las rutas de misterio, con un gancho al empezar cada parada y dos escenas, y grabada entera y mezclada ([manifiesto](../../content/cities/cordoba/pilot-r1/audio/manifest.json), [plan de la mezcla](../../tools/audio/escena/planes/pilot-r1.json)). Narra Carmelo. En la Malmuerta, el caballero («Danny») y el rey («Juanjo Relatos») tienen voz propia, y la parada son cinco tomas unidas con silencio. Carvajal, que es una persona real, no habla: su escena la cuenta el narrador. Ambiente de día en todo el paseo; la cuerda grave del Potro y una sala de piedra con antorchas en la escena del rey, cortadas en seco tras «morirás en ella»; un galope lejano tras la leyenda del tesoro; la noche de «Faroles», dos campanadas (la de «Tesoros y enigmas», repetida) y unos pasos que huyen en la escena de Carvajal; y un mercado de ganado en la plaza del Potro. 9.298 créditos de voz y 73 de efectos; ambiente, noche, música y campanada reutilizados. Comprobada midiendo, como las otras. Falta escucharla en un móvil y en la calle.
- **Estado de «Misión Malmuerta» (6 de diciembre de 2026):** grabada entera y mezclada ([manifiesto](../../content/cities/cordoba/mision-malmuerta/audio/manifest.json), [plan de la mezcla](../../tools/audio/escena/planes/mision-malmuerta.json)). Narra Elena, la voz provisional de En familia (D-03). Sin ambiente, porque la plaza ya suena: un toque de misión al empezar cada pista, el acierto al resolverla, un galope y un brillo de tesoro en la leyenda, monedas en las multas del juego, el toque de misterio con el nombre y una fanfarria final. Todo ese sonido se generó antes, con el plan gratuito. Dos párrafos empiezan con una risa (`[laughs]`): para que el corte no caiga en medio, [`ruta.py`](../../tools/audio/escena/ruta.py) empieza ya esos párrafos en la risa. 2.849 créditos de voz. Comprobada midiendo, como las otras. Falta escucharla en un móvil, en la calle y con niños.
- **Estado de «Mayo: cruces, patios y feria» (6 de diciembre de 2026):** grabada entera y mezclada ([manifiesto](../../content/cities/cordoba/mayo/audio/manifest.json), [plan de la mezcla](../../tools/audio/escena/planes/mayo.json)). Narra Alexis, la voz provisional de Temporada (D-03). Ambiente de mayo en un barrio de patios, muy bajo; el riego de la Regaora; en el paseo de la Victoria, una feria de ganado a lo lejos, el cubo del pozo en la leyenda y, tras «al recinto del Arenal», una feria de hoy que sigue, más baja, en el cierre largo; un remate de palmas al final de los dos cierres. Todo ese sonido se generó antes, con el plan gratuito. 3.204 créditos de voz. Comprobada midiendo, como las otras. Falta escucharla en un móvil y en la calle.
- **Estado de «Córdoba en Navidad» (6 de diciembre de 2026):** grabada entera y mezclada ([manifiesto](../../content/cities/cordoba/navidad/audio/manifest.json), [plan de la mezcla](../../tools/audio/escena/planes/navidad.json)). Narra Alexis, como «Mayo»; en la escena de 1571 hablan una abuela y su nieto (D-03). Solo esa parada lleva sonido, como pide el guion: una fanfarria al empezar y al acabar, la plaza llena de gente, tambores, arcabuces, cohetes y aplausos. La plaza y los efectos se generaron antes, con el plan gratuito; la fanfarria, al grabar, con el Creator (26,67 créditos). La escena son once tomas unidas con [`unir.py`](../../tools/audio/escena/unir.py). Alexis respira en algunas pausas: [`ruta.py`](../../tools/audio/escena/ruta.py) admite ahora, por bloque, umbrales de silencio más altos para no tomar esa respiración por voz. 3.385 créditos de voz. Comprobada midiendo, como las otras. Falta escucharla en un móvil y en la calle.
- **Qué cuesta así una ruta:** a este ritmo, una parada teatral de 4 minutos gasta unos 4.000 créditos, casi la mitad de un mes gratuito. Sin música generada, unos 3.000. Con el plan gratuito caben unas dos paradas así al mes, o tres sin música generada. Una ruta narrada con ambiente y algún efecto, reutilizando música, apenas cuesta más que la voz: en «A la luz de los faroles», 63 créditos de sonido sobre 3.356 de voz.

---

## Decisiones propuestas

Las aplico como base de trabajo salvo que las objetes.

| ID | Decisión | Motivo | Estado |
|---|---|---|---|
| ADR-001 | Flutter/Dart como tecnología de la app | Un código para Android e iOS, maduro y gratuito | Propuesta |
| ADR-002 | Sin backend en el MVP | Coste cero, privacidad y menos complejidad; el contenido va en paquetes | Propuesta |
| ADR-003 | Offline-first con paquetes de experiencia y mapa PMTiles incluido | Funciona sin cobertura y sin depender de servidores de mosaicos | Propuesta |
| ADR-004 | No usar los mosaicos de tile.openstreetmap.org | Su política prohíbe la descarga para uso sin conexión | Propuesta |
| ADR-005 | Motor de activación propio sobre el flujo de ubicación, sin geovallas del sistema | Límites de regiones en iOS y radios grandes en Android; necesitamos lógica de secuencia | Propuesta |
| ADR-006 | Servicio de ubicación en primer plano con permiso «mientras se usa», sin ubicación «siempre» | Menos fricción con las tiendas y con los usuarios; suficiente para un recorrido activo | Aplicada en GPS Lab y en el prototipo (validar en la Fase 0.5) |
| ADR-007 | No usar flutter_background_geolocation | Licencia de pago para producción | Propuesta |
| ADR-008 | Motores de activación y de rutas en Dart puro | Se prueban con trazas reales sin salir a la calle | Aplicada al motor de activación (Fase 0.5) |
| ADR-009 | Matriz de distancias y geometrías precalculadas con un motor de rutas libre local | Sin APIs de rutas en tiempo real ni costes | Propuesta |
| ADR-010 | Contenido como código: YAML/Markdown en el repositorio con validador y empaquetador | Versionado, revisable, gratis; Claude Code ayuda a redactar y validar | Propuesta |
| ADR-011 | Clasificación editorial y licencias obligatorias, comprobadas por el validador | Rigor y confianza como diferencial | Propuesta |
| ADR-012 | Sin IA generativa en tiempo de ejecución | Requisito de coste; el motor de rutas es determinista | Aceptada (requisito tuyo) |
| ADR-013 | AR progresiva (comparador, visor 3D, AR en superficie, AR geolocalizada) | Valor demostrable antes de invertir en la parte más cara e incierta | Propuesta |
| ADR-014 | Sin analítica ni rastreadores en el MVP | Privacidad y coste; feedback con formularios | Propuesta |
| ADR-015 | Fuentes tipográficas empaquetadas con licencia OFL | Funciona sin conexión; no envía peticiones a terceros | Aplicada en el prototipo |
| ADR-016 | Prueba de campo con una app desechable (GPS Lab), separada de la app del producto | Mide el GPS antes de diseñar pantallas; reutiliza el motor real sin condicionar la arquitectura de la app | Aplicada (Fase 0.5) |
| ADR-017 | Catálogo de varias ciudades: temáticas comunes en `catalog.json` y un `city.json` por ciudad ([formato](../../content/README.md)) | Añadir una ciudad es añadir contenido, sin tocar el código ni el diseño | Aplicada en la app 0.3.0 |
