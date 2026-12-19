# Contenido

Todo lo que cuenta la app está aquí, como texto versionado (ADR-010). La app no lleva nada de una ciudad concreta en el código: lo lee de estos ficheros.

```
content/
├── catalog.json            temáticas comunes y lista de ciudades
├── photos/                 portadas: photos.json y las fotos
├── intro/audio/            la intro de la primera vez: intro.mp3 y manifest.json (escenas y tiempos)
└── cities/
    └── <ciudad>/
        ├── city.json       rutas de la ciudad y su estado
        └── <guiones>/      guiones y audios de una ruta que se puede recorrer
```

## `catalog.json`

- **`themes`**: las temáticas, iguales en todas las ciudades. Cada una tiene `id`, `name`, `pitch` (una frase) y `color` (un tinte de la paleta: `lila`, `amarillo`, `coral`, `lima`, `celeste` o `menta`; ver el [sistema de diseño](../docs/ux-ui/design-system.md#4-color)).
- **`cities`**: `id` (el nombre de su carpeta), `name`, `region`, `center` (`lat` y `lon` del centro de la ciudad, de su artículo de Wikipedia en español, para elegir la más cercana a quien usa la app) y `status`:
  - `activa`: tiene `city.json` y aparece en la app;
  - `propuesta`: candidata sin contenido; la app la enseña como «próxima ciudad, por decidir».

## `cities/<ciudad>/city.json`

- `tagline`: la frase de la ciudad en Explorar.
- `research`: el documento de investigación del que salen las rutas.
- `routes`: cada ruta tiene:
  - `id`, `title`, `theme` (un `id` de `catalog.json`) y `pitch`;
  - `status`: `disponible`, `en-preparacion`, `investigacion` o `idea`;
  - `places`: lugares candidatos, cada uno con `name`, `check` (`contrastado`, `pendiente` o `por-investigar`, como en la [investigación de Córdoba](../docs/content/cordoba-research.md)) y `note` opcional;
  - opcionales: `scripts` (carpeta de guiones; obligatoria si está `disponible`), `minutes` (texto, puede ser estimado), `cover` (el `id` de su foto en `photos/photos.json`) y `sensitive` (aviso de temas delicados, [normas editoriales §7](../docs/content/editorial-guidelines.md)).

La app rechaza el catálogo si una ruta repite `id`, usa una temática que no existe o un estado desconocido, o está `disponible` sin guiones. Lo comprueba [`catalog_test.dart`](../app/test/catalog_test.dart) con estos mismos ficheros.

## Añadir una ciudad

1. Añadirla a `catalog.json` como `propuesta`.
2. Crear `cities/<id>/city.json` con sus rutas en estado `idea` o `investigacion`, a partir de un documento de investigación con fuentes. Mientras es `propuesta`, la app no lo lee y `sync_content.dart` no lo copia; `catalog_test.dart` lo lee como si estuviera activa para que no tenga errores. Granada está en este paso ([investigación](../docs/content/granada-research.md)), con cuatro rutas escritas y sus puntos y su mapa ya preparados; [`city_map_test.dart`](../app/test/city_map_test.dart) comprueba que el móvil calcula por sus calles los mismos metros que el mapa.
3. Pasarla a `activa`. Sus rutas aparecen en Explorar con la ficha de lo que se está preparando.

## Rutas que se pueden recorrer

Una ruta `disponible` se recorre en la app con los guiones de su carpeta `scripts`: un `README.md` con el título entre «», el recorrido y las fuentes, y un archivo por parada con el formato del piloto ([`pilot-r1`](cities/cordoba/pilot-r1/README.md)). Hasta que se graba, la app la lee con la voz del móvil. [`content_test.dart`](../app/test/content_test.dart) comprueba cada ruta con guiones, de todas las ciudades: paradas, segmentos, duraciones y que cada fuente citada exista. La duración estimada de cada parada se calcula con [`tools/content/durations.py`](../tools/content/durations.py).

## `cities/<ciudad>/places.json`

Un punto aproximado por parada (`lat`, `lon`), que usa el creador de rutas para medir distancias y tiempos a pie. Sale de las coordenadas del artículo de Wikipedia en español del lugar (`ref`). Si no hay artículo del sitio exacto, lleva `near: true` y las de un lugar cercano que nombra el guion. Si el artículo no tiene coordenadas o da otro sitio (la Puerta de Bib-Rambla de Granada está hoy reconstruida en el bosque de la Alhambra), el punto sale de OpenStreetMap a través de Overture Maps y `src` dice de dónde. En el recorrido, la app lo usa para avisar al acercarse y, al llegar (radio de 50 m, 80 m con `near`), empezar la parada o preguntar, según el ajuste «Empezar cada parada al llegar». Las pruebas comprueban que cada parada de una ruta disponible tiene su punto.

## `cities/<ciudad>/map.json`

Mapa de calles de la zona de las rutas, para dibujarlas y medir el camino a pie. No se edita a mano: lo escribe [`tools/maps/build_city_map.py`](../tools/maps/build_city_map.py), que explica el formato, con datos abiertos de [Overture Maps](https://overturemaps.org) leídos sin cuenta ni clave: calles, río y usos del suelo de OpenStreetMap (ODbL) y edificios de OpenStreetMap y del IGN (CC BY 4.0). Lleva las calles por las que se puede andar (sin autovías ni tramos prohibidos a pie), el agua, las zonas verdes, las plazas, los edificios y los metros a pie entre todas las paradas de `places.json`. El móvil calcula con las mismas reglas el camino desde una salida cualquiera; [`city_map_test.dart`](../app/test/city_map_test.dart) comprueba que los dos dan lo mismo. Hay que volver a generarlo cuando cambia `places.json`.

## `photos/`

`photos.json` lista cada foto con `id`, `file`, `title` (qué se ve), `author`, `license` y `source` (su página en Wikimedia Commons). Solo se aceptan licencias que permiten el uso con atribución: CC BY, CC BY-SA, CC0 o dominio público, sin cláusulas NC ni ND. La app muestra el crédito bajo cada portada y en «Créditos de las fotos». Las fotos se guardan a unos 1000 px de lado.

La app no lee `content/` directamente: `dart run tool/sync_content.dart`, desde `app/`, lo copia a `app/assets/content/` antes de compilar.
