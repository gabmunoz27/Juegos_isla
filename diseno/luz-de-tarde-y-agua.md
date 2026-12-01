# Puerto costero · Luz de tarde y agua en movimiento

## Encargo para el desarrollador

Implementa una pasada de iluminación y agua en el pueblo jugable de Godot. Usa el encuadre y la distribución actuales. La referencia artística es `Models/pueblo-costero.png`, dentro de la carpeta `Proyecto isla`. El objetivo es una tarde cálida, con la plaza color durazno y el puerto azul petróleo. Desde la cámara quieta deben percibirse ondas lentas y debe distinguirse algo del fondo en la orilla.

### 1. Iluminación del pueblo

Trabaja en `isla-pesca-godot/scenes/pueblo.tscn`. El nodo Sun ya tiene un color cálido y energía 1,15. El entorno aporta relleno lavanda con energía 0,8. Guarda una captura inicial y ajusta primero la dirección del sol. Como ensayo, bájalo a una elevación aproximada de 20–30° sobre el horizonte y haz que ilumine lateralmente la plaza. Comprueba hacia dónde caen las sombras del farol y del pescador.

Prueba un tono albaricoque claro para el sol y conserva relleno frío suficiente para leer puertas y ventanas en sombra. Busca zonas de luz melocotón sobre el pavimento y sombras malva bajo los aleros. Los tejados ya son intensos. Si pasan a rojo saturado, revisa la saturación global actual de 1,1 y la exposición. Ajusta con el pescador y la iglesia visibles. El agua abierta debe conservar su azul.

### 2. Movimiento visible desde la cámara de juego

Ajusta `shaders/water_pueblo.gdshader`. Ya usa TIME, con altura de onda de 0,025 y una modulación de color de 0,035. Sus destellos usan posiciones y tiempos redondeados. Añade dos patrones de ondulación suaves en coordenadas del mundo, con direcciones ligeramente distintas, longitudes diferentes y desplazamiento continuo. Usa su pendiente para modular las normales o la luz de la superficie. Empieza con ondas de entre 1 y 3 m y velocidades de 0,15 a 0,35 m/s. Ajusta a la escala que se perciba desde el muelle.

Deja que aparezcan y se desvanezcan algunos trazos cortos y alargados de luz sobre las crestas. Su contraste debe ser suficiente para apreciar movimiento al dejar el mando quieto. Reserva los destellos más claros para zonas pequeñas. La malla actual mide 220 m por lado con 50 subdivisiones por eje: las ondulaciones pequeñas conviene resolverlas en el fragmento. Mantén mínimo el desplazamiento vertical para que los cascos y la boya sigan tocando el agua.

La máscara costera usa R para los bajos, G para la espuma y B para las siluetas sumergidas. Mantén su proyección anclada al mundo. Usa G para limitar la espuma a las zonas de contacto y anima suavemente sus bordes para que los trazos avancen, retrocedan y se fragmenten. El contorno de la costa debe permanecer estable.

### 3. Transparencia localizada

El shader actual escribe ALBEDO y EMISSION y dibuja las rocas de B oscureciendo el color. Para transparencia real, comprueba que haya fondo visible bajo la orilla. Si hace falta, coloca un lecho sencillo de arena apagada y algunas piedras facetadas bajo el nivel del agua, sobre todo junto al saliente izquierdo y cerca del muelle lateral.

Usa R para graduar ALPHA. Como primera prueba, usa 0,80–0,88 de opacidad en los bajos y 0,98–1,00 en mar abierto. Lleva la espuma hacia opacidad completa. Comprueba la transición desde la cámara fija: debe verse parte de la piedra bajo la superficie junto a la orilla y perderse gradualmente hacia mar abierto. Evita duplicar las mismas siluetas entre las rocas físicas y las pintadas en B.

### 4. Prueba de aceptación

Entrega una comparación antes/después con el mismo encuadre y un clip de 8–10 segundos con el personaje quieto en el muelle. En el clip deben verse el desplazamiento de los reflejos, un pequeño cambio en la espuma y el fondo a través de los bajos. Prueba también una picada: el movimiento ambiental debe dejar legible la boya. Revisa en ejecución la línea de flotación, las sombras y la superposición de agua, cascos y espuma. Anota los parámetros finales que controlan color del sol, velocidad de onda y opacidad.
