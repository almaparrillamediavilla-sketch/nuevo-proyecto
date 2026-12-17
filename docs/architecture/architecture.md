# Arquitectura tecnológica

> Estado: **Propuesto**, nada implementado · Fase 0 · Última actualización: 2026-12-04
> Detalle de geolocalización y audio: [geolocation.md](geolocation.md). Modelo de datos: [database.md](database.md). Registro de decisiones: [technical-decisions.md](../development/technical-decisions.md).

## 1. Principios

1. **Coste de operación cero:** sin servidor propio en el MVP, sin APIs de pago y sin claves secretas en la app (no hacen falta).
2. **Offline-first:** una experiencia descargada funciona completa sin conexión.
3. **Precalcular en el desarrollo, resolver en el móvil:** lo costoso (rutas peatonales, distancias, mosaicos de mapa) se calcula una vez con herramientas libres en el ordenador de desarrollo; el móvil solo combina datos ya preparados.
4. **Proveedores intercambiables:** mapa, almacenamiento y backend detrás de interfaces propias.
5. **Lógica crítica en Dart puro:** los motores de activación y de rutas no dependen de Flutter ni del sistema operativo, de modo que se prueban con trazas GPS grabadas sin salir a la calle.
6. **La ciudad es contenido, no código.**

## 2. Visión general

```mermaid
flowchart TB
  subgraph DEV["En el ordenador de desarrollo (gratis, sin servidores)"]
    C1[Contenido en el repositorio<br/>YAML/Markdown + audio + imágenes] --> V[Validador editorial y de esquema]
    V --> P[Empaquetador]
    OSM[Extracto de OpenStreetMap] --> T[Generador de mosaicos PMTiles]
    OSM --> R[Motor de rutas peatonales local<br/>para la matriz de distancias y geometrías]
    R --> P
    T --> PK
    P --> PK[Paquetes de experiencia<br/>+ paquete de mapa de la ciudad]
  end
  subgraph APP["App Flutter (Android / iOS)"]
    UI[Pantallas y design system] --> APPL[Casos de uso]
    APPL --> TE[Motor de activación<br/>Dart puro]
    APPL --> RE[Motor de rutas<br/>Dart puro]
    APPL --> AU[Servicio de audio]
    APPL --> LO[Servicio de ubicación]
    APPL --> REPO[Repositorio de contenido]
    REPO --> CDB[(Contenido: SQLite<br/>solo lectura)]
    APPL --> UDB[(Usuario: SQLite<br/>progreso, preferencias)]
    UI --> MAP[Mapa MapLibre + PMTiles local]
  end
  PK -->|MVP: incluidos en la app<br/>Fase 5: descarga| REPO
```

## 3. Pila tecnológica propuesta

Comprobado el 4 de diciembre de 2026. Las licencias de los paquetes se verificarán de nuevo al incorporarlos (ADR).

| Capa | Propuesta | Coste y licencia | Alternativa |
|---|---|---|---|
| App multiplataforma | Flutter / Dart | Gratis, código abierto | — |
| Estado y dependencias | Riverpod | Libre | Bloc |
| Base de datos local | SQLite mediante `drift` | Libre | `sqflite` |
| Mapa | `maplibre_gl` (MapLibre Native), que admite PMTiles y regiones sin conexión en Android e iOS ([docs](https://maplibre.org/flutter-maplibre-gl/advanced/pmtiles/)) | Libre | `flutter_map` (raster) |
| Mosaicos de mapa | **Extracto propio de la zona histórica en PMTiles, incluido en la app**, generado desde OpenStreetMap | 0 €. Datos ODbL: obligación de atribución | En línea: OpenFreeMap (sin clave ni límites declarados, pero «tal cual» y con condiciones que pueden cambiar; [ToS](https://openfreemap.org/tos/)) |
| ~~Mosaicos de openstreetmap.org~~ | **Descartado:** su política prohíbe la descarga para uso sin conexión ([política](https://operations.osmfoundation.org/policies/tiles/)) | — | — |
| Ubicación | `geolocator` + servicio en primer plano (Android) y modo de fondo «location» (iOS) | Libre | — |
| ~~flutter_background_geolocation~~ | **Descartado:** licencia de pago para versiones de producción ([repositorio](https://github.com/transistorsoft/flutter_background_geolocation)) | — | — |
| Audio | `just_audio` + `audio_service` + `audio_session` (segundo plano, pantalla bloqueada, botones de auriculares, interrupciones) | Libre | — |
| Rutas peatonales (en desarrollo) | Motor local (OSRM, Valhalla o GraphHopper) sobre el extracto de OSM | Libre, sin API | — |
| Visor 3D (Fase 4) | `model_viewer_plus` (glTF), que abre Scene Viewer o AR Quick Look para AR en superficie | Libre | — |
| AR nativa (Fase 4c) | ARCore / ARKit; la API geoespacial de ARCore tiene cuotas por proyecto ([cuotas](https://developers.google.com/ar/develop/c/geospatial/api-usage-quota)); **precio no confirmado** | Por verificar | Comparador fotográfico sin AR |
| Modelado 3D | Blender | Gratis (GPL; los modelos creados son tuyos) | — |
| Locución provisional | Piper TTS sin conexión. Atención: el código del nuevo repositorio está bajo GPL-3.0 y **cada voz tiene su propia licencia** | Gratis, con atribución | Voz humana (D-03) |
| Edición de audio | Audacity | Gratis | — |
| Backend | **Ninguno en el MVP.** Fase 5: evaluar Supabase Free (500 MB de base de datos, 1 GB de archivos, 5 GB de transferencia, pausa tras una semana sin actividad; [precios](https://supabase.com/pricing)) o alojamiento estático | 0 € con límites | PocketBase autoalojado |
| Compilación iOS | Mac propio o Codemagic (500 min/mes de macOS gratis en cuenta personal; [docs](https://docs.codemagic.io/billing/pricing/)) | 0 € con límites; publicar requiere 99 USD/año | Aplazar iOS (D-01) |
| Analítica y errores | **Ninguna en el MVP** (privacidad); feedback mediante formulario | 0 € | Evaluar en la Fase 5 |

## 4. Estructura del repositorio (propuesta para la Fase 2)

```
/app                      Aplicación Flutter (por funcionalidades)
  /lib/features/explore, experience, route_player, map, create, library, passport
  /lib/core               servicios de plataforma, navegación, errores
/packages
  /design_system          tokens, temas, componentes (con golden tests)
  /trigger_engine         motor de activación (Dart puro, pruebas con trazas)
  /route_engine           motor de rutas (Dart puro)
  /content_schema         tipos y validación del contenido
/tools/content_builder    CLI: valida, empaqueta y genera matrices de distancias
/tools/gps_lab            app de campo de la Fase 0.5 (ya existe)
/content/cities/cordoba   lugares, puntos, relatos, experiencias, fuentes, recursos
/docs                     esta documentación
```

## 5. Motor de rutas (sin IA generativa)

**Entradas:** temática, duración, punto de inicio y (opcional) final, ritmo, accesibilidad, lugares obligatorios y a evitar, preferencia «tranquila o completa».

**Proceso:**
1. **Filtrar** los puntos de experiencia que tienen contenido de esa temática, respetan las restricciones de accesibilidad y están disponibles en esa fecha y franja (estacionales, nocturnos).
2. **Puntuar** cada punto: interés editorial, encaje temático y calidad del contenido.
3. **Seleccionar y ordenar:** es un *problema de orientación* (maximizar el interés con un presupuesto de tiempo). Se resuelve con heurísticas clásicas (inserción voraz y mejora local tipo 2-opt), suficientes para decenas o cientos de puntos y rápidas en el móvil.
4. **Comprobar restricciones:** duración (caminar más escuchar), lugares obligatorios, final deseado, dependencias narrativas («B requiere A»).
5. **Componer la narrativa:** introducción y cierre de la temática, cápsulas en orden y **puentes** entre cápsulas.
6. **Explicar el resultado** en lenguaje natural mediante plantillas.

**Datos precalculados:** la matriz de tiempos a pie entre puntos y la geometría de los tramos se calculan en el ordenador de desarrollo con un motor de rutas local y viajan en el paquete. El móvil no necesita un servicio de rutas.

**Requisito sobre el contenido («narrativa modular»):** para que el motor funcione, el contenido de las rutas a medida se escribe como **cápsulas autocontenidas** (se entienden solas), con **puentes** genéricos por temática, versiones **corta y larga**, y dependencias declaradas.

| Versión | Qué hace | Fase |
|---|---|---|
| **v0** | Junta historias enteras de las rutas de autor para encajar la duración (ver abajo) | Hecho en la app 0.7.0 |
| **v1** | Compone experiencias desde cápsulas de toda la biblioteca | Fase 3 |

**Lo que hace el motor v0** ([`app/lib/core/routing`](../../app/lib/core/routing)): cada ruta de autor es un capítulo que no se parte, porque muchas paradas se apoyan en la anterior («Segunda capa», «El tercero es Maimónides»). Cada capítulo conserva su presentación y su cierre, y sus paradas, sus sellos y sus puntos marcados.

1. **Filtra** por temática. «Sorpréndeme» mezcla todas menos En familia y De temporada. Deja fuera las rutas a más de 3,5 km del centro, como Medina Azahara.
2. **Elige con inserción voraz** la historia y el hueco con más interés por minuto añadido mientras quepa en el tiempo pedido más 5 minutos. Las historias no escuchadas puntúan más, las que repiten sitio (paradas a menos de 60 m) menos, y las ya escuchadas enteras solo entran si no cabe ninguna nueva.
3. **Ordena** probando todas las permutaciones (hasta 7 historias) para caminar lo menos posible.
4. **Añade las paradas opcionales** si queda tiempo.
5. **Explica** con plantillas qué eligió, desde dónde empieza, qué dejó fuera y por qué.

**Cómo estima el tiempo:** suma la escucha (lo que duran las grabaciones o, sin ellas, 150 palabras por minuto), un minuto para mirar en cada parada y el camino. El camino es el más corto a pie por las calles entre los puntos de [`places.json`](../../content/README.md#citiesciudadplacesjson): los metros entre paradas vienen precalculados en [`map.json`](../../content/README.md#citiesciudadmapjson) y el tramo desde la salida se calcula en el móvil con el mismo mapa (ADR-019). Sin mapa, la distancia en línea recta más un 35 %. Se anda a 3,5, 4,3 o 5 km/h según el ritmo.
| v2 (opcional) | IA generativa externa **opcional** para redactar transiciones o explicaciones, nunca necesaria para funcionar | Futuro, con tu aprobación y coste evaluado |

## 6. Estrategia offline-first

- **Paquete de ciudad:** mapa PMTiles de la zona histórica y datos comunes (lugares, puntos). Se comparte entre experiencias.
- **Paquete de experiencia:** manifiesto (versión, sumas de comprobación, tamaño), contenido en SQLite, audio (AAC mono para voz), imágenes (WebP) y créditos.
- **MVP:** los paquetes de las rutas piloto **se incluyen en la instalación**, así que no hace falta alojamiento. El paso «Descargar» de la interfaz se reduce a preparar y verificar.
- **Fase 5:** descarga desde alojamiento estático, con reanudación y comprobación de integridad.
- El progreso del usuario se guarda siempre en local; la sincronización es opcional y futura.

## 7. Viabilidad técnica por funcionalidad

| Funcionalidad | Viabilidad | Complejidad | Coste | Riesgo principal | Fase |
|---|---|---|---|---|---|
| Explorar y fichas | Alta | Baja | 0 | — | MVP |
| Mapa sin conexión | Alta | Media | 0 | Diseño del estilo de mapa | MVP |
| Activación por ubicación | Media-alta | Alta | 0 | Precisión GPS en callejas | MVP |
| Audio en segundo plano y con pantalla bloqueada | Alta | Media | 0 | Diferencias entre Android e iOS | MVP |
| Recuperación tras interrupción | Alta | Media | 0 | Cierre de la app por el sistema | MVP |
| Motor de rutas v0 | Alta | Baja-media | 0 | — | MVP |
| Motor de rutas v1 | Media | Media técnica, **alta editorial** | 0 | Coherencia narrativa | 3 |
| Retos, pistas y decisiones | Alta | Media | 0 | Coste de escribir contenido ramificado | 3 |
| Comparador pasado/presente | Alta | Baja | Derechos de imagen | Licencias de las fotografías | 3 |
| Visor 3D | Alta | Media | 0 | Tiempo de modelado | 4a |
| AR en superficie (visores del sistema) | Media-alta | Baja-media | 0 | Compatibilidad de dispositivos | 4b |
| AR geolocalizada | Baja-media | Alta | Por verificar | Precisión en calles estrechas; cuotas | 4c |
| Locución con TTS libre | Media | Baja | 0 | Calidad percibida de la voz | Decisión D-03 |
| IA generativa en tiempo real | Excluida por requisito | — | De pago | — | — |
| Varias ciudades | Alta si el modelo se diseña ahora | Baja | 0 | — | 5 |
| Cuentas y sincronización | Alta | Media | Planes gratuitos con límites | Pausa y límites de los planes gratuitos | 5 |

## 8. Seguridad y privacidad

- **La ubicación no sale del dispositivo.** No hay servidor que la reciba.
- Sin cuentas, rastreadores ni SDK de publicidad o analítica en el MVP.
- **Sin claves secretas en el cliente:** la arquitectura del MVP no necesita ninguna. Si en el futuro hay backend, solo claves públicas con reglas de acceso en el servidor.
- Permisos mínimos: ubicación «mientras se usa», servicio en primer plano y notificaciones. La cámara solo en la Fase 4.
- Política de privacidad obligatoria para las tiendas; borrado local de datos desde Ajustes.
- Público infantil (familias): al no recoger datos personales, el cumplimiento es mucho más sencillo.

## 9. Pruebas (estrategia; el detalle irá en `testing.md`, Fase 2)

- **Unitarias** de los motores de activación y de rutas, incluida la reproducción de **trazas GPS reales** grabadas en Córdoba (Fase 0.5).
- **Golden tests** de componentes del design system.
- **Widget e integración** de los flujos J1, J2 y J5.
- **Validación de contenido** automática en cada cambio (esquema, naturaleza editorial, fuentes, licencias).
- **Protocolo de campo** con métricas de activación, batería y finalización.

## 10. Limitaciones del entorno de desarrollo

- Claude Code puede escribir el código, la documentación y las pruebas. **Comprobado en la Fase 0.5:** en este entorno se instalan Flutter y Dart y se ejecutan `dart test`, `flutter analyze` y `flutter test`. Desde el 5 de diciembre de 2026 el entorno permite descargar el SDK de Android y compila el APK de GPS Lab (ver D-09).
- **No puede** ejecutar la app en un móvil real ni caminar por Córdoba. Las pruebas en dispositivo y en campo las harás tú (o quien designes) con un ordenador con Flutter y un móvil Android; para iOS hace falta un Mac o Codemagic.
