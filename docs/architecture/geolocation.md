# Geolocalización y activación de audio

> Estado: el motor de la sección 3 está **Implementado** en [`packages/trigger_engine`](../../packages/trigger_engine) y **Probado** solo con trazas sintéticas; el resto está **Diseñado (borrador)**, pendiente de la prueba de campo de la Fase 0.5 · Última actualización: 2026-12-17
> Los valores numéricos (radios, tiempos, umbrales) son **hipótesis iniciales** que se ajustarán con trazas reales.

## 1. Principios

1. **Nunca suponer que el GPS es preciso.** En calles estrechas, entre muros altos, el error puede ser de decenas de metros y variar de un segundo a otro.
2. **Diseñar el contenido para tolerar el error**, no solo el algoritmo.
3. **La seguridad manda:** nada esencial obliga a mirar ni a tocar la pantalla mientras se camina.
4. **Mejor tarde que antes de tiempo, y mejor preguntar que equivocarse:** una activación prematura o fuera de orden estropea la experiencia más que un retraso de unos segundos.
5. **La posición no se guarda (desde la 0.16.0):** el recorrido la usa mientras se camina y «Cerca de ti», en Lugares, la mira una sola vez (`currentPosition`) para ordenar por distancia. Ninguno de los dos la escribe en el móvil. Desde la 0.17.0, el recorrido también mira si la parada que suena se está escuchando allí (lectura dentro del radio de llegada con 50 m de error o menos) para dar el cromo en color: guarda el id de la parada y la fecha, no la posición.

## 2. El contenido como primera línea de tolerancia

| Tipo de contenido | Depende de la posición exacta | Tolerancia |
|---|---|---|
| **Tramo** (audio mientras se camina: contexto, ambiente, transición) | No | Alta: puede empezar o terminar con decenas de metros de margen |
| **Parada** (narración ligada al lugar) | Sí, moderadamente | Media: debe empezar cuando el usuario ve el lugar |
| **Observación** («mira sobre la puerta») | Sí, mucho | Baja: requiere que el usuario esté delante; por eso usa activación semiautomática |

Cada **punto de experiencia** define:
- **Punto de vista:** dónde debe situarse el usuario (no el monumento en sí).
- **Radio de llegada:** propuesta de 25 a 40 m según el entorno (más amplio en la Judería).
- **Radio de aproximación:** propuesta de 80 a 120 m.
- **En la app de prueba:** se usa el punto aproximado de `places.json` (coordenadas de Wikipedia) con radios de 50 m de llegada y 150 m de aviso, o 80 y 200 m si es el de un lugar cercano. Con el ajuste «Empezar cada parada al llegar» (encendido por defecto, desde la 0.11.0) la parada empieza sola al llegar; con el ajuste apagado, pregunta. Hipótesis pendiente de trazas reales.
- **No se guarda dónde estaba el móvil (desde la 0.16.0):** hasta la 0.15, «Ya estoy aquí» o confirmar una llegada guardaba la posición como punto de la parada para el siguiente recorrido. Se quitó porque con «Ya estoy aquí» se puede probar una ruta desde casa, y esa posición no es la del lugar. Al abrir la app se borran los puntos que guardaron las versiones anteriores. Los puntos de vista buenos los fijará el equipo en la pasada de marcado, en el contenido, no el móvil de cada persona.
- **Paradas manuales del guion:** las que el guion marca como «Manual» (las pistas de los juegos en familia, que se oyen todas delante del mismo monumento, y las que se pueden escuchar en cualquier sitio) esperan siempre a «Ya estoy aquí», con el ajuste encendido o apagado.
- **Dirección de la mirada** (rumbo) para las instrucciones de observación.
- **Modo de activación recomendado:** automático o semiautomático.

## 3. Motor de activación (máquina de estados por parada)

```mermaid
stateDiagram-v2
  [*] --> Pendiente
  Pendiente --> Aproximandose: dentro del radio de aproximación
  Aproximandose --> Candidata: dentro del radio de llegada con precisión aceptable
  Candidata --> Aproximandose: posiciones siguientes fuera (falsa alarma)
  Candidata --> Activa: N posiciones consecutivas dentro o permanencia ≥ T<br/>(+ confirmación si es semiautomática)
  Activa --> Completada: episodio terminado
  Activa --> Completada: el usuario salta la parada
  Pendiente --> Activa: «Ya estoy aquí» (manual)
  Completada --> [*]
```

**Reglas (valores iniciales a calibrar):**

1. **Filtro de precisión:** se descartan las posiciones con un error estimado superior a unos 50 m; las intermedias se ponderan.
2. **Condición de llegada:** `distancia ≤ radio_llegada + min(precisión, 20 m)` durante **2 o 3 posiciones consecutivas**, o una permanencia de unos 8 segundos.
3. **Secuencia:** en rutas guiadas, solo son elegibles la siguiente parada y, opcionalmente, la posterior. Si se llega a otra parada se **pregunta**; nunca se reproduce sola.
4. **Sin repeticiones:** una parada completada no se vuelve a activar sola. Con histéresis, el estado solo se rearma tras salir de 1,5 veces el radio.
5. **Velocidad:** por encima de ~2,5 m/s sostenidos (vehículo o bicicleta) no hay activaciones automáticas.
6. **Arbitraje con el audio en curso:** si llega una parada mientras suena otro episodio, **no se interrumpe**. Se avisa con un earcon y la parada queda en cola; el audio de los tramos sí puede atenuarse y cerrarse con un fundido.
7. **Modos para el usuario:** automático, semiautomático (earcon y *play* en los auriculares o la pantalla bloqueada) y manual. **Por defecto en la app:** automático en todas las paradas salvo las manuales del guion; el ajuste «Empezar cada parada al llegar» vuelve al modo del guion (semiautomático en las que dicen «Con confirmación»).

**Primer hallazgo (trazas sintéticas):** con estos valores la activación llega unos 30–40 s antes de alcanzar el punto de vista, porque la regla 2 suma la precisión al radio. Se decidirá con trazas reales si se reduce ese margen o se exige permanencia en las paradas de observación (detalle en el [protocolo de campo](../development/field-test-protocol.md#8-hallazgo-previo-con-trazas-sintéticas)).

## 4. Implementación por plataforma

Según la documentación de cada plataforma; **se validará en la prueba técnica**.

- **No se usan las geovallas del sistema operativo.** iOS limita las regiones monitorizadas por app (20) y Android recomienda radios mínimos de unos 100–150 m y tiene latencias variables. En su lugar, mientras hay un recorrido activo, la app procesa el flujo de posiciones con su propio motor.
- **Android:** servicio en primer plano de tipo `location` iniciado desde la app visible, con notificación persistente y controles. Basta el permiso «mientras se usa la app»; **no** se pide ubicación «siempre». Android 14 exige el permiso `FOREGROUND_SERVICE_LOCATION` y declarar el tipo de servicio en Google Play.
- **iOS:** autorización «cuando se usa», modos de fondo `location` y `audio`, actualizaciones en segundo plano activadas e indicador azul visible.
- **Batería (objetivo por validar):** filtro de distancia de unos 5 m cerca de la siguiente parada y de 15 a 20 m lejos de ella; alta precisión solo dentro de la zona de aproximación; pausar el GPS cuando se pausa la ruta. Objetivo inicial: **≤ 10–12 % de batería por hora** con la pantalla apagada (a medir en campo).

## 5. Sistema de audio

- Reproducción en segundo plano y con la pantalla bloqueada, con título, imagen y controles en la notificación y la pantalla de bloqueo.
- **Botones de los auriculares** como interfaz principal: *play* confirma la llegada en el modo semiautomático.
- Interrupciones: las llamadas pausan y ofrecen reanudar unos segundos antes; desconectar los auriculares pausa.
- Cola por parada: earcon de llegada, segmentos del episodio y earcon de cierre; los tramos y el ambiente se atenúan bajo la voz.
- Sonoridad homogénea (objetivo de mezcla habitual para voz en móvil, en torno a −16 LUFS, a confirmar en producción).
- Transcripción sincronizada disponible en pantalla.

## 6. Persistencia y recuperación

- Cada evento (cambio de estado, posición del audio, flags de retos) se guarda en la base de datos del usuario.
- Si el sistema cierra la app, al volver se ofrece «Continuar recorrido» en la misma parada y posición de audio.
- Tras recuperar la ubicación, el motor reconcilia el estado: si el usuario ya está en la siguiente parada, se trata como una llegada normal.

## 7. Seguridad del peatón

- Los retos y las preguntas se plantean **solo con el usuario detenido** (velocidad ≈ 0 o confirmación).
- Los tramos con cruces de tráfico llevan aviso en el audio («Antes de cruzar…»).
- Las rutas nocturnas solo pasan por calles iluminadas y transitadas (dato a registrar en cada tramo).
- Avisos de calor según la época y la hora; recomendación de horario en la ficha.
- Recomendación de usar un solo auricular o auriculares abiertos.

## 8. Pruebas

- **Grabación de trazas:** la hace por ahora la app de campo [GPS Lab](../../tools/gps_lab/README.md); en el producto será un modo solo para versiones de desarrollo. Guarda cada posición con su precisión, velocidad y hora, además de marcadores de llegada, batería y notas.
- **Reproducción de trazas:** el CLI `replay` del motor genera el informe y el barrido de parámetros. Cada traza real de Córdoba se convertirá en un caso de prueba con el resultado esperado.
- **Métricas de campo** por ruta (recorrerla 3 veces, en distintas franjas):
  - Activaciones correctas (automáticas o semiautomáticas) **≥ 90 %**.
  - **0** activaciones repetidas y **0** reproducciones automáticas fuera de orden.
  - Retraso medio de llegada: a medir.
  - Batería por hora: a medir.
