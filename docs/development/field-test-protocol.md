# Protocolo de la prueba de campo del GPS (Fase 0.5 A)

**Objetivo:** medir el GPS real en la Judería y la Axerquía y calibrar el motor de activación antes de diseñar la app. Es la validación que reduce el riesgo más alto del proyecto ([hoja de ruta](../product/roadmap.md)).

## 1. Estado de las piezas

| Pieza | Estado |
|---|---|
| Motor de activación, [`packages/trigger_engine`](../../packages/trigger_engine) | **Implementado y probado** con 27 pruebas automáticas y trazas sintéticas. Sin trazas reales. |
| CLI de análisis (`replay`): informe y barrido de parámetros | **Implementado y probado** con trazas sintéticas |
| App de campo [GPS Lab](../../tools/gps_lab/README.md) | **Implementado y compilado** (APK 0.1.0). 12 pruebas automáticas con GPS simulado. **No se ha ejecutado en un móvil.** |
| Grabación con la pantalla apagada, batería real, comportamiento por fabricante | **Sin probar** |

## 2. Qué queremos averiguar

1. Precisión real del GPS (mediana y percentil 90) en calles estrechas y en espacios abiertos, por franja horaria.
2. Si el motor detecta al menos el 90 % de las paradas, sin activaciones repetidas ni fuera de orden.
3. Cuántos segundos antes o después de llegar al punto de vista se activa cada parada.
4. Consumo de batería por hora con la pantalla apagada, en los dos perfiles GPS.
5. Si la grabación sobrevive con la pantalla apagada y el móvil en el bolsillo.

## 3. Material

- Un ordenador con Flutter y Android Studio para compilar e instalar GPS Lab ([instrucciones](../../tools/gps_lab/README.md)).
- Un móvil Android cargado al 100 %. Mejor dos, de gamas distintas.
- Rutas: **R1 y R2** ([investigación](../content/cordoba-research.md)), de forma provisional hasta que se decida la D-05.

## 4. Preparación (una sola vez por ruta)

1. Instala GPS Lab, concede la ubicación precisa «mientras se usa la app», activa sus notificaciones y desactiva la optimización de batería para la app.
2. **Pasada de marcado.** Recorre la ruta despacio. En cada punto de vista (donde debe estar el visitante, no el monumento), quieto, pulsa «Añadir aquí»:
   - Radio de llegada: 30 m por defecto. Usa 40 m en plazas abiertas y 25 m si dos paradas están a menos de 80 m.
   - Modo: «Automática» para paradas de calle; «Confirmar» para las de observación (mirar un detalle, leer una inscripción).
   - Si el aviso dice que no hubo posiciones con precisión suficiente, apártate de la pared o espera un poco y repite.
3. Copia la lista como JSON (icono de copiar) y guárdala con las trazas. No hace falta tomar coordenadas de otras fuentes.

## 5. Recorridos

**Cuántos:** cada ruta **3 veces**, en franjas distintas (mañana, mediodía y tarde) y, si es posible, en días distintos. Dos pasadas con el perfil «Máxima precisión» y una con «Ahorro», para comparar batería y retraso.

**Cómo:**

- Modo de activación: «El de cada parada».
- Móvil en el bolsillo o en el bolso, con la pantalla apagada, como lo llevaría un visitante.
- Sigue el orden previsto y no tomes atajos.

**Reglas de marcado.** Los marcadores son la verdad de campo y la seguridad va primero:

- Pulsa «Estoy en…» **solo parado en el punto de vista**, nunca caminando.
- Si el móvil vibra antes de llegar, no mires la pantalla mientras caminas. Sigue hasta el punto y marca allí.
- En las paradas con confirmación, confirma ya parado en el punto.
- Usa «Nota» (parado) para anomalías: un arco, una calle muy estrecha, una parada para una foto, una entrada en un edificio.

**Prueba de robustez (opcional):** una pasada saltándote una parada, para comprobar que la siguiente no se reproduce fuera de orden y que el aviso aparece una sola vez.

## 6. Entrega de las trazas

En «Trazas grabadas», comparte cada archivo `.jsonl` contigo mismo (correo o Drive). Después súbelas al repositorio en `field-data/AAAA-MM-DD_ruta/` (en GitHub: *Add file → Upload files*), junto con el JSON de los puntos y una línea por pasada: móvil, perfil, franja, tiempo y estado de las calles (gente, obras).

Las trazas no llevan nombre ni identificador del móvil, pero sí el recorrido y la hora: súbelas solo con el consentimiento de quien caminó. Una vez revisadas, las trazas útiles pasan a ser casos de prueba del motor.

## 7. Análisis

```bash
cd packages/trigger_engine
dart run trigger_engine:replay ../../field-data/.../traza.jsonl            # informe
dart run trigger_engine:replay ../../field-data/.../traza.jsonl --barrido  # radios 20–45 m × 1–3 posiciones
dart run trigger_engine:replay ../../field-data/.../traza.jsonl --json     # para comparar pasadas
```

Opciones: `--radio m`, `--consecutivas n`, `--precision-max m`, `--preferencia recommended|automatic|alwaysConfirm|manual` y `--libre` (sin orden). El informe usa los puntos guardados en la traza y compara cada detección con su marcador: un retraso negativo significa que se activó **antes** de llegar.

**Criterios de aceptación.** Los tres primeros vienen de la hoja de ruta; el retraso es una propuesta nueva:

| Métrica | Criterio |
|---|---|
| Paradas detectadas (automáticas o con confirmación) | ≥ 90 % por ruta |
| Activaciones repetidas | 0 |
| Reproducciones automáticas fuera de orden | 0 |
| Retraso respecto al marcador en paradas automáticas | **Propuesto:** entre −15 s y +10 s, unos 20 m antes o 13 m después a paso normal |
| Batería | Medida por hora y perfil (objetivo orientativo: ≤ 10–12 %/h) |

## 8. Hallazgo previo con trazas sintéticas

Antes de salir a la calle se probó el motor con caminatas simuladas: 4 paradas, 1,3 m/s, pausas de 90 s en cada punto de vista y ruido gaussiano de 8 a 25 m.

- **Lo que funciona:** 4 de 4 paradas detectadas en todos los casos, sin repeticiones ni avisos fuera de orden.
- **Lo que hay que vigilar:** con los valores por defecto (30 m y 2 posiciones consecutivas), la activación llega **28 a 42 s antes** que el marcador de media, y hasta 52 s antes. Incluso con 20 m y 3 posiciones consecutivas se adelanta unos 24 s. Con 1 sola posición y mucho ruido, un valor atípico basta para activar demasiado pronto.
- **Causa:** la regla de llegada suma la precisión declarada al radio (`radio + min(precisión, 20 m)`), así que el radio efectivo ronda los 40–50 m, unos 30–40 s a paso normal.
- **Opciones a decidir con datos reales:** reducir ese margen; exigir permanencia o velocidad casi nula en las paradas de observación; que el episodio empiece con una transición que tolere la anticipación.
- **Límites de la simulación:** el ruido real en calles estrechas (rebotes en fachadas) es peor que el gaussiano, y la precisión declarada real varía. La batería de los informes sintéticos la inventa el generador y no es una medida.
