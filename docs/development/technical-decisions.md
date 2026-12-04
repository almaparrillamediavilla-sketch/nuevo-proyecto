# Registro de decisiones

> Última actualización: 2026-12-04
> **Estados:** `Pendiente` (necesita tu decisión) · `Propuesta` (recomendación mía, se acepta si no la objetas) · `Aceptada` · `Descartada` · `Sustituida`.
> El detalle técnico está en [architecture.md](../architecture/architecture.md); aquí solo se registra qué se decide y por qué.

## Decisiones pendientes

Son las decisiones que cambian el plan, el coste o el alcance. Cada una incluye mi recomendación.

### D-01. Plataformas del piloto

- **Opciones:**
  - **A.** Solo Android en el piloto: 0 € (APK directo a los testers). El código sigue siendo multiplataforma.
  - **B.** Android e iOS desde el inicio: 99 USD al año para TestFlight o la App Store, más un Mac o el plan gratuito de Codemagic para compilar.
  - **C.** Android en el piloto e iOS en cuanto se valide.
- **Recomendación:** **C.** Flutter permite añadir iOS sin rehacer la app; solo se paga cuando haya algo validado que publicar.

### D-02. Equipo disponible y pruebas de campo

- **Necesito saber:** ¿tienes ordenador con Windows, macOS o Linux? ¿Un móvil Android para pruebas? ¿Un iPhone? ¿Vives en Córdoba o tienes a alguien allí para las pruebas de campo?
- **Por qué importa:** determina si la Fase 0.5 es viable y quién recorre las rutas.

### D-03. Voz de las narraciones

- **Opciones:**
  - **A.** Voz humana grabada por ti o por voluntarios, con un buen micrófono y edición en Audacity: 0 € y la máxima calidad emocional, pero requiere tiempo.
  - **B.** TTS libre sin conexión (Piper): 0 €, rápido y con calidad variable. Hay que revisar la licencia de cada voz.
  - **C.** Mixto: TTS para prototipos y pruebas internas, voz humana para lo que se publica.
- **Recomendación:** **C.** La voz es la mitad de la experiencia: conviene validarla con personas reales en la Fase 0.5.

### D-04. Idiomas del MVP

- **Opciones:** español solo, o español e inglés.
- **Implicaciones:** el inglés duplica el trabajo de guion y locución, pero abre el segmento internacional, que es muy relevante en Córdoba.
- **Recomendación:** MVP en español con la arquitectura preparada para varios idiomas, e inglés como prioridad inmediatamente después de validar.

### D-05. Rutas del piloto

- **Opciones:** ver [cordoba-research.md §6](../content/cordoba-research.md#6-recomendación-para-el-piloto).
- **Recomendación:** R1 (Leyendas y misterios) y R2 (Capas de Córdoba).

### D-06. Nombre y marca

- **Necesito:** tu preferencia sobre el nombre. Propuestas de trabajo alineadas con el concepto de capas: *Capas*, *Palimpsesto*, *Umbral*, *Ecos de ciudad*. Habrá que comprobar la disponibilidad de la marca y del nombre en las tiendas antes de decidir.
- **Por qué importa ahora:** afecta a la identidad visual de la Fase 1. Se puede trabajar con un nombre provisional.

### D-07. Tipo de prototipo de la Fase 1

- **Opciones:**
  - **A.** Prototipo HTML interactivo publicado como página privada, para abrirlo en el móvil: rápido de iterar y sin coste.
  - **B.** Prototipo directamente en Flutter: reutilizable, pero más lento de iterar.
  - **C.** Figma: requiere tu cuenta y, en este entorno, la conexión con Figma falla ahora mismo.
- **Recomendación:** **A** para decidir el diseño y **B** a partir de la Fase 2.

### D-08. Tolerancia a gastos mínimos

- **Necesito saber:** ¿«sin gastos» significa 0 € estrictos o aceptas gastos únicos pequeños y justificados, como los 25 USD de la cuenta de Google Play cuando toque publicar?
- **Por qué importa:** cambia el plan de distribución del piloto (APK directo frente a Google Play con su prueba cerrada obligatoria).

### D-09. Cómo compilar la app de campo (APK)

- **Contexto:** GPS Lab está escrita y probada con GPS simulado, pero el entorno de Claude Code no puede descargar el SDK de Android y no puede compilar el APK.
- **Opciones:**
  - **A.** La compilas en tu ordenador con Flutter y Android Studio, gratis ([instrucciones](../../tools/gps_lab/README.md)).
  - **B.** Un flujo de GitHub Actions que solo se lanza a mano y deja el APK para descargar. Los repositorios privados tienen 2.000 minutos gratis al mes. Antes de activarlo hay que comprobar en tu configuración de facturación de GitHub que, sin método de pago, se detiene al agotar la cuota en lugar de cobrar.
- **Recomendación:** **A** si tienes ordenador. Si no, **B**, solo con tu aprobación explícita.

---

## Decisiones propuestas

Las aplico como base de trabajo salvo que las objetes.

| ID | Decisión | Motivo | Estado |
|---|---|---|---|
| ADR-001 | Flutter/Dart como tecnología de la app | Un código para Android e iOS, maduro y gratuito | Propuesta |
| ADR-002 | Sin backend en el MVP | Coste cero, privacidad y menos complejidad; el contenido va en paquetes | Propuesta |
| ADR-003 | Offline-first con paquetes de experiencia y mapa PMTiles incluido | Funciona sin cobertura y sin depender de servidores de mosaicos | Propuesta |
| ADR-004 | No usar los mosaicos de tile.openstreetmap.org | Su política prohíbe la descarga para uso sin conexión | Propuesta |
| ADR-005 | Motor de activación propio sobre el flujo de ubicación, sin geovallas del sistema | Límites de regiones en iOS y radios grandes en Android; necesitamos lógica de secuencia | Propuesta |
| ADR-006 | Servicio de ubicación en primer plano con permiso «mientras se usa», sin ubicación «siempre» | Menos fricción con las tiendas y con los usuarios; suficiente para un recorrido activo | Propuesta (validar en la Fase 0.5) |
| ADR-007 | No usar flutter_background_geolocation | Licencia de pago para producción | Propuesta |
| ADR-008 | Motores de activación y de rutas en Dart puro | Se prueban con trazas reales sin salir a la calle | Aplicada al motor de activación (Fase 0.5) |
| ADR-009 | Matriz de distancias y geometrías precalculadas con un motor de rutas libre local | Sin APIs de rutas en tiempo real ni costes | Propuesta |
| ADR-010 | Contenido como código: YAML/Markdown en el repositorio con validador y empaquetador | Versionado, revisable, gratis; Claude Code ayuda a redactar y validar | Propuesta |
| ADR-011 | Clasificación editorial y licencias obligatorias, comprobadas por el validador | Rigor y confianza como diferencial | Propuesta |
| ADR-012 | Sin IA generativa en tiempo de ejecución | Requisito de coste; el motor de rutas es determinista | Aceptada (requisito tuyo) |
| ADR-013 | AR progresiva (comparador, visor 3D, AR en superficie, AR geolocalizada) | Valor demostrable antes de invertir en la parte más cara e incierta | Propuesta |
| ADR-014 | Sin analítica ni rastreadores en el MVP | Privacidad y coste; feedback con formularios | Propuesta |
| ADR-015 | Fuentes tipográficas empaquetadas con licencia OFL | Funciona sin conexión; no envía peticiones a terceros | Propuesta |
| ADR-016 | Prueba de campo con una app desechable (GPS Lab), separada de la app del producto | Mide el GPS antes de diseñar pantallas; reutiliza el motor real sin condicionar la arquitectura de la app | Aplicada (Fase 0.5) |
