# Arquitectura de información y navegación

> Estado: **Diseñado (borrador)** · Fase 0 · Última actualización: 2026-12-04
> Los flujos que recorren estas pantallas están en [user-journeys.md](../product/user-journeys.md).

## 1. Propuesta: cuatro pestañas y una acción destacada

Tu propuesta inicial tenía cinco secciones: Inicio, Crear, Mapa, Biblioteca y Perfil. Propongo **cuatro pestañas** y convertir **Crear** en una acción destacada:

| Pestaña | Contenido | Por qué |
|---|---|---|
| **Explorar** | Experiencias destacadas, temáticas, «de temporada», «cerca de ti», acceso a **Crear una experiencia** | Es la puerta de entrada y el lugar natural para empezar a crear |
| **Mapa** | Lugares, experiencias y puntos sobre el mapa de la ciudad, con filtros por temática; desde un lugar, «experiencias que pasan por aquí» | Expresa el concepto de capas: un lugar, varias historias |
| **Mis rutas** | Descargadas, en curso, guardadas, creadas por mí y completadas | Es lo que el usuario consulta durante el viaje |
| **Pasaporte** | Progreso, sellos, logros y, dentro, Ajustes y preferencias | Da identidad a la parte de juego sin ocupar una pestaña técnica («Perfil») |

**Motivos:** crear es una acción ocasional, no un lugar al que se vuelva. Una pestaña dedicada se vería vacía el 95 % del tiempo y empujaría a crear antes de explorar. Si prefieres mantener cinco pestañas, la arquitectura lo admite sin problemas; es una decisión menor que puedes cambiar en la Fase 1.

## 2. Árbol de pantallas (inventario)

```
App
├── Explorar
│   ├── Colección temática (Misterio, Amor, Roma…)
│   ├── Ficha de experiencia
│   │   ├── Paradas (vista previa sin desvelar el contenido)
│   │   ├── Fuentes y créditos
│   │   └── Descargar → Preparación → Modo recorrido
│   └── Crear experiencia (asistente de 3 pasos + opciones) → Propuesta → Ajustes
├── Mapa
│   ├── Ficha de lugar («historias que pasan por aquí»)
│   └── Ficha de experiencia
├── Mis rutas
│   ├── En curso → Continuar recorrido
│   ├── Descargadas (gestionar espacio)
│   ├── Guardadas / Creadas por mí
│   └── Completadas → Resumen
├── Pasaporte
│   ├── Sellos por ciudad, logros
│   └── Ajustes: idioma, modo de activación, accesibilidad, datos y privacidad, almacenamiento, créditos y licencias
└── Modo recorrido (pantalla completa, fuera de las pestañas)
    ├── Tramo / Aproximación / Parada
    ├── Observación y alternativa
    ├── Lista de paradas (saltar, volver, «Ya estoy aquí»)
    ├── Pausa / Salir (guarda el progreso)
    └── Final → Resumen → Sello
```

| Pantalla | MVP | Más adelante |
|---|---|---|
| Explorar, Ficha, Preparación, Modo recorrido, Mis rutas, Ajustes | Sí | — |
| Mapa con lugares y experiencias | Sí (básico) | Capas históricas |
| Crear experiencia | Sí (motor v0: ajustar ruta de autor) | Motor v1 |
| Pasaporte | Sí (sellos) | Logros, coleccionables |
| Ficha de lugar | Deseable | — |

## 3. Modo recorrido

Es la pantalla más importante del producto. Se abre a pantalla completa, por encima de las pestañas, y se diseña para **mirarla lo menos posible**.

**Jerarquía de la información** (de mayor a menor):

1. **Qué está pasando ahora:** la historia o episodio actual y su sello de naturaleza («Leyenda»).
2. **Control del audio:** reproducir o pausar, retroceder 15 segundos, avanzar o saltar. Botones grandes, fáciles de usar con una mano.
3. **Hacia dónde voy:** próximo destino, flecha de dirección, distancia y tiempo estimado.
4. **Dónde estoy en la ruta:** progreso (parada 3 de 8).
5. **El mapa:** se despliega a demanda (hoja deslizante); no ocupa la pantalla por defecto durante una parada, pero sí puede hacerlo durante un tramo.

**Estados visuales:**

| Estado | Prioridad en pantalla |
|---|---|
| Tramo | Destino, flecha y distancia; mapa visible; mensaje «puedes guardar el móvil» |
| Aproximación | Igual que el tramo, más el aviso «Estás llegando a…» |
| Parada | Título, sello editorial, imagen y reproductor; la instrucción de observación si la hay |
| Observación | Instrucción grande, botones «Lo veo», «Pista» y «No lo encuentro» |
| Sin GPS | Aviso discreto y botón «Ya estoy aquí» destacado |

**Fuera de la app** (con la pantalla bloqueada o desde la notificación): título del episodio, imagen, reproducir o pausar, saltar y «siguiente: Torre de la Malmuerta · 240 m».

## 4. Reglas de navegación

- Mientras hay un recorrido activo y el usuario navega por las pestañas, aparece un **minirreproductor persistente** sobre la barra de pestañas para volver al modo recorrido.
- Salir del modo recorrido **nunca** borra el progreso: pausa y guarda.
- «Atrás» desde el modo recorrido pide confirmación solo si el audio está sonando.
- Abrir la app con un recorrido en curso ofrece «Continuar» como primera opción.
- Enlaces profundos (compartir una experiencia o un lugar): en la Fase 5.
