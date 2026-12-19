# Ruta «Misión Malmuerta»

La versión juego de la Torre de la Malmuerta, para ir con niños y niñas de unos 7 a 12 años. Cada parada es una pista: contar los lados de la torre, encontrar la lápida, descubrir quién la pagó y decidir qué es leyenda y qué está escrito. Todo en el mismo sitio, en unos 20 minutos. Tono de **aventura**, con energía ([normas, §8.2](../../../../docs/content/editorial-guidelines.md#82-contar-no-leer)).

Usa los mismos datos y fuentes que la parada de la torre en la [ruta piloto](../pilot-r1/01-torre-de-la-malmuerta.md), ya contrastados allí. La leyenda del caballero celoso se menciona sin el crimen: aquí no se cuenta ninguna muerte.

**Seguridad:** la torre está junto a calles con tráfico. El guion pide a los adultos elegir un sitio seguro desde el que mirar y no cruzar para ver mejor la lápida.

**Estado:** guiones en `borrador`, sin revisar ni probar sobre el terreno ni con niños. Grabada con ElevenLabs ([manifiesto de audio](audio/manifest.json)): toque de misión al empezar cada pista, acierto, galope y brillo del tesoro en la leyenda, monedas, toque de misterio y fanfarria final. Falta escucharla en un móvil y en la calle.

## Recorrido

| # | Archivo | Parada | Modo |
|---|---|---|---|
| 0 | [00-presentacion.md](00-presentacion.md) | La misión | Manual |
| 1 | [01-pista-los-lados.md](01-pista-los-lados.md) | Pista 1: los lados de la torre | Manual |
| 2 | [02-pista-la-lapida.md](02-pista-la-lapida.md) | Pista 2: la lápida del arco | Manual |
| 3 | [03-pista-quien-pago.md](03-pista-quien-pago.md) | Pista 3: quién pagó la torre | Manual |
| 4 | [04-cierre.md](04-cierre.md) | Misión cumplida | — |

Todas las pistas se escuchan delante de la torre: no hay tramos. Todas son manuales, para que cada familia avance a su ritmo.

## Voces

Narra Elena, una voz de jefa de misión, divertida y cómplice. Es la voz provisional de En familia ([D-03](../../../../docs/development/technical-decisions.md#d-03-voz-de-las-narraciones--aceptada-2026-12-05-elevenlabs)). Sin personajes.

Suenan un toque de misión al empezar cada pista, un acierto, un toque de misterio, una fanfarria final y los efectos de la leyenda. Sin ambiente: la plaza ya suena. Nada que dé miedo (§8.3). Los sonidos se generaron antes que la voz, con el plan gratuito ([sonido](sonido/sonido.json)).

## Fuentes

Las mismas de la parada de la torre en la ruta piloto, con sus mismos identificadores (ver la [tabla completa](../pilot-r1/README.md#fuentes)). Consultadas el 5 de diciembre de 2026.

| ID | Fuente | Tipo | Cómo se consultó |
|---|---|---|---|
| F1 | Jaén González, P. J. (2009). «Estudio sobre la torre de la Malmuerta: ¿historia o leyenda? Aplicaciones didácticas para alumnos de 2º de Bachillerato». *Revista digital CSI-CSIF*, nº 21, agosto de 2009. ISSN 1988-6047. [PDF](https://archivos.csif.es/archivos/andalucia/ensenanza/revistas/csicsif/revista/pdf/Numero_21/PEDRO%20JACINTO_JAEN_GONZALEZ01.pdf) | Artículo docente; transcribe la inscripción a partir de F11 | Leída completa |
| F5 | Turismo de Córdoba. «The Malmuerta Tower». [Enlace](https://turismodecordoba.org/the-malmuerta-tower) | Institucional divulgativa | Leída |
| F11 | Ramírez de Arellano, T. *Paseos por Córdoba, ó sean apuntes para su historia*. Córdoba: Imprenta de R. Arroyo, 1873-1877, 3 vols. Digitalizados por la Boston Public Library: [vol. 1](https://archive.org/details/paseosporcrdobas01ramr), [vol. 2](https://archive.org/details/paseosporcrdobas02ramr), [vol. 3](https://archive.org/details/paseosporcrdobas03ramr) | Testimonio del siglo XIX y recopilación de tradiciones; casi nunca cita documentos | Leídos en el texto digitalizado (OCR) los pasajes citados: vol. 1, pp. 185-189; vol. 2, pp. 218-219, 299 y 316; vol. 3, pp. 138-147 y 156-158 |

Aquí solo se usan las páginas de F11 sobre la torre: vol. 1, pp. 185-189.
