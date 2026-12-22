# Prompts de Flow para el álbum: Granada

> Este archivo lo escribe `tools/album/prompts.py` a partir de `tools/album/ciudades/granada.json` y `tools/album/prompts.json`: no se edita a mano. Las reglas y el paso a paso están en la [guía del álbum](album-guide.md).

Cada bloque es un prompt entero: se copia y se pega en Flow tal cual. Granada tiene estilo propio: los cromos y los fondos llevan el **E · Gouache de cuento** y las pegatinas, el **F · Loza de Fajalauza**. Es para que su colección no se parezca a la de Córdoba. Se probaron tres (D · Vidriera de colores, E · Gouache de cuento y F · Loza de Fajalauza) con el cromo ab-03 y la pegatina sitio-justicia; las imágenes entraron el 21 de diciembre de 2026: los cromos y el fondo en E y la pegatina en F. Está apuntado en `tools/album/ciudades/granada.json` (`estilo`).

Al descargar cada imagen, se le pone el nombre del archivo que va delante de su prompt (`ml-01.png`). El acabado lo pinta la app encima: la imagen de Flow va sin brillos, sin oro y sin marco.

En total: 77 cromos, 2 pegatinas y 1 fondo. Ya están en la app: 25 cromos, 1 pegatina y 1 fondo. Van marcados, y su prompt se queda por si hay que repetirlos.

## Cromos

Imagen **vertical**. Uno por parada; el tipo dice si es un objeto, un personaje o una escena.

### La mano y la llave

**`ml-01` · Cuesta de Gomérez** · escena · cromo con brillo · **ya está en la app**

Ojo: El viajero es Washington Irving, una persona real: pequeño, de espaldas y sin cara. El caballero, con línea clara: es lo que el nombre de la calle le recordaba, no algo que pasara. Sin armas.

```
Una calle estrecha y retorcida que sube empinada entre casas viejas, vista desde abajo. A media cuesta, pequeño y de espaldas, un viajero con ropa de viaje antigua sube sin prisa. Arriba del todo, al fondo, se adivina una puerta grande de piedra. Sobre los tejados, dibujado solo con una línea clara y transparente, como el recuerdo de un romance, un caballero moro a caballo con un estandarte.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`ml-02` · Puerta de las Granadas** · personaje · cromo con brillo · **ya está en la app**

Ojo: Mateo Ximénez es una persona real: de espaldas y sin cara; lo cuenta su capa raída. Los soldados que dormitan no salen: el soldado dormido es un cromo de «Misión: la mano y la llave».

```
Una puerta maciza de piedra, de arquitectura clásica, con unas granadas de piedra abiertas en lo alto. Delante, al sol, un hombre alto y flaco, de espaldas, envuelto en una capa parda raída y remendada, se vuelve hacia el camino como quien se ofrece de guía. Al fondo, al otro lado de un barranco con árboles, unas torres rojizas sobre una loma.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`ml-03` · Puerta de la Justicia** · escena · cromo holográfico · **ya está en la app**

Ojo: Es la leyenda del hechizo que contaba Mateo: la mano que baja y los tesoros, con línea clara. No se dibuja la imagen de la Virgen de encima de la puerta. Se distingue de los cromos de «Misión: la mano y la llave», que son la mano, la llave y el soldado dormido.

```
Una torre cuadrada de piedra rojiza con un gran arco de herradura. De la clave del arco baja, dibujada solo con una línea clara y transparente, como un sueño, una mano de piedra abierta que se estira hacia una llave antigua que flota más abajo. Bajo el suelo del arco, visto como en corte, unos cofres de tesoro enterrados asoman entre la tierra, también con línea de sueño. Tono de leyenda, misterioso y sereno.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`ml-04` · Puerta de los Siete Suelos** · escena · cromo holográfico · **ya está en la app**

Ojo: Es leyenda: el caballo y los perros, con línea clara y de cuento; el cuello del caballo acaba en un remolino de humo, sin herida. No se dibuja al rey ni a sus hijos.

```
Al ponerse el sol, una torre de muralla en ruinas; en sus cimientos, un arco bajo y oscuro. Del arco sale trotando, dibujado solo con una línea clara y transparente, como un cuento, un caballo sin cabeza, seguido de seis perros pequeños que aúllan. Más gracioso que terrorífico.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Los libros de plomo

**`lp-01` · Catedral: donde estuvo la Torre Turpiana** · objeto · cromo con brillo · **ya está en la app**

Ojo: Sin reliquias ni imágenes de santos. El pergamino, con trazos que no se leen.

```
Entre los escombros de un torreón derribado, ladrillos rotos y piedras, una caja de plomo gris recién abierta; dentro, un pergamino grande enrollado, con trazos que no se leen. Apoyada en los escombros, la pala de un obrero. Al fondo, los andamios de una catedral en obras.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`lp-02` · Camino del Sacromonte** · objeto · cromo con brillo · **ya está en la app**

Ojo: Las cruces de la ladera, de madera y sencillas, sin imágenes. Las marcas del plomo no se pueden leer.

```
Cinco hojas de plomo finísimas, pequeñas y redondas, ensartadas en un hilo de plomo, con marcas grabadas que no se leen. Detrás, la ladera de un cerro con álamos y muchas cruces de madera de todos los tamaños plantadas en la tierra.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`lp-03` · Abadía del Sacromonte** · objeto · cromo holográfico · **ya está en la app**

Ojo: Las luces, con línea clara: es lo que la gente dijo ver. En los libros, círculos y estrellas, sin letras. Sin personas.

```
Un arca de madera antigua con tres cerraduras, abierta, y un candado limado que cuelga partido. Dentro, unos libros pequeños de hojas de plomo con círculos y estrellas grabados. Detrás, en el monte, unas luces suaves dibujadas solo con una línea clara y transparente, como un sueño.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Crónica negra

**`mp-01` · La casa de la calle Águila** · objeto · cromo con brillo

Ojo: Sin personas. La bandera, a medio bordar y sin letras: solo el triángulo verde y unos hilos rojos sueltos. Sobrio, de misterio, no de fiesta.

```
Sobre una mesa de madera, junto a una ventana con reja, un paño de seda morada tensado en un bastidor de bordar, con un triángulo verde en el centro y unas hebras de hilo carmesí que cuelgan de una aguja clavada en la tela; al lado, unas tijeras pequeñas y un dedal.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`mp-02` · Las Recogidas** · objeto · cromo con brillo

Ojo: Sin personas y sin imágenes de santos que se reconozcan. Quieto y triste, de luz de tarde.

```
Una celda sencilla con las paredes encaladas: un reclinatorio de madera gastada delante de una pequeña hornacina vacía con una vela encendida, y una ventana abierta por la que se ven los árboles y los surcos de un huerto.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`mp-03` · La cárcel Baja** · objeto · cromo con brillo

Ojo: Sin personas. Nada de cadenas ni de violencia: el silencio y las llaves.

```
En un pasillo de piedra en penumbra, un aro de hierro con unas llaves grandes y antiguas colgado de un clavo, junto a una puerta de madera gruesa con un ventanuco enrejado; a la luz de un farol de aceite que hay en el suelo.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`mp-04` · Por la calle Elvira** · escena · cromo con brillo

Ojo: Sin la mujer ni nadie reconocible: la gente, pequeña y de espaldas. Sobrio, de misterio, sin armas en primer plano.

```
Un gran arco de piedra de herradura entre dos torres almenadas, visto desde una calle estrecha y larga; en la calle, gente pequeña y de espaldas que mira hacia el arco, unos balcones con mantones y, delante, un tambor militar apoyado en el suelo.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`mp-05` · La cruz de 1840** · objeto · cromo con brillo

Ojo: Sin personas y sin cadalso. La inscripción del pedestal, sin letras que se lean. Recogido, de memoria.

```
Una cruz de hierro sencilla sobre una columna de mármol blanco y un pedestal de piedra gris, en una plaza con el suelo empedrado de guijarros que forman flores y granadas; al fondo, una columna alta con una estatua de la Virgen sobre un jardín, y empiezan a caer unas gotas de lluvia.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Noches del Albaicín

**`ab-01` · El Arco de las Monjas** · escena · cromo con brillo · **ya está en la app**

Ojo: Sin ahorcados, sin cartel y sin personas: la conjura es una leyenda de Afán. Sale solo el búho de lo que se contaba después.

```
De noche, un callejón estrecho y empedrado entre tapias altas y viejas. Por encima lo cruza un arco de ladrillo y piedra que lleva agua, como un acueducto pequeño, y sobre él se mece un ciprés oscuro. Detrás, el torreón de una muralla antigua y, en lo alto del torreón, un búho enorme que mira hacia abajo bajo la luna. En el suelo del callejón, un pliego de papel doblado y cerrado con lacre rojo.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`ab-02` · El Palacio de la Sultana** · objeto · cromo con brillo · **ya está en la app**

Ojo: Sin el rey, la sultana ni nadie: Yusuf I es una persona real y la historia es una leyenda de Afán. Sin letras árabes en los muros: la imagen las inventaría.

```
De noche, una ventana de palacio nazarí de dos arcos, con una columnita de mármol blanco en el centro y celosías de madera. Por ella entra la luz de la luna llena. En el alféizar, dos joyas del pelo con cintas de colores, cruzadas una sobre otra como recién cambiadas. Detrás, apenas, un patio pequeño con una alberca que refleja la luna.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`ab-03` · El Aljibe de la Vieja** · escena · cromo dorado · **ya está en la app**

Ojo: Sin la vieja, sin fantasmas con cara y sin la paliza: los higos de oro y la lechuza cuentan la leyenda. Las sombras, con línea clara.

```
De noche, en una placeta pequeña entre tapias de huertos, la boca de un aljibe con un arco de medio punto y una losa de piedra oscura. Encima, una higuera enorme cargada de higos que brillan: unos de oro y otros de piedras preciosas de colores. De la boca del aljibe sale volando una lechuza blanca con las alas abiertas. Junto al aljibe, un cántaro de barro. Alrededor de la higuera bailan en corro unas sombras suaves, dibujadas solo con una línea clara y transparente, como un sueño.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`ab-04` · La Cruz de la Rauda** · objeto · cromo holográfico · **ya está en la app**

Ojo: Sin el crimen, sin puñales y sin cuerpos. La sombra que crece, con línea clara y sin cara. Del cementerio solo quedan unas tapias caídas.

```
De noche y con niebla, en la falda de un cerro, una cruz tosca de piedra, sola, entre chumberas y tapias bajas medio caídas. Enganchado en una chumbera, un lienzo rojo que agita el viento. Arriba, en lo alto del cerro, la silueta de una torre con una ventana iluminada. Detrás de la cruz se alarga una sombra dibujada solo con una línea clara y transparente.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Tres favores en el Realejo

**`tf-01` · Casa de los Tiros** · escena · cromo holográfico · **ya está en la app**

Ojo: Los túneles, con línea clara: el libro dice que existen, no que nadie los recorriera. Sin fantasmas: el granadino no quiso contar la historia de encantados. Las figuras de la fachada no salen: el guion no las nombra.

```
Una casa de muros de piedra con aire de fortaleza, vista como en corte. Arriba, la fachada con ventanas pequeñas y balcones de hierro; abajo, bajo tierra, salen de su sótano dos túneles anchos, uno hacia cada lado, en los que cabrían dos hombres de frente, dibujados solo con una línea clara y transparente, como un sueño. A lo lejos, en lo alto de una colina, la silueta de una fortaleza.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`tf-02` · Iglesia de San Cecilio** · escena · cromo con brillo · **ya está en la app**

Ojo: Sin imágenes de devoción ni procesiones: la campana que suena cuando las demás callan, y la gente pequeña, de lejos.

```
Sobre los tejados de un barrio, al anochecer, varios campanarios con las campanas quietas y en silencio; en uno solo, el de una iglesia sencilla, la campana se mueve y suena, con ondas suaves que se abren en el aire. Abajo, por una calle, una multitud pequeña camina en la misma dirección.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`tf-03` · Campo del Príncipe: el Cristo de los Favores** · objeto · cromo dorado · **ya está en la app**

Ojo: No se dibuja el Cristo ni la cruz: es una imagen de devoción. Ni el príncipe ni su caballo, ni el niño enfermo: solo la luz humilde de los faroles y el amanecer.

```
De noche, bajo árboles viejos, una baranda de hierro sobre unas losas fuertes; colgado de ella, un farolillo encendido que se balancea con la brisa, y al pie de la baranda, una vela encendida. Al fondo, sobre la silueta de una sierra nevada, empieza a clarear el amanecer.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Orejas, cuchillos y fuego

**`of-01` · Donde estuvo el Arco de las Orejas** · objeto · cromo con brillo · **ya está en la app**

Ojo: De las tres explicaciones del nombre se dibuja solo la de la harina: ni orejas, ni puñales, ni castigos, ni el tablado hundido. La puerta, con línea clara, porque la derribaron.

```
En primer plano, una balanza antigua de mercado, de dos platillos: en uno, un saco de harina abierto; en el otro, un puñado de arena que se derrama. Detrás, dibujado solo con una línea clara y transparente, como un recuerdo, un arco de puerta de muralla con su torreón, que ya no está en ese sitio.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`of-02` · Alcaicería** · escena · cromo con brillo · **ya está en la app**

Ojo: Sin personas, sin heridos y sin los perros: el fuego se ve de lejos, desde donde lo vieron los que tocaban la guitarra.

```
Una plaza de noche. En primer plano, una guitarra apoyada en un banco de piedra, dejada de golpe. Al fondo, por encima de los tejados bajos de un laberinto de tiendas diminutas de madera, sube una columna de humo espeso, y un resplandor naranja ilumina el cielo. A lo lejos, en lo alto, una torre con su campana.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`of-03` · Corral del Carbón** · objeto · cromo con brillo · **ya está en la app**

```
Al ponerse el sol, la portada de un edificio de piedra sin ventanas, con un gran arco de herradura y sus dos hojas de madera cerradas. Justo encima de la puerta, una ventanita con la luz de un candil: la del encargado que vigila quién entra y quién sale. Al pie de la puerta, un saco de trigo atado y unos trozos de carbón.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### De Iliberri a Garnata

**`il-01` · La puerta Nueva** · escena · cromo con brillo

Ojo: Sin personas y sin letras. Piedra antigua y cálida, con la luz de la tarde.

```
Un arco de muralla de tapial y piedra con un torreón cuadrado, en una plaza empedrada de barrio; junto al arco, una lápida blanca de mármol sin letras legibles y unos cestos de mercado en el suelo.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`il-02` · El foro enterrado** · objeto · cromo con brillo

Ojo: Sin personas y sin letras legibles. Misterio con humor: lo verdadero y lo falso juntos.

```
En un hoyo de excavación, un enlosado romano de grandes losas grises con una basa de columna; encima, abandonados entre la tierra, un pico, una pala y un librito de hojas de plomo con signos inventados que no se pueden leer.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`il-03` · El gallo de viento** · objeto · cromo con brillo

Ojo: Sin personas reales y sin letras legibles. Que parezca que gira con el viento.

```
Una veleta de bronce verdoso en lo alto de una torrecilla: un jinete con turbante, lanza alta y escudo redondo sobre un caballo pequeño y ágil, girando con el viento; detrás, tejados del Albaicín y un cielo azul con nubes rápidas.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`il-04` · La puerta de la bandera** · escena · cromo con brillo

Ojo: Sin personas y sin letras. Movimiento: la bandera ondea con fuerza.

```
Un lienzo de muralla de tierra rojiza que baja por una cuesta, con el arco de una puerta; en lo alto de la muralla, una bandera roja ondea al viento, y abajo se ven las azoteas blancas de un barrio en ladera.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`il-05` · La puerta de Elvira** · objeto · cromo con brillo

Ojo: Sin personas y sin letras. Dulce y simbólico, como un cuento.

```
Una granada abierta con sus granos rojos brillantes, colocada como una corona sobre un pequeño arco de piedra de una puerta de muralla; al fondo, lejos, la silueta azulada de una sierra.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Mezquita, baño y casa

**`mb-01` · La mezquita escondida** · escena · cromo con brillo

Ojo: Sin personas y sin letras. Dos épocas a la vez, como una transparencia.

```
El interior de una mezquita con filas de arcos de herradura blancos y rojos, y encima, como una transparencia superpuesta, las bóvedas y el retablo dorado de una iglesia barroca; luz cálida que entra en rayos.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`mb-02` · El baño del Nogal** · objeto · cromo con brillo

Ojo: Sin personas y sin letras. Silencioso, con vapor suave y luz que cae desde arriba.

```
Una sala de baño árabe con arcos de herradura sobre columnas y una bóveda con pequeñas aberturas por las que caen haces de luz entre el vapor; en el suelo de mármol, una jofaina de cobre, una toalla de lino y una hoja de nogal.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`mb-03` · Una casa hacia dentro** · escena · cromo con brillo

Ojo: Sin personas y sin letras. Íntimo y tranquilo.

```
El patio alargado de una casa nazarí pequeña con una alberca rectangular en el centro y dos pórticos de columnas finas; encima, un segundo piso con una galería de madera y barandillas; macetas y una puerta de madera cerrada al fondo.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Después de 1492

**`dp-01` · El hospital del osario** · escena · cromo con brillo

Ojo: Sin personas y sin letras. Sereno, nada macabro.

```
Un gran edificio renacentista de piedra con patios y cúpula, levantado sobre un campo donde asoman entre la hierba estelas funerarias musulmanas sencillas, alargadas y con remate redondeado; cielo de tarde.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`dp-02` · La catedral a medio hacer** · escena · cromo con brillo

Ojo: Sin personas y sin letras. Monumental y luminoso.

```
La fachada de una gran catedral renacentista a medio construir, con andamios de madera, grúas de rueda de la época y bloques de piedra en el suelo; un lado ya terminado, con arcos altos, y el otro todavía abierto al cielo.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`dp-03` · Cinco cajas de plomo** · objeto · cromo con brillo

Ojo: Sin personas y sin letras. Silencioso, con luz de vela.

```
Una cripta pequeña y abovedada de piedra con cinco ataúdes de plomo gris sujetos con barras de hierro sobre banquetas de piedra: cuatro grandes y uno pequeñito en un extremo; una reja de hierro abierta en primer plano.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`dp-04` · El león del tribunal** · objeto · cromo con brillo

Ojo: Sin personas y sin letras: la tarjeta, lisa.

```
Un león de piedra tallada sentado sobre la cornisa de una portada clásica entre columnas de jaspe, sujetando entre las garras una tarjeta lisa; encima, un balcón de hierro con dos estatuas alegóricas de mujer.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Lo que ya no está

**`lf-01` · Dos puertas sin puerta** · lugar · cromo con brillo

Ojo: Sin personas y sin letras. Nostálgico, de recuerdo que se borra.

```
Una puerta de muralla con dos torres de ladrillo y unas hojas de madera claveteadas de hierro, dibujada como un recuerdo que se desvanece por los bordes en el papel, sobre una plaza vacía de hoy apenas insinuada.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`lf-02` · Una plaza hecha de conventos** · escena · cromo con brillo

Ojo: Sin personas y sin letras. Sorprendente, de corte de tierra.

```
Un corte de la tierra bajo una plaza: arriba, el empedrado con una farola de reverbero sobre una columna de jaspe; debajo, como capas de tarta, trozos de arcos, una pila de agua bendita, tejas y piedras labradas de dos conventos.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`lf-03` · La fuente que se llevó el río** · objeto · cromo con brillo

Ojo: Sin personas y sin letras. Dramático, de agua revuelta.

```
Una fuente de piedra con columnas, un escudo y dos leones labrados, medio arrastrada por una riada de agua marrón y espumosa que baja con ramas y piedras, bajo un cielo de tormenta de verano.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`lf-04` · La tumba vacía** · objeto · cromo con brillo

Ojo: Sin personas y sin letras legibles. Solemne, de misterio.

```
Una cripta abovedada de piedra con un sepulcro abierto y vacío; alrededor, en penumbra, estandartes y banderas antiguas rotas y descoloridas cuelgan de las paredes, y una luz fina entra desde arriba.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### El agua del Albaicín

**`ag-01` · La puerta del agua** · objeto · cromo con brillo

Ojo: Sin personas. El agua escondida es la protagonista: que se vea poco y brille.

```
Una arqueta de piedra abierta en el suelo empedrado, junto al arranque de una muralla de tapial con una puerta de arco, y dentro de la arqueta el agua clara que se divide en dos canalillos de barro; al fondo, la ladera con olivos y la sierra azulada.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`ag-02` · El agua de la noche** · escena · cromo con brillo

Ojo: Sin personas. De noche, tranquilo: el barrio duerme y el agua trabaja.

```
Una placeta de noche con casas blancas y una iglesia de piedra con campanario, y en el centro un pequeño aljibe de muros encalados con su boca de arco; un hilo de agua brilla a la luz de la luna al entrar por un caño, y en el cielo hay una luna creciente.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`ag-03` · El aljibe viejo** · objeto · cromo con brillo

Ojo: Sin personas y sin violencia: el cántaro roto es un aviso con humor, no un castigo.

```
Un cántaro de barro roto en tres trozos sobre el empedrado, con un charco de agua clara, junto a la boca de piedra de un aljibe grande con su brocal; detrás, una albarda de esparto con otros dos cántaros enteros.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`ag-04` · El aljibe de los morabitos** · objeto · cromo con brillo

Ojo: Sin personas. Las letras de la piedra, como adorno que no se pueda leer. Recogido, antiguo.

```
Una losa de piedra antigua y gastada con unas líneas de grabado ornamental, apoyada sobre la boca de un aljibe de ladrillo junto al pie de una torre de piedra; al lado, una granada abierta sobre la losa.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Irving y los viajeros

**`ir-01` · Donde el Darro se esconde** · escena · cromo con brillo

Ojo: Sin personas. El río que se mete bajo la plaza, como un secreto. Luz de mañana.

```
Un río pequeño y claro que corre entre muros de piedra dorada y se mete por la boca de un arco de bóveda bajo una plaza; al lado, la torre de ladrillo de una iglesia con un tejadillo de azulejos verdes y blancos, y al fondo una ladera con casas blancas.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`ir-02` · El río que arrastra oro** · objeto · cromo con brillo

Ojo: Sin personas. Que el oro sea poquito: unas chispas entre la arena, no un tesoro.

```
Una criba de madera con arena mojada del río, apoyada en una piedra a la orilla del agua, y entre la arena unas pocas pepitas diminutas de oro que brillan al sol; detrás, un puente de piedra de un solo arco sobre el río.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`ir-03` · El balcón de Irving** · objeto · cromo con brillo

Ojo: Sin personas y sin cartas ni papeles con letra. Con humor: el catalejo es del que mira, no del que es mirado.

```
Un catalejo de latón de bolsillo, desplegado y apoyado en el antepecho de una ventana con arco de yeserías caladas; por la ventana se ve, muy abajo, un paseo con árboles y bancos junto a un río, y al otro lado del valle una colina cubierta de casas blancas.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`ir-04` · La fuente de las lágrimas** · objeto · cromo con brillo

Ojo: Sin personas y sin inscripción que se lea. Fresco, de sombra y agua.

```
Un cántaro de barro de forma antigua, con el cuello estrecho y dos asas, junto a una cesta de esparto con vasos de cristal y un frasco de anís, al lado del caño de una fuente de piedra que echa agua; alrededor, ramas de avellano con sus avellanas y, enfrente, al otro lado de un valle, una abadía blanca en una ladera.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### La Granada de Lorca

**`gl-01` · La Huerta de San Vicente** · lugar · cromo con brillo

Ojo: Sin personas y sin letras. Cálido y un poco melancólico, de último verano.

```
Una casa de campo blanca y sencilla, de dos plantas, entre árboles frutales y una huerta, a la luz dorada de una tarde de verano; por una ventana abierta se adivina un gramófono de bocina.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`gl-02` · El Rinconcillo** · escena · cromo con brillo

Ojo: Sin personas y sin letras legibles. Bohemio y alegre, de tertulia.

```
Un rincón de café antiguo entre dos columnas: divanes, mesas de mármol con patas de hierro, tazas, ceniceros y unas hojas sueltas con garabatos; al fondo, un pequeño tablado con un piano.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`gl-03` · Las dos caras del Albayzín** · escena · cromo con brillo

Ojo: Sin personas y sin letras. Misterioso y lírico a la vez.

```
Una calle empinada del Albaicín partida en dos mitades: a un lado, de noche, tapias blancas con jazmines y la sombra de un perro; al otro, de día, la celosía polvorienta de un convento, palomas y un ciprés.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`gl-04` · La ciudad que suena** · objeto · cromo con brillo

Ojo: Sin personas y sin letras. Musical y luminoso.

```
Unas campanas de bronce de distintos tamaños sobre la silueta de unas torres rojizas en una colina, con el sonido dibujado como cintas de colores rosa, rojo, amarillo y azul que se mezclan con la luz del atardecer.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Versos en las paredes

**`vp-01` · La puerta que habla** · lugar · cromo con brillo

Ojo: Sin personas y sin letras legibles. Cálido, de luz de tarde.

```
Una gran puerta de arco de herradura en una fachada de ladrillo, con dos ventanitas geminadas encima y bandas de yesería con adornos de lazo y hojas alrededor; un sol bajo dora el yeso y una hoja de higuera asoma de la esquina.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`vp-02` · La casa de los Girones** · objeto · cromo con brillo

Ojo: Sin personas y sin letras legibles. Delicado, de descubrimiento.

```
Un trozo de pintura al fresco recién descubierto bajo una capa de cal que se desprende: medallones rojos, una banda pequeña azul y motivos violetas de hojas, con un pincel de restaurador y una espátula apoyados al lado.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`vp-03` · El cuarto del silencio** · lugar · cromo con brillo

Ojo: Sin personas y sin letras legibles. Silencioso, recogido.

```
Una sala cuadrada y alta, vista desde la puerta, con un zócalo de azulejos de estrellas de colores, paredes de yesería dorada y tres ventanas de arco por las que entra una luz suave; en el suelo, la sombra de una celosía.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`vp-04` · El alcázar del río** · escena · cromo con brillo

Ojo: Sin personas y sin letras legibles. Festivo y nocturno.

```
Un pabellón con techo alto y arcos junto a un gran estanque de noche; en el agua flota una barquita de juguete con una vela pequeña que arde, y sus reflejos naranjas tiemblan sobre el agua.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Seda, cintas y barro

**`sc-01` · El mercado de la seda** · objeto · cromo con brillo

Ojo: Sin personas y sin letras. Lujo tranquilo: la seda es la protagonista y debe brillar.

```
Unas madejas de seda cruda de color crema y unas piezas de seda teñida en carmesí, verde y azul, apiladas sobre el mostrador de madera de una tienda diminuta con arco; de la entrada cuelga una cadena gruesa de hierro, y arriba se ve un alero pintado con una greca de colores.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`sc-02` · La casa del contraste** · objeto · cromo con brillo

Ojo: Sin personas. Antiguo y preciso, como un instrumento de oficio.

```
Una balanza de platillos de latón sobre una mesa de madera, con una madeja de seda dorada en un platillo y unas pesas pequeñas en el otro, junto a una hoja de morera y un capullo blanco de gusano de seda; detrás, un arco de yeso de una casa morisca y un patio con un árbol.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`sc-03` · Los telares del diablo** · escena · cromo con brillo

Ojo: Sin personas y sin miedo: misterio con humor, como un cuento. Nada de demonios ni figuras oscuras.

```
Un telar de madera para cintas y una rueca que giran solos, de noche, en una sala vacía con una reja de hierro por la que entra la luz de la luna; de la rueca salen volando unas cintas de seda de colores que se enroscan en el aire, y en el suelo hay un candado abierto.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`sc-04` · El barro de Fajalauza** · objeto · cromo con brillo

Ojo: Sin personas y sin letras. Alegre y luminoso, con el blanco del esmalte muy limpio.

```
Un plato de cerámica de esmalte blanco pintado a mano en azul y verde con un pájaro, flores y una granada, apoyado junto a un torno de alfarero hundido en el suelo con un trozo de barro húmedo encima; al fondo, el arco de piedra de una puerta de muralla.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Pregones del cerro

**`pc-01` · La placeta de abajo** · escena · cromo con brillo

Ojo: Sin letras. Personajes pequeños, de espaldas o de lejos, con humor.

```
Un borrico manso cargado con dos capachos de esparto enormes y, encima, dos botas de vino gordas como timbales, subiendo una cuesta empedrada del Albaicín al amanecer, junto a un arco de muralla y un altar improvisado con velas contra una tapia blanca.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`pc-02` · La cuesta de los chumbos** · objeto · cromo con brillo

Ojo: Sin personas y sin letras. Fresco y jugoso, de mañana.

```
Un puesto de higos chumbos en una cuesta de tierra: una cesta llena de chumbos con sus pinchos, unos cuantos partidos y abiertos, de pulpa naranja, sobre una tabla con un cuchillo; al fondo, chumberas y la ciudad abajo.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`pc-03` · El santo de barro** · objeto · cromo con brillo

Ojo: Sin personas y sin letras. Tierno, de juguete popular.

```
Una figurita de barro pintado de San Miguel arcángel, con túnica azul celeste, alas y una espada de fuego, pisando a un diablillo, entre otras figuras de barro, pitos y carracas de madera en una mesilla de feria.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`pc-04` · Los pregones** · objeto · cromo con brillo

Ojo: Sin personas y sin letras. Colorido y abundante.

```
Un bodegón de feria sobre un lienzo: melocotones dorados, acerolas pequeñas y rojas, azufaifas, granadas abiertas como rubíes, un montón de nueces, una tabla de bollos y un cántaro con un vaso de vidrio; detrás, la lona de una tienda de campaña movida por el viento.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Cruces y Corpus

**`cy-01` · La cruz del patio** · objeto · cromo con brillo

Ojo: Sin personas y sin imágenes de santos que se reconozcan. La manzana y las tijeras, bien visibles y juntas: son la gracia de la cruz.

```
En el patio de una casa de vecinos, un altar de cruz de mayo: una cruz cubierta de claveles y rosas bajo un dosel de colchas rojas con franjas de oro, macetas de boj en el suelo, una pecera redonda con peces de colores y, colgadas en lo más vistoso, una manzana roja y unas tijeras abiertas.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`cy-02` · El baile** · objeto · cromo con brillo

Ojo: Sin personas: el baile se adivina por lo que han dejado en el banco. Cálido y alegre, de fiesta de noche.

```
De noche, en un patio de vecinos, un velón de cobre de cuatro mecheros encendido; a su luz, una guitarra y una bandurria apoyadas en un banco de madera, unas castañuelas con su cordón sobre el asiento y, en el suelo, juncia y pétalos de rosa.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`cy-03` · Las Carocas** · objeto · cromo con brillo

Ojo: Caricaturas de tipos, no retratos de nadie. Los carteles, en blanco, sin letras. Divertido.

```
En una plaza con una fuente en el centro, un gran cartelón pintado sobre un bastidor de madera, como una caricatura de feria: un calvo abrazado a un bote enorme de aceite. A su lado, otro cartelón más pequeño con un diablillo risueño que sostiene un cartel. Debajo de cada cuadro, una franja clara, como un cartel en blanco.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`cy-04` · La tarasca** · objeto · cromo con brillo

Ojo: La figura de mujer es un maniquí de fiesta, sin la cara de nadie. Los carteles, en blanco, sin letras. Alegre, de procesión.

```
Un dragón verde de procesión, con escamas, alas pequeñas y cuello largo, que lleva sobre el lomo una figura de mujer muy arreglada, con un vestido de colores vivos y un tocado; del cuello del dragón y del pecho de la figura cuelgan dos carteles en blanco. Al fondo, una calle estrecha con ventanas de las que caen pétalos de rosa.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Fiestas de invierno

**`fi-01` · El balcón** · objeto · cromo con brillo · **ya está en la app**

Ojo: Sin personas reconocibles: ni reyes, ni concejales, ni Boabdil. El estandarte, sin escudos ni letras que se lean. La torre de 1492, con línea clara, porque es el recuerdo del grito.

```
El balcón de hierro de un edificio grande de una plaza; de su baranda cuelga un estandarte antiguo, bordado y con flecos, que ondea. Abajo, la plaza llena, sugerida con muchas cabecitas pequeñas que miran hacia arriba. Detrás, en lo alto, dibujada solo con una línea clara y transparente, como un recuerdo, una torre de fortaleza con unas cruces de plata que brillan y unos estandartes al viento.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`fi-02` · La hoguera** · objeto · cromo con brillo · **ya está en la app**

Ojo: Sin personas: ni Cisneros, ni Talavera, ni las familias. El fuego, de lado y sin dramatismo: lo que se ve es lo que se perdió y lo poco que se apartó. Las letras de los libros, con trazos que no se leen.

```
En una plaza, al anochecer, un montón de libros antiguos con tapas adornadas de oro, de plata y de perlas; por un lado les llega el resplandor naranja de un fuego que no se ve entero, con pavesas que suben. Apartados, a salvo, dos libros abiertos con dibujos de plantas y de hierbas medicinales.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`fi-03` · La Madraza** · objeto · cromo con brillo · **ya está en la app**

Ojo: Sin personas. Las letras del pergamino y de los libros, con trazos que no se leen. El aula, con línea clara, porque es lo que supone Lafuente, no lo que se ve hoy.

```
La portada de un edificio antiguo en una calle estrecha; colgado junto a la puerta, un pergamino con un sello de cera roja, como una cédula real. Por una ventana con arco se ve, dibujada solo con una línea clara y transparente, como un recuerdo, un aula con un techo de madera labrada, una tabla con figuras de geometría, un libro de medicina con plantas y un rollo de poesía.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`fi-04` · La campana** · escena · cromo con brillo · **ya está en la app**

Ojo: Solo las manos de la pareja, cogidas sobre la cuerda; sin caras. El guardián no sale. Divertido y alegre: es una costumbre de bodas.

```
En lo alto de una torre de fortaleza, contra el cielo de invierno, una campana grande de bronce colgada de su armazón de madera, con su cuerda larga. Dos manos, una de chico y otra de chica, cogidas, agarran juntas la cuerda y tiran con fuerza; de la campana salen ondas suaves que se abren en el aire. Abajo, muy lejos, una vega verde con pueblos pequeños.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`fi-05` · La comedia y los Reyes** · objeto · cromo con brillo · **ya está en la app**

Ojo: Sin los Reyes Magos, sin los Reyes Católicos y sin imágenes de devoción. Del teatro, solo el caballo en el escenario, con línea clara, como un recuerdo.

```
De noche, en la reja de una ventana, un zapatito de niño colgado y, a su lado, una cestita, a la espera. Por la ventana se ve una almohada de la que asoman unos dulces: peladillas y anises. Detrás, dibujado solo con una línea clara y transparente, como un recuerdo, un escenario de teatro con su telón abierto y un caballo de verdad sobre las tablas.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Misión: la mano y la llave

**`mi-01` · Pista 1: la mano del arco** · objeto · cromo con brillo · **ya está en la app**

```
Un gran arco de herradura de piedra visto desde abajo, como cuando se levanta mucho la cabeza para mirar. En la piedra del centro, arriba del todo, una mano abierta grabada, con sus cinco dedos bien separados. Ambiente alegre de juego de pistas.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`mi-02` · Pista 2: la llave escondida** · objeto · cromo con brillo · **ya está en la app**

```
A través de un gran arco de herradura se ve, más adentro, una segunda portada con una llave de piedra grabada en lo alto. Desde fuera, la sombra de una mano se estira hacia la llave y no llega ni de lejos. Ambiente alegre de juego de pistas, con algo de broma.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`mi-03` · Pista 3: el guardián dormido** · personaje · cromo holográfico · **ya está en la app**

Ojo: El astrólogo duerme bajo tierra y no se dibuja. Nada que dé miedo: es una ruta para familias.

```
Un soldado viejo de cuento, con un uniforme sencillo, dormido sentado en un banco de piedra junto a un arco, con la cabeza caída y el gorro ladeado. Del suelo sube, dibujada solo con una línea clara y transparente, como un sueño, una lira pequeña de plata que toca sola, con unas notas de música que flotan. Divertido y tranquilo.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

### Guardianes del agua

**`gu-01` · Pista 1: el aljibe de la plaza** · escena · cromo con brillo

Ojo: Sin personas. Para niños: un secreto bonito bajo la plaza, nada oscuro ni de miedo.

```
Corte de una placeta como en un libro de ciencias: arriba, el empedrado, una casa blanca y la boca de un aljibe; abajo, bajo tierra, una sala abovedada llena de agua azul que brilla, y un hilito de agua que entra por un caño mientras en el cielo de arriba sale la luna.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`gu-02` · Pista 2: calles con nombre de aljibe** · objeto · cromo con brillo

Ojo: Sin letras que se lean: el letrero, con rayas en lugar de palabras. Alegre, de juego.

```
Un letrero de calle de azulejos blancos y azules con un marco de cerámica, en una pared encalada con una maceta de geranios rojos, y debajo una lupa de explorador apoyada en el alféizar de una ventana.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

**`gu-03` · Pista 3: el aljibe gigante** · personaje · cromo con brillo

Ojo: Un burrito simpático, de cuento, sin personas. Con humor: un cántaro se ha roto, pero nadie se ha hecho daño.

```
Un burrito gris con una albarda de esparto y cuatro cántaros de barro, parado junto a la boca de piedra de un aljibe grande; a sus pies, un cántaro roto en trozos y un charquito de agua donde se refleja el cielo.

Ilustración vertical para un cromo de colección. Sin texto, sin letras, sin números, sin marcos ni bordes. Si salen personas, son personajes ilustrados con rasgos sencillos, nunca realistas ni retratos de personas reales. Un motivo principal, centrado y grande, que se entienda en pequeño; la parte de abajo de la imagen, tranquila y sin detalles importantes.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```

## Pegatinas

Imagen **cuadrada**, sobre un fondo de un color liso que luego se quita: así la pegatina queda recortada por la silueta del dibujo y la app le pone el borde blanco troquelado. El fondo es verde croma, o azul croma si el dibujo lleva plantas o algo verde. Si Flow no deja el fondo liso, se repite: con sombras o degradados no se recorta bien. Si pinta un borde blanco alrededor del dibujo, no hace falta repetirla: al prepararla se quita.

### Pegatinas de sitio

**`sitio-justicia` · Puerta de la Justicia** · pegatina holográfica · **ya está en la app**

```
Una torre cuadrada de piedra rojiza con su gran arco de herradura y, pegados a su pie, una mano de piedra abierta, una llave antigua y una lira pequeña de plata.

Ilustración cuadrada de un solo dibujo para recortarlo como pegatina troquelada: todo junto y compacto, con un contorno limpio y cerrado, sin piezas sueltas ni partes muy finas, centrado y con margen alrededor. Fondo de un solo color plano y liso, verde croma (#00B140), sin degradado, sin sombra ni suelo. Sin texto, sin letras, sin números. Sin borde ni marco blanco.

Estilo loza de Fajalauza, la cerámica tradicional de Granada: pinceladas sueltas y gruesas de azul cobalto y verde cobre, con algún toque de morado de manganeso, sobre un esmalte blanco lechoso con un craquelado finísimo; mate, sin brillos ni reflejos; no es un plato ni un azulejo: no se ve el borde de ninguna pieza.
```

**`sitio-granadas` · Puerta de las Granadas** · pegatina holográfica

```
Una puerta de piedra de estilo clásico, con tres granadas de piedra abiertas en lo alto y, a su pie, una capa parda raída y remendada, doblada, y un zapatito de niño con una peladilla dentro.

Ilustración cuadrada de un solo dibujo para recortarlo como pegatina troquelada: todo junto y compacto, con un contorno limpio y cerrado, sin piezas sueltas ni partes muy finas, centrado y con margen alrededor. Fondo de un solo color plano y liso, verde croma (#00B140), sin degradado, sin sombra ni suelo. Sin texto, sin letras, sin números. Sin borde ni marco blanco.

Estilo loza de Fajalauza, la cerámica tradicional de Granada: pinceladas sueltas y gruesas de azul cobalto y verde cobre, con algún toque de morado de manganeso, sobre un esmalte blanco lechoso con un craquelado finísimo; mate, sin brillos ni reflejos; no es un plato ni un azulejo: no se ve el borde de ninguna pieza.
```

Las pegatinas de temática y de nivel son las mismas en todas las ciudades. Sus prompts están en [album-prompts-cordoba.md](album-prompts-cordoba.md).

## Fondos de página

Imagen **vertical** (9:16).

**`fondo-mision-mano-y-llave`** · ruta `mision-mano-y-llave` · **ya está en la app**

```
Un plano de pistas dibujado a mano sobre papel crema. Arriba, un trozo de cielo de noche de verano con estrellas pequeñas y, en un rincón, la silueta pequeña de una torre cuadrada con un gran arco de herradura. Abajo, en una esquina, una mano de piedra abierta, y en la otra, una llave antigua. Un camino de puntos une las tres pistas, y junto a la torre flotan unas notas de música de una lira pequeña. Ambiente alegre de juego de pistas.

Fondo vertical para una página de un álbum de cromos. Sin texto, sin letras, sin números, sin personas. Los detalles, en los bordes y abajo; el centro, claro, liso y tranquilo, porque encima van los cromos. Colores suaves que no compitan con los cromos.

Estilo libro ilustrado de cuentos de los años cincuenta: gouache opaco y mate en manchas planas con textura de pincel seco, formas sencillas y algo geométricas, perspectiva un poco ingenua; paleta corta de azul noche, rosa terracota, ocre, verde salvia y crema; casi sin líneas: los contornos los marcan las manchas de color.
```
