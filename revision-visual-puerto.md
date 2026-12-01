# Revisión visual del puerto en Godot

**Objetivo de esta iteración.** Acercar el pueblo jugable al diseño aprobado mediante la cámara, la colocación de los modelos y el tratamiento del terreno. Desde la vista de juego debe poder seguirse el recorrido **punta del muelle → plaza → escalera → campanario**. Trabajar sobre la escena costera que ya existe en el proyecto `isla-pesca-godot`, con los modelos y las mecánicas que ya funcionan.

**Referencia aprobada**

![Pueblo de referencia con viviendas agrupadas en terrazas y mar abierto a la izquierda](pueblo-costero.png)

**Estado previo a los ajustes**

![Captura del puerto jugable antes de la revisión](captura-puerto-antes.png)

## 1. Fijar la cámara antes de mover edificios

En la captura actual destaca la superficie del tejado de la casa con buganvilla y se ve bastante terreno entre las casas. La vista parece más cenital que la referencia. Parte de esa impresión también proviene de la separación entre viviendas y de la altura de las terrazas. Aislar primero la contribución de la cámara.

1. Guardar la transformación de la cámara actual, su tamaño ortogonal y su punto de interés. Capturar la escena sin HUD a la misma relación de aspecto que la referencia, aproximadamente 16:9.
2. Mantener la proyección ortogonal, el giro horizontal, el tamaño ortogonal y el punto de interés. Producir dos ensayos, con la mirada unos 5° y 10° más cerca de la horizontal que en la captura inicial. Son variaciones relativas de prueba. El ángulo original de la ilustración no se conoce.
3. Si la cámara apunta mediante `look_at()`, bajar su posición conservando la distancia horizontal al punto de interés y volver a apuntar al mismo punto. Si gira alrededor de un pivote, ajustar la inclinación del pivote. Evitar que el ajuste cambie a la vez la inclinación y el centro del encuadre.
4. Comparar cuánto se ve de la fachada y del tejado de la casa con buganvilla. Elegir una inclinación que dé presencia a puertas y ventanas y permita seguir viendo al pescador, incluida la salida superior de la escalera.
5. Ajustar después el giro horizontal si hace falta y desplazar la composición del pueblo un poco hacia la derecha para abrir agua a la izquierda. Afinar el tamaño ortogonal al final. Usar como anclas la puerta con buganvilla, la campana y la punta del muelle. Evaluar las tres juntas antes de dar el encuadre por bueno.

## 2. Agrupar viviendas y construir una calle reconocible

La referencia concentra las fachadas en dos grupos separados por la subida central. En el estado actual varias viviendas están rodeadas de césped y se leen como edificios independientes.

- **Frente de la plaza.** Acercar la casa ocre a la casa ancha con buganvilla. Orientar sus puertas hacia el mismo paseo y permitir que sus siluetas se solapen ligeramente desde la cámara. Revisar que el paso ante las puertas siga libre.
- **A la derecha del mercado.** Reunir dos o tres viviendas, alternando una fachada ancha con otra estrecha. Adelantar o retrasar ligeramente sus umbrales para sugerir una calle que sigue la costa. Reservar una separación clara para un callejón que conduzca a algún sitio.
- **Terraza superior.** Colocar las viviendas a lo largo de un camino que llegue a la capilla. Mantener una escala coherente de puertas y ventanas. Conseguir variedad cambiando la posición, orientación y cota de cada casa.
- Evaluar la agrupación desde la cámara elegida y caminando con el pescador. Una superposición convincente en pantalla puede ocultar un acceso o cerrar el paso en el mundo 3D.

## 3. Conectar la escalera con el campanario

Hacer visible el arranque del primer peldaño desde la plaza. Alinear el descanso alto con una calle pavimentada que continúe hacia la entrada de la capilla. Enmarcar un lateral con una vivienda y el otro con un murete bajo y vegetación. Ubicar la capilla de forma que la torre sobresalga entre los tejados y se vea la abertura de la campana. Mantener espacio transitable ante la puerta.

Comprobar que las colisiones enlacen plaza, rampa y descanso sin salto. Subir y bajar también en diagonal. Si un tejado tapa al jugador durante el recorrido, revisar primero la posición del edificio que causa la oclusión.

## 4. Darle escala al suelo y relieve a la ladera

**Plaza.** El suelo actual es un paño claro con unas pocas losas de tamaño y separación parecidos. Aplicar una base melocotón mate con variaciones amplias y sutiles de tono. Concentrar pequeñas losas desiguales ante el umbral principal, al pie de la escalera, frente al mercado y en el acceso al muelle. Orientarlas según el tránsito entre esos puntos. Dejar despejado el centro para que se lean el personaje y las fachadas.

**Ladera.** Romper la gran extensión verde amarillenta con terrazas de bordes pétreos y una senda visible entre las casas. Integrar el corte vertical del extremo izquierdo con peñascos que entren parcialmente en el terreno y arbustos en sus juntas. Usar verdes oliva en parte de la ladera y reservar los pinos anchos para los bordes donde enmarquen la escena.

**Luz.** Conservar la calidez de las fachadas y tejados. Probar un relleno ambiental ligeramente mayor si las sombras largas y oscuras siguen aislando visualmente cada objeto. Revisar el resultado sobre una fachada en sombra y sobre el pavimento soleado antes de cambiar los materiales de todo el pueblo.

## 5. Integrar el agua con la orilla

Estrechar la banda cian delante del malecón y ensanchar las aguas bajas alrededor de rocas o entradas naturales. Variar el ancho siguiendo la forma del fondo. Oscurecer ligeramente el mar abierto hacia el azul petróleo de la referencia. Reducir el grosor y la continuidad de la espuma blanca, sobre todo alrededor de las rocas del lado derecho. Mantener claros los reflejos que señalan la picada.

## 6. Entrega y criterios de aceptación

- Entregar una comparación antes/después a igual resolución y relación de aspecto, sin HUD. Indicar qué inclinación y tamaño ortogonal quedaron configurados.
- Revisar el resultado también en miniatura. Deben distinguirse las dos agrupaciones de viviendas, la escalera como conexión entre niveles y la silueta de la campana.
- Caminar desde el muelle hasta la capilla, volver a bajar y entrar al mercado. Verificar colisiones, visibilidad del jugador y acceso al mostrador.
- Completar un intento de pesca y una venta en el proyecto. Adjuntar una captura durante la picada con el HUD visible para comprobar el contraste de la boya y la posición de los mensajes.
- Anotar los cambios realizados y cualquier limitación observada durante las pruebas.
