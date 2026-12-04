# Modelo de datos (conceptual)

> Estado: **Diseñado (borrador conceptual)**; el esquema físico (tablas e índices) se definirá en la Fase 2 · Última actualización: 2026-12-04

## 1. Principios

1. **Separar el lugar físico de la historia.** Un lugar existe una vez; las historias que se cuentan en él son muchas.
2. **Reutilizar sin duplicar.** Una ruta referencia puntos de experiencia y episodios; no copia sus datos.
3. **Procedencia obligatoria.** Todo contenido narrativo declara su naturaleza editorial y sus fuentes; todo recurso multimedia declara su licencia.
4. **Contenido de solo lectura, versionado por paquete,** separado de los **datos del usuario** (lectura y escritura).
5. **Multiciudad e idiomas desde el principio:** todo cuelga de una ciudad y los textos y audios tienen variantes por idioma.
6. **Identificadores estables y legibles:** `cor.place.torre-malmuerta`, `cor.exp.leyendas-v1`.

## 2. Diagrama de entidades

```mermaid
erDiagram
  CITY ||--o{ ZONE : contiene
  ZONE ||--o{ PLACE : contiene
  PLACE ||--o{ EXPERIENCE_POINT : "se vive desde"
  THEME ||--o{ EXPERIENCE : clasifica
  EXPERIENCE ||--o{ STOP : "se compone de"
  STOP }o--|| EXPERIENCE_POINT : "ocurre en"
  STOP ||--o{ EPISODE : reproduce
  EXPERIENCE ||--o{ SEGMENT_WALK : "tramos entre paradas"
  EPISODE ||--o{ SCRIPT_SEGMENT : "se divide en"
  SCRIPT_SEGMENT }o--o{ STORY : cita
  STORY }o--o{ SOURCE : "se apoya en"
  STORY }o--|| PLACE : "trata sobre"
  EPISODE }o--o{ MEDIA_ASSET : usa
  MEDIA_ASSET ||--o| HISTORIC_PHOTO : "puede ser"
  MEDIA_ASSET ||--o| MODEL_3D : "puede ser"
  MODEL_3D ||--o{ AR_EXPERIENCE : "se muestra en"
  STOP ||--o{ INTERACTION : plantea
  INTERACTION ||--o{ HINT : ofrece
  INTERACTION ||--o{ CHOICE : "(decisión) ofrece"
  CHOICE }o--o{ EFFECT : provoca
  INTERACTION }o--o{ REWARD : otorga
  USER_PROFILE ||--|| PREFERENCES : tiene
  USER_PROFILE ||--o{ RUN : realiza
  RUN }o--|| EXPERIENCE : "recorre"
  RUN ||--o{ STOP_PROGRESS : registra
  USER_PROFILE ||--o{ DOWNLOAD : gestiona
  USER_PROFILE ||--o{ EARNED_REWARD : consigue
```

## 3. Entidades

### Geografía

| Entidad | Propósito | Atributos clave |
|---|---|---|
| **Ciudad** | Unidad de despliegue | id, nombre, zona horaria, idiomas, límites geográficos, paquete de mapa |
| **Zona** | Barrio o área (Judería, Axerquía…) | id, nombre, polígono, notas de convivencia (residencial, aglomeraciones) |
| **Lugar** | Elemento físico real (edificio, plaza, calle, muro) | id, nombre, coordenadas o geometría, referencia OSM opcional, épocas, estado (existe, desaparecido, parcial), horarios si tiene interior |
| **Punto de experiencia** | **Dónde se sitúa el usuario** para vivir algo de un lugar | id, lugar, punto de vista, radios de llegada y aproximación, dirección de la mirada, accesibilidad (escalones, pendiente, sombra), iluminación nocturna |

Un lugar puede tener varios puntos (dos fachadas, una vista lejana) y un punto puede usarse en muchas experiencias.

### Catálogo

| Entidad | Propósito | Atributos clave |
|---|---|---|
| **Temática** | Misterio, amor, Roma, Navidad… | id, nombre, tokens visuales (tinte), ambiente sonoro, puentes e intros genéricos (para el motor v1) |
| **Experiencia** | Lo que el usuario elige y recorre | id, tipo (narrativa, histórica, aventura, estacional), temática, duración y distancia, dificultad, disponibilidad (fechas, franjas, noche), público, idiomas, versión, naturaleza predominante, créditos |
| **Parada** | Experiencia × punto de experiencia | orden, opcional (para el motor v0), prioridad, dependencias, condiciones (ramificación), modo de activación |
| **Tramo** | Camino entre paradas | geometría, tiempo a pie, avisos (cruces, escalones, sin sombra), audio de tramo opcional |

### Contenido

| Entidad | Propósito | Atributos clave |
|---|---|---|
| **Relato** | Unidad editorial reutilizable sobre un lugar (un hecho, una leyenda) | id, lugar, **naturaleza editorial**, resumen, fuentes, **estado de verificación**, revisor, fecha |
| **Episodio** | Pieza que se reproduce en una parada, escrita para una experiencia concreta | id, tipo (intro, parada, tramo, cierre), duración, versiones (corta y larga), idioma, guion, audio, transcripción |
| **Segmento de guion** | Fragmento del episodio con **una sola naturaleza** | texto, naturaleza, relatos citados, marca verbal («Cuenta la leyenda…») |
| **Fuente** | Referencia documental | tipo (primaria, académica, divulgativa, tradición oral), cita completa, URL o archivo, fiabilidad, fecha de consulta |
| **Recurso multimedia** | Audio, imagen, vídeo, ilustración | archivo, autor, **licencia**, atribución, permisos, idioma, texto alternativo |
| **Fotografía histórica** | Especialización de recurso | fecha o época, archivo de origen, **punto de vista** (coordenadas y rumbo) para la refotografía, derechos |
| **Modelo 3D** | Reconstrucción | archivo glTF/USDZ, **nivel de evidencia** (documentada, parcial, hipotética, artística), fuentes, autor |
| **Experiencia AR** | Cómo se muestra un modelo | modelo, tipo de anclaje (ninguno, superficie, geoespacial), posición y orientación, requisitos de dispositivo |

### Interacción y juego

| Entidad | Propósito | Atributos clave |
|---|---|---|
| **Interacción** | Observación, acertijo, pregunta, búsqueda o decisión | tipo, enunciado, respuesta o validación, alternativa obligatoria, requiere estar detenido |
| **Pista** | Ayuda escalonada | orden, texto o audio, imagen |
| **Opción** | Elección dentro de una decisión | texto, efectos |
| **Efecto / condición** | Estado de la partida (flags) que habilita paradas o finales | clave, valor, operación |
| **Recompensa** | Sello, insignia o coleccionable | id, tipo, imagen, criterio |

### Usuario (local en el MVP)

| Entidad | Propósito | Atributos clave |
|---|---|---|
| **Perfil local** | Sin cuenta en el MVP | id local, idioma, fecha de creación |
| **Preferencias** | Ajustes y gustos | modo de activación, accesibilidad, ritmo, temáticas favoritas, modo sol |
| **Partida (Run)** | Un recorrido concreto de una experiencia | experiencia y versión, estado, parada actual, posición del audio, flags, hora de inicio y fin, parámetros del motor |
| **Progreso por parada** | Detalle de la partida | estado (pendiente, activa, completada, saltada), modo de activación usado, hora |
| **Descarga** | Paquete en el dispositivo | paquete, versión, tamaño, estado, suma de comprobación |
| **Recompensa obtenida** | Pasaporte | recompensa, partida, fecha |

## 4. Ejemplo de reutilización

La **Torre de la Malmuerta** (lugar `cor.place.torre-malmuerta`) tiene un punto de experiencia `cor.xp.malmuerta-plaza-colon`. Ese mismo punto aparece en:

- *Leyendas de Córdoba:* episodio sobre la leyenda que da nombre a la torre (segmentos «Leyenda»).
- *Córdoba medieval:* episodio sobre la construcción de la torre y su función defensiva (segmentos «Hecho documentado»).
- *Crónica negra histórica:* episodio sobre el suceso documentado que inspiró la leyenda (segmentos «Hecho documentado» e «Interpretación»).

Los tres episodios citan los mismos **relatos** y **fuentes**, pero cada uno está escrito para su experiencia. Ver [cordoba-research.md](../content/cordoba-research.md#torre-de-la-malmuerta-y-los-comendadores-de-córdoba).

## 5. Dónde vive cada dato

| Conjunto | Formato en desarrollo | Formato en el móvil | Escritura |
|---|---|---|---|
| Contenido | YAML/Markdown + recursos en `/content` | SQLite de solo lectura dentro del paquete | Solo en el proceso editorial |
| Mapa | Extracto de OSM | PMTiles | Solo en la compilación |
| Usuario | — | SQLite local | La app |
| (Fase 5) Cuentas y sincronización | — | Backend opcional | La app y el servidor |
