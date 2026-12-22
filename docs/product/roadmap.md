# Hoja de ruta

> Estado: **Propuesto**, pendiente de tu revisión · Última actualización: 2026-12-04
> No incluye fechas: dependen de tu disponibilidad y de las decisiones pendientes ([technical-decisions.md](../development/technical-decisions.md#decisiones-pendientes)). Cada fase termina en una **puerta de validación**: no se avanza sin cumplir sus criterios.

| Fase | Nombre | Estado |
|---|---|---|
| 0 | Definición del producto | **En curso** (este entregable) |
| 0.5 | Validaciones de bajo coste | Propuesta |
| 1 | Diseño UX/UI y prototipo | Pendiente |
| 2 | MVP | Pendiente |
| 3 | Experiencias interactivas y rutas a medida | Pendiente |
| 4 | 3D y realidad aumentada | Pendiente |
| 5 | Escalabilidad | Pendiente |

---

## Fase 0. Definición del producto

- **Objetivo:** acordar qué construimos primero y por qué.
- **Tareas:** visión, público, competencia, riesgos, arquitectura gratuita, alcance del MVP, navegación, flujos, dirección artística e investigación inicial de Córdoba.
- **Entregables:** documentación en `docs/`.
- **Criterios de aceptación:** has revisado los documentos y tomado las decisiones D-01 a D-08.
- **Riesgos:** decidir sin datos de usuarios, que es lo que corrige la Fase 0.5.

## Fase 0.5. Validaciones de bajo coste (recomendada)

Antes de diseñar pantallas conviene comprobar dos supuestos que podrían cambiar el producto. Ambas pruebas cuestan 0 €.

**A. Prueba técnica de GPS en campo**
- **Objetivo:** medir la precisión real del GPS en la Judería y la Axerquía y probar el motor de activación.
- **Tareas:** una app Flutter mínima, sin diseño, que registra trazas GPS y aplica las reglas de activación de [geolocation.md](../architecture/geolocation.md); recorrer 2 itinerarios a distintas horas con al menos 1 móvil Android (mejor 2 de gamas distintas).
- **Entregables:** trazas reales (que servirán para las pruebas automáticas), informe de precisión y ajuste de los radios por defecto.
- **Criterios de aceptación:** al menos el 90 % de las paradas se detectan correctamente, automáticamente o con confirmación; ninguna se activa repetida ni fuera de orden; consumo de batería medido.
- **Riesgo que reduce:** el más alto del proyecto.
- **Estado:** motor y app de campo implementados y probados con datos simulados; APK compilado; falta instalarlo en un móvil y recorrer las rutas (las recorréis tú y tu pareja, D-02). Procedimiento en el [protocolo de campo](../development/field-test-protocol.md).

**B. Prueba de contenido con un prototipo de baja fidelidad**
- **Objetivo:** comprobar si las historias enganchan antes de programar nada.
- **Tareas:** escribir y locutar 3 o 4 paradas de una ruta piloto; recorrerlas con 5 a 8 personas usando solo los audios en el móvil y un mapa sencillo; entrevista breve al final.
- **Entregables:** informe de hallazgos y ajustes al estilo editorial.
- **Criterios de aceptación:** la mayoría de participantes recordaría y recomendaría la experiencia; identificamos qué funciona: duración, tono, voz, observación.
- **Estado:** guiones de 4 paradas de R1 en borrador, con fuentes y comprobaciones pendientes ([piloto R1](../../content/cities/cordoba/pilot-r1/README.md)); [plan de la prueba](content-test-plan.md) propuesto. Falta cerrar las comprobaciones, decidir la voz (D-03), grabar y recorrer.

## Fase 1. Diseño UX/UI y prototipo

- **Objetivo:** definir cómo se ve y se siente el producto antes de programar la versión definitiva.
- **Tareas:** arquitectura de información definitiva; dos rutas de moodboard para elegir; tokens de diseño (color, tipografía, espaciado, movimiento) con contraste verificado; componentes clave; pantallas principales en ambos registros (exploración y aventura); un prototipo navegable.
- **Entregables:** `design-system.md` completo, `screen-specifications.md`, `accessibility.md` y un prototipo navegable (propuesta: HTML interactivo publicado como página privada para verlo en el móvil; ver D-07).
- **Criterios de aceptación:** apruebas la dirección visual; el flujo J1→J2→J6 se completa en el prototipo sin explicaciones; los contrastes cumplen WCAG 2.2 AA.
- **Riesgos:** caer en una estética genérica; diseñar pantallas que no funcionan con la pantalla apagada.
- **Pruebas:** 5 pruebas de usabilidad del prototipo, aunque sean informales.

## Fase 2. MVP

Se divide en tres bloques para poder validar por partes.

**2a. Núcleo del recorrido**
- Proyecto Flutter modular; motor de activación y motor de rutas v0 en Dart puro con pruebas; servicio de ubicación en primer plano; audio en segundo plano con controles en la pantalla bloqueada; persistencia y recuperación; mapa sin conexión (PMTiles).
- **Aceptación:** una ruta de prueba se completa de principio a fin con la pantalla apagada; las pruebas que reproducen trazas reales pasan; la recuperación funciona tras forzar el cierre de la app.

**2b. Contenido piloto y empaquetado**
- Esquema del contenido, validador editorial y empaquetador; 2 rutas piloto completas (D-05).
- **Aceptación:** el validador rechaza contenido sin naturaleza editorial ni fuentes; las rutas superan la revisión editorial.

**2c. Experiencia completa y prueba con usuarios**
- Explorar, ficha, biblioteca, preparación, observación simple, pasaporte básico, accesibilidad, gestión de errores.
- **Aceptación:** de 10 a 20 personas completan una ruta en Córdoba; más del 80 % termina la ruta; ningún fallo bloqueante; feedback documentado.

- **Riesgos de la fase:** el alcance (cortar funciones antes que calidad); la producción de audio.
- **Pruebas:** unitarias (motores), de widgets, *golden tests* de componentes, integración en dispositivo y protocolo de campo.

## Fase 3. Experiencias interactivas y rutas a medida

- **Objetivo:** añadir la capa de juego y la personalización completa.
- **Tareas:** retos con pistas escalonadas, acertijos, decisiones y ramificación (con un modelo de estado y flags); comparador pasado/presente con fotografía histórica; mapas históricos superpuestos; motor de rutas v1 (componer desde cápsulas); logros y coleccionables.
- **Aceptación:** una ruta de aventura con al menos un final alternativo se completa en campo; el motor v1 genera rutas válidas en el 100 % de los casos de prueba y coherentes según la revisión editorial.
- **Riesgos:** el coste de escribir contenido ramificado; los derechos de las fotografías.

## Fase 4. 3D y realidad aumentada (escalera progresiva)

1. **4a. Visor 3D** dentro de la app (modelos glTF creados en Blender), con la etiqueta de nivel de evidencia.
2. **4b. AR en superficie** usando los visores nativos del sistema (Scene Viewer en Android, AR Quick Look en iOS) desde el visor 3D: poca programación propia.
3. **4c. AR geolocalizada** con anclajes geoespaciales, solo si 4a y 4b demuestran interés y una prueba técnica en Córdoba confirma la precisión y las cuotas.
- **Riesgos:** el tiempo de modelado; la precisión en calles estrechas; el rendimiento en móviles de gama media; las cuotas y condiciones de los servicios geoespaciales, pendientes de verificar.

## Fase 5. Escalabilidad

- Backend opcional (cuentas, sincronización, catálogo remoto), distribución de paquetes de contenido, herramientas editoriales, segunda ciudad, idiomas adicionales y, si se decide, funciones de pago.
- **Aceptación:** añadir una ciudad nueva no requiere cambios de código, solo contenido.
