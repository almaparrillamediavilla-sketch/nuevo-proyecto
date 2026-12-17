# Andamira

Aplicación móvil que convierte los paseos por una ciudad en experiencias narrativas: historias que se activan al llegar a cada lugar, que enseñan a mirar la ciudad y que separan con honestidad lo documentado de lo legendario. Ciudad piloto: **Córdoba (España)**; el catálogo está preparado para añadir más ciudades ([D-10](docs/development/technical-decisions.md#d-10-qué-ciudades-van-después-de-córdoba--propuesta-por-decidir)).

> **Estado del proyecto:** Fase 0.5, validaciones de bajo coste. Hay documentación, código de prueba (motor de activación y app de campo GPS Lab) y un prototipo de la app con la ruta piloto; **todavía no hay app del producto.**

## Documentación

| Documento | Contenido |
|---|---|
| [Visión](docs/product/vision.md) | Concepto (la ciudad como palimpsesto), propuesta de valor, diferenciales, principios |
| [Product brief](docs/product/product-brief.md) | Público, casos de uso, competencia, negocio, alcance del MVP, riesgos y costes |
| [Personas](docs/product/personas.md) | Proto-personas por validar |
| [Flujos de usuario](docs/product/user-journeys.md) | Descubrir, recorrer, observar, crear, recuperarse de interrupciones, terminar |
| [Hoja de ruta](docs/product/roadmap.md) | Fases 0 a 5 con criterios de aceptación |
| [Gamificación](docs/product/gamification.md) | Investigación y diseño del pasaporte como colección: sellos de ruta, temáticas y niveles |
| [Navegación](docs/ux-ui/navigation.md) | Arquitectura de información y modo recorrido |
| [Sistema de diseño](docs/ux-ui/design-system.md) | Dirección artística, tokens, paletas, tipografía, accesibilidad |
| [Arquitectura](docs/architecture/architecture.md) | Pila gratuita, módulos, motor de rutas, offline, viabilidad, privacidad |
| [Modelo de datos](docs/architecture/database.md) | Entidades y relaciones |
| [Geolocalización y audio](docs/architecture/geolocation.md) | Motor de activación tolerante al error del GPS |
| [Normas editoriales](docs/content/editorial-guidelines.md) | Clasificación obligatoria, fuentes, temas sensibles |
| [Investigación de Córdoba](docs/content/cordoba-research.md) | Rutas candidatas y estado de verificación |
| [Registro de decisiones](docs/development/technical-decisions.md) | Decisiones pendientes y propuestas |
| [Protocolo de campo](docs/development/field-test-protocol.md) | Prueba del GPS en Córdoba: preparación, recorridos, análisis y hallazgos previos |
| [Plan de la prueba de contenido](docs/product/content-test-plan.md) | Prueba de los guiones con 5–8 personas: procedimiento, entrevista y criterios |

## Código y contenido

| Carpeta | Qué es | Estado |
|---|---|---|
| [`packages/trigger_engine`](packages/trigger_engine) | Motor de activación en Dart puro, formato de trazas y CLI `replay` para analizarlas | Implementado; probado con trazas sintéticas |
| [`tools/gps_lab`](tools/gps_lab/README.md) | App Android mínima para grabar trazas en la calle | Implementado y compilado (APK 0.1.0); probado con GPS simulado; sin ejecutar aún en un móvil |
| [`app`](app/README.md) | Prototipo de la app con el aspecto de la final: catálogo de rutas por temáticas, fichas, modo recorrido con voz grabada (ElevenLabs), llegadas por GPS y pasaporte | Implementado y compilado (APK 0.5.4); pruebas automáticas en verde; sin ejecutar aún en un móvil |
| [`tools/audio`](tools/audio/align_paragraphs.py) | Cortes entre párrafos de las grabaciones cuando ElevenLabs no da los tiempos | Probado en los 3 bloques con tiempos de ElevenLabs: error máximo de 0,06 s |
| [`content`](content/README.md) | Catálogo: 6 temáticas comunes, Córdoba con 20 rutas, todas con guiones en borrador, y 3 ciudades propuestas | Rutas y lugares sacados de la investigación de Córdoba; ver el estado de cada lugar en su ficha |
| [`content/cities/cordoba/pilot-r1`](content/cities/cordoba/pilot-r1/README.md) | Guiones de 4 paradas de la ruta R1 para la prueba de contenido; las otras 19 rutas están en carpetas hermanas | Borrador con fuentes; sin revisar; solo R1 tiene una grabación provisional |

## Estados de las funcionalidades

Para no confundir intención con realidad, todo se marca con uno de estos estados:

| Estado | Significado |
|---|---|
| **Propuesto** | Idea documentada, pendiente de aprobación |
| **Diseñado** | Especificado (flujos, reglas, modelo) |
| **Prototipado** | Existe un prototipo no productivo |
| **Implementado** | Existe código en el repositorio |
| **Probado** | Pasa pruebas automatizadas o manuales documentadas |
| **Validado** | Probado con usuarios reales en la ciudad |

## Principios no negociables

- Coste de operación cero en la primera etapa: nada de pago sin aprobación explícita.
- Offline-first: una experiencia descargada funciona sin conexión.
- Rigor editorial: ningún contenido se presenta como lo que no es.
- Seguridad del peatón: nada esencial obliga a mirar la pantalla mientras se camina.
