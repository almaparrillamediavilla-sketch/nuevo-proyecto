# Product brief

> Estado: **Propuesto**, pendiente de tu revisión · Fase 0 · Última actualización: 2026-12-04
> La visión y los diferenciales están en [vision.md](vision.md). Aquí: público, competencia, negocio, alcance, riesgos y costes.

## 1. Resumen

Aplicación móvil (Android e iOS, con Flutter) de experiencias narrativas geolocalizadas. Ciudad piloto: Córdoba. El usuario elige o compone una experiencia, la descarga y la recorre a pie. El audio se activa al llegar a cada punto y la app le guía para observar detalles concretos del entorno. Las capas de juego, comparación histórica y AR se añaden progresivamente.

## 2. Público potencial

Son hipótesis que hay que validar; las personas detalladas están en [personas.md](personas.md).

| Segmento | Qué busca | Implicaciones de diseño |
|---|---|---|
| Turista cultural nacional (pareja o en solitario, fin de semana) | Profundidad con encanto, ir a su ritmo | Calidad editorial, duración flexible, uso sin conexión |
| Turista internacional | Entender lo que ve sin barrera de idioma | **Idioma inglés imprescindible** para este segmento (ver decisión D-04) |
| Familias con niños de 7 a 12 años | Mantener el interés de los niños, seguridad y descansos | Modo aventura, paradas cortas, retos de observación |
| Público local cordobés | Descubrir lo que no conoce de su ciudad, planes nocturnos y de temporada | Contenido estacional, misterio y crónica negra, motivos para repetir |
| Grupos y educación (futuro, B2B) | Actividades guiadas sin guía humano | Modo cooperativo, materiales didácticos |

## 3. Casos de uso principales

| ID | Caso de uso | Fase |
|---|---|---|
| UC-01 | Descubrir una experiencia y consultar su ficha (duración, distancia, temática, accesibilidad, naturaleza del contenido) | MVP |
| UC-02 | Descargar y preparar una experiencia para usarla sin conexión | MVP |
| UC-03 | Recorrer una ruta con activación automática o semiautomática del audio | MVP |
| UC-04 | Observar un detalle guiado, con una alternativa si no se encuentra | MVP (versión simple) |
| UC-05 | Pausar, abandonar y reanudar un recorrido, también tras cerrarse la app | MVP |
| UC-06 | Ajustar una ruta de autor: duración, punto de inicio, accesibilidad | MVP (motor v0) |
| UC-07 | Componer una experiencia a medida desde cero | Fase 3 (motor v1) |
| UC-08 | Resolver retos, pistas y decisiones con finales alternativos | Fase 3 |
| UC-09 | Comparar pasado y presente con fotografía histórica | Fase 3 |
| UC-10 | Ver una reconstrucción 3D, y después en AR | Fase 4 |
| UC-11 | Consultar el progreso, el pasaporte y los logros | MVP (básico) / Fase 3 |

## 4. Competencia

Revisión inicial a 4 de diciembre de 2026, a partir de las fichas de las tiendas y las webs de cada producto. Los datos de catálogo son los que declara cada empresa y no se han verificado.

| Producto | Qué ofrece | Qué aprendemos | Hueco que dejan |
|---|---|---|---|
| **VoiceMap** | Rutas narradas por autores locales, audio activado por GPS, uso sin conexión y pago por ruta. Tiene varias rutas en Córdoba. | El formato «autor local + GPS + sin conexión» funciona y se paga. | Rutas lineales de un único autor; sin capas temáticas, sin observación guiada ni etiquetas de veracidad. |
| **izi.TRAVEL** | Catálogo masivo y gratuito, historias generadas con IA para lugares sin contenido, códigos QR en museos. | La escala sin control editorial da calidad irregular. | Confianza y calidad narrativa. |
| **DareMapp** | Ruta autoguiada por Córdoba con preguntas y minirretos; se desbloquea con un código tras pagar. | Existe demanda de juego urbano en Córdoba. | Narrativa profunda; según su ficha, no es accesible en silla de ruedas. |
| **Guías locales** (Paseando por Córdoba, guía de Civitatis…) | Itinerarios y audioguías locales, o información turística general. | Mercado local fragmentado. | Experiencia cuidada y distintiva. |
| **Visitas guiadas y free tours** | Guía humano, interacción, horario fijo. | Es el listón emocional: un buen guía cuenta historias, no fechas. | Flexibilidad de horario y ritmo; contenido nocturno o de temporada a demanda. |

**Lectura estratégica:** competir en «audio por GPS» es entrar en un mercado que ya existe. Competimos en **calidad narrativa, honestidad editorial, observación del entorno y variedad de experiencias sobre el mismo territorio**.

## 5. Modelo de negocio (opciones, sin decidir todavía)

| Opción | Ventajas | Inconvenientes |
|---|---|---|
| Piloto gratuito | Máximo aprendizaje y feedback sin fricción | Sin ingresos |
| Freemium por experiencia (1–2 gratis, el resto de pago por ruta o pase de ciudad) | Modelo probado por la competencia; el usuario paga por lo que usa | Las tiendas cobran comisión sobre compras digitales; exige pasarela de pago y gestión de compras |
| Suscripción | Ingresos recurrentes | Difícil de justificar para un viaje puntual; encaja mejor con el público local |
| B2B (alojamientos, ayuntamientos, centros educativos, empresas) | Ingresos mayores por cliente; financia contenido | Ciclo de venta lento; riesgo de perder independencia editorial |
| Patrocinio de experiencias | Financia contenido estacional | Riesgo para la credibilidad; exigiría separación editorial estricta |

**Recomendación:** no decidir ahora. Lanzar el piloto gratis para medir si las experiencias se completan, se recomiendan y se repiten. Diseñar la arquitectura para que añadir experiencias de pago no obligue a rehacer nada.

## 6. Alcance funcional (priorización)

| Funcionalidad | MVP | Después |
|---|---|---|
| Explorar experiencias y ver su ficha | Imprescindible | — |
| Mapa sin conexión de la zona histórica | Imprescindible | Mapas históricos superpuestos (Fase 3) |
| Recorrido con activación automática o semiautomática | Imprescindible | — |
| Audio en segundo plano y con la pantalla bloqueada | Imprescindible | — |
| Pausa, reanudación y recuperación | Imprescindible | — |
| Etiquetas editoriales (naturaleza del contenido) | Imprescindible | — |
| Observación guiada simple con foto de referencia | **Imprescindible** (adelantada desde la Fase 3) | Retos de observación con pistas escalonadas |
| Ajustar una ruta de autor (motor v0) | Importante | Rutas a medida desde cero (motor v1) |
| Pasaporte con sellos por parada completada | Deseable | Logros, coleccionables, insignias |
| Acertijos, decisiones y ramificación | — | Fase 3 |
| Comparador pasado/presente | Deseable (si hay fotos con derechos claros) | Fase 3 |
| Visor 3D y AR | — | Fase 4 |
| Cuentas, sincronización, pagos | — | Fase 5 |
| Varios idiomas | Según la decisión D-04 | — |

## 7. Cuestiones al planteamiento inicial

Como me pediste que cuestionara las decisiones, estos son los puntos en los que propongo cambiar o matizar lo planteado:

1. **Rutas personalizadas frente a coherencia narrativa.** Una historia escrita como un relato lineal se rompe si el motor reordena o elimina paradas. Las rutas a medida exigen escribir el contenido de otra manera, como «cápsulas» autocontenidas con «puentes» entre ellas (ver [architecture.md](../architecture/architecture.md#5-motor-de-rutas-sin-ia-generativa)). Además, un generador solo aporta valor cuando hay **muchas** cápsulas por temática; con 15 lugares no tiene sentido. Propuesta: el MVP ofrece rutas de autor ajustables (motor v0) y el generador completo llega cuando la biblioteca de contenido lo justifique.
2. **Observar el entorno es lo que nos diferencia y no debería esperar a la Fase 3.** Su versión simple (instrucción de observación, foto de referencia y descripción alternativa) es barata y diferencia el producto desde el primer día.
3. **La AR como capa tardía.** Estoy de acuerdo con tu planteamiento y propongo una escalera intermedia: comparador fotográfico, después visor 3D, después AR en superficie con los visores nativos del sistema y, por último, AR geolocalizada.
4. **Crónica negra.** Tiene mucho potencial, pero también el mayor riesgo reputacional y legal. Propongo limitarla a casos históricos documentados y lejanos en el tiempo, con las normas de [editorial-guidelines.md](../content/editorial-guidelines.md#7-crónica-negra-y-temas-sensibles).
5. **Cinco pestañas.** «Crear» es una acción ocasional, no un lugar al que se vuelve. Propongo cuatro pestañas más una acción destacada de «Crear» (ver [navigation.md](../ux-ui/navigation.md)).
6. **«Sin gastos» e iOS son incompatibles al publicar.** Publicar en la App Store, o distribuir pruebas por TestFlight, exige el Apple Developer Program (99 USD al año). Ver la sección 9 y la decisión D-01.
7. **El calor de Córdoba es una restricción de diseño.** En verano, las rutas a pleno sol a mediodía son un riesgo para la salud. Propongo horarios recomendados por ruta, avisos de calor y priorizar experiencias al atardecer y de noche en temporada alta.

## 8. Riesgos principales

| Riesgo | Prob. | Impacto | Mitigación |
|---|---|---|---|
| GPS impreciso en calles estrechas (Judería, Axerquía) | Alta | Alto | Motor de activación tolerante, zonas por punto, confirmación con los auriculares, activación manual; prueba de campo antes de producir contenido ([geolocation.md](../architecture/geolocation.md)) |
| **La producción de contenido es el cuello de botella** (investigación, guion, verificación, locución, montaje) | Alta | Alto | Pocas rutas excelentes; plantillas de guion; flujo editorial con apoyo de Claude y verificación humana |
| Calidad de la voz con recursos gratuitos | Media | Alto | Decisión D-03; prueba con usuarios antes de escalar |
| Errores históricos o leyendas presentadas como hechos | Media | Alto | Clasificación editorial obligatoria, fuentes y validador automático |
| Derechos de fotografías históricas, planos y música | Alta | Medio | Licencia registrada por cada recurso; priorizar dominio público y licencias abiertas |
| Seguridad peatonal (distracción, tráfico, calor, noche) | Media | Alto | Diseño sin pantalla, retos solo con el usuario parado, avisos de cruce, rutas nocturnas por calles iluminadas |
| Batería agotada durante la ruta | Media | Medio | Muestreo GPS adaptativo; aviso de batería antes de empezar; medición en campo |
| Políticas de las tiendas sobre ubicación en segundo plano | Media | Medio | Servicio en primer plano con permiso «mientras se usa», sin pedir ubicación «siempre» |
| Costes ocultos (iOS, servicios «gratuitos» que cambian sus condiciones) | Media | Medio | Registro de costes; nada de pago sin tu aprobación; proveedores intercambiables |
| Alcance excesivo para una persona con Claude Code | Alta | Alto | Fases con criterios de salida; MVP pequeño; cortar funciones antes que calidad |
| Mercado: ya hay rutas de audio en Córdoba | Media | Medio | Validar el diferencial con usuarios reales en la Fase 0.5 |
| Privacidad de los datos de ubicación | Baja | Alto | La ubicación no sale del dispositivo; sin cuentas ni rastreadores en el MVP |

## 9. Costes potenciales identificados

Consultados el 4 de diciembre de 2026. **Nada de esto se ha contratado.** Cualquier gasto requiere tu aprobación explícita.

| Concepto | Coste | Cuándo aparece | ¿Evitable? |
|---|---|---|---|
| Apple Developer Program | 99 USD al año ([Apple](https://developer.apple.com/programs/whats-included/)) | Para publicar en la App Store o usar TestFlight | Solo si aplazamos iOS (D-01) |
| Mac para compilar iOS | Hardware propio o macOS en la nube | Al compilar para iOS | Codemagic ofrece 500 min/mes de macOS gratis en cuentas personales ([docs](https://docs.codemagic.io/billing/pricing/)) |
| Cuenta de Google Play | 25 USD, pago único ([Google](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en)) | Para publicar en Google Play | Sí, durante el piloto: APK directo, o la cuenta gratuita de distribución limitada (hasta 20 dispositivos) que Google anunció para 2026 ([Google](https://support.google.com/android-developer-console/answer/16561738?hl=en)) |
| Requisito de prueba cerrada en Play para cuentas personales nuevas | 0 €, pero exige unos 12 testers durante 14 días (fuente secundaria, hay que confirmarlo) | Antes de publicar en producción en Play | No, si se publica en Play |
| Licencia de flutter_background_geolocation | De pago para versiones de producción ([repositorio](https://github.com/transistorsoft/flutter_background_geolocation)) | — | **Sí: lo evitamos** con paquetes libres |
| Fotografías de archivo | Variable: tasas de reproducción o permisos | Fase 3 | Parcialmente: priorizar dominio público y fotografía propia |
| Locución profesional y música | Variable | Cuando se produce el contenido | Sí: voz propia o voluntaria, TTS libre, música de dominio público o CC0 (D-03) |
| Backend (Supabase Free) | 0 €, con límites y pausa tras una semana sin actividad ([precios](https://supabase.com/pricing)) | Fase 5 | No hace falta en el MVP |
| Dominio web | Opcional | Para la web y la política de privacidad | Se puede usar una página gratuita |
