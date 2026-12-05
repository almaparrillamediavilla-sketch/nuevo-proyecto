# Contenido

Todo lo que cuenta la app está aquí, como texto versionado (ADR-010). La app no lleva nada de una ciudad concreta en el código: lo lee de estos ficheros.

```
content/
├── catalog.json            temáticas comunes y lista de ciudades
└── cities/
    └── <ciudad>/
        ├── city.json       rutas de la ciudad y su estado
        └── <guiones>/      guiones y audios de una ruta que se puede recorrer
```

## `catalog.json`

- **`themes`**: las temáticas, iguales en todas las ciudades. Cada una tiene `id`, `name`, `pitch` (una frase) y `color` (un tinte de la paleta: `lila`, `amarillo`, `coral`, `lima`, `celeste` o `menta`; ver el [sistema de diseño](../docs/ux-ui/design-system.md#4-color)).
- **`cities`**: `id` (el nombre de su carpeta), `name`, `region` y `status`:
  - `activa`: tiene `city.json` y aparece en la app;
  - `propuesta`: candidata sin contenido; la app la enseña como «próxima ciudad, por decidir».

## `cities/<ciudad>/city.json`

- `tagline`: la frase de la ciudad en Explorar.
- `research`: el documento de investigación del que salen las rutas.
- `routes`: cada ruta tiene:
  - `id`, `title`, `theme` (un `id` de `catalog.json`) y `pitch`;
  - `status`: `disponible`, `en-preparacion`, `investigacion` o `idea`;
  - `places`: lugares candidatos, cada uno con `name`, `check` (`contrastado`, `pendiente` o `por-investigar`, como en la [investigación de Córdoba](../docs/content/cordoba-research.md)) y `note` opcional;
  - opcionales: `scripts` (carpeta de guiones; obligatoria si está `disponible`), `minutes` (texto, puede ser estimado) y `sensitive` (aviso de temas delicados, [normas editoriales §7](../docs/content/editorial-guidelines.md)).

La app rechaza el catálogo si una ruta repite `id`, usa una temática que no existe o un estado desconocido, o está `disponible` sin guiones. Lo comprueba [`catalog_test.dart`](../app/test/catalog_test.dart) con estos mismos ficheros.

## Añadir una ciudad

1. Añadirla a `catalog.json` como `propuesta`.
2. Crear `cities/<id>/city.json` con sus rutas en estado `idea` o `investigacion`, a partir de un documento de investigación con fuentes.
3. Pasarla a `activa`. Sus rutas aparecen en Explorar con la ficha de lo que se está preparando.

**Límite actual:** la app solo sabe reproducir la ruta piloto R1 ([`pilot-r1`](cities/cordoba/pilot-r1/README.md)). Para que una segunda ruta se pueda recorrer, el cargador tiene que seguir el campo `scripts` en lugar de la carpeta fija del piloto.
