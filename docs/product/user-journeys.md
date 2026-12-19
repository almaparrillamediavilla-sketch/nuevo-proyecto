# Flujos de usuario

> Estado: **Diseñado (borrador)** · Fase 0 · Última actualización: 2026-12-04
> Las pantallas citadas se definen en [navigation.md](../ux-ui/navigation.md). La lógica de activación por ubicación está en [geolocation.md](../architecture/geolocation.md).

## J1. Descubrir, preparar e iniciar una ruta de autor (primera vez)

```mermaid
flowchart TD
  A[Abre la app por primera vez] --> B[Explorar: experiencias destacadas<br/>sin registro ni onboarding largo]
  B --> C[Ficha de experiencia]
  C -->|Descargar| D[Descarga con progreso<br/>audio, imágenes y mapa]
  D --> E[Preparación: auriculares, batería,<br/>duración, calor o noche, accesibilidad]
  E --> F{¿Permiso de ubicación?}
  F -->|Concede «mientras se usa»| G[Ir al punto de inicio]
  F -->|Deniega| G2[Modo manual: el usuario avanza<br/>parada a parada]
  G --> H{¿Está en el inicio?}
  H -->|Sí| I[Introducción en audio<br/>y la pantalla puede apagarse]
  H -->|Lejos| J[Indicaciones hasta el inicio<br/>o empezar desde la parada más cercana]
  J --> I
  G2 --> I
  I --> K[Modo recorrido: J2]
```

**Decisiones de diseño:**
- **Sin cuenta ni onboarding obligatorio.** Las preferencias se preguntan cuando aportan valor (por ejemplo, al crear una ruta).
- **Permisos en el momento justo:** la ubicación se pide al iniciar la primera ruta, explicando para qué sirve y que no sale del dispositivo.
- **Ficha antes de empezar:** duración, distancia, desnivel o escalones, mejor franja horaria, idiomas, naturaleza del contenido («Leyendas y hechos documentados») y tamaño de la descarga.
- **Ver la ruta antes de empezar:** mapa con las calles y el camino a pie de parada en parada (desde la 0.15.0) y el paso a paso con lo que se camina entre ellas, también en las rutas creadas y guardadas (con su punto de partida desde la 0.9.1), y la ruta a pie en Google Maps (en la app desde la 0.8.0 y la 0.8.1).
- **Pantalla de preparación:** recomienda llevar **un solo auricular o auriculares abiertos** por seguridad y avisa si la batería está por debajo de un umbral.

## J2. Durante el recorrido

```mermaid
stateDiagram-v2
  [*] --> Tramo: inicio
  Tramo --> Aproximacion: entra en la zona de aproximación
  Aproximacion --> Llegada: entra en la zona de llegada (confirmado)
  Llegada --> Parada: activación automática o confirmación<br/>con el botón de los auriculares
  Parada --> Observacion: instrucción de mirada
  Observacion --> Parada: lo ha visto / alternativa
  Parada --> Tramo: episodio terminado → siguiente destino
  Parada --> Fin: última parada
  Tramo --> Parada: «Ya estoy aquí» (manual)
  Fin --> [*]
```

1. **Tramo (caminando):** suena el audio de transición, si existe, o silencio con indicación de la siguiente parada. La pantalla puede ir apagada; el usuario no tiene que tocar nada.
2. **Aproximación:** un sonido corto y suave (earcon) y vibración opcional. Si el usuario mira la pantalla, ve la flecha y la distancia.
3. **Llegada:** según el modo elegido, el episodio empieza solo o tras pulsar *play* en los auriculares o en la pantalla bloqueada.
4. **Parada:** narración y, si la hay, una instrucción de observación («Fíjate en…»). Los retos solo se plantean con el usuario detenido.
5. **Siguiente:** al terminar, se anuncia el siguiente destino con distancia y tiempo aproximado.

## J3. Reto de observación con alternativa

1. Audio: «Busca sobre la puerta un escudo con…».
2. El usuario lo busca mirando la calle, no la pantalla.
3. Opciones: **«Lo veo»**, **«Dame una pista»** (pista escalonada: dirección de la mirada y después un detalle) o **«No lo encuentro / no puedo verlo»**.
4. La alternativa muestra una foto de referencia marcada y, para personas con discapacidad visual, una **descripción verbal** del detalle.
5. La historia continúa igual en todos los casos: **nunca se bloquea el avance por no encontrar algo.**

## J4. Crear una experiencia a medida

Motor v0 en el MVP (junta historias enteras de las rutas de autor; [hecho](../architecture/architecture.md#5-motor-de-rutas-sin-ia-generativa) en la app 0.7.0, sin accesibilidad, final ni mapa todavía); motor v1 en la Fase 3 (compone desde cero).

```mermaid
flowchart LR
  A[Crear] --> B[1. ¿Qué te apetece?<br/>temática o «sorpréndeme»]
  B --> C[2. ¿Cuánto tiempo?<br/>45 / 60 / 90 / 120 min]
  C --> D[3. ¿Desde dónde?<br/>mi ubicación, un lugar o el hotel]
  D --> E[Opcional: ritmo, accesibilidad,<br/>lugares imprescindibles o a evitar, final]
  E --> F[Propuesta en el mapa<br/>con explicación de la selección]
  F -->|Ajustar| G[Quitar o añadir paradas, cambiar duración]
  G --> F
  F --> H[Guardar o empezar]
```

- **Tres preguntas obligatorias como máximo**; el resto son opcionales y tienen valores por defecto razonables.
- La propuesta **explica** por qué se eligieron las paradas («Incluye 6 paradas de leyendas; se omitió la Calahorra para ajustarse a 60 minutos»). Así el resultado de un motor sin IA resulta comprensible.

## J5. Interrupciones y recuperación

| Situación | Comportamiento esperado |
|---|---|
| Llamada entrante | El audio se pausa y, al colgar, ofrece reanudar desde unos segundos antes |
| Se desconectan los auriculares | Pausa inmediata |
| El sistema cierra la app | Al volver, «Continuar recorrido» restaura la parada, el episodio y la posición del audio |
| Se pierde la señal GPS | Aviso discreto; se activa la confirmación manual («Ya estoy aquí») |
| El usuario se desvía o entra en una tienda | No se activa nada fuera de secuencia; al volver a la ruta se recalcula la distancia |
| Llega a una parada fuera de orden | Se le pregunta si quiere escucharla ahora o seguir el orden; nunca se reproduce sola |
| Batería baja | Aviso con la opción de cambiar a modo ahorro (menos frecuencia de GPS, activación manual) |

## J6. Final del recorrido

1. Cierre narrativo en audio.
2. Resumen: paradas visitadas, distancia, tiempo y retos completados.
3. Sello en el **pasaporte** de la ciudad.
4. Fuentes y créditos de la experiencia, con referencias para profundizar.
5. Sugerencia de otra experiencia que comparta lugares pero cuente otra historia, siguiendo el concepto de capas.
6. Petición de valoración opcional, breve y nunca bloqueante.
