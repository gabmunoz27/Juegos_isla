# Guía de desarrollo · Pueblo costero de pesca

**Objetivo.** Ampliar el prototipo de pesca con una cala mediterránea explorable en Godot 4.7.2 y GDScript. El jugador aparece en una plaza, puede subir a una capilla, bajar al puerto, pescar desde un muelle y vender sus capturas en el mercado. La composición, la paleta y las siluetas se basan en la siguiente imagen.

![Referencia aprobada del pueblo costero, con plaza baja, muelles y capilla en la ladera](pueblo-costero.png)

## 1. Punto de partida y recursos

La captura del prototipo muestra al pescador, la isla, el muelle, las embarcaciones, el quiosco y una interfaz con el objetivo de nueve monedas. Antes de intervenir, ejecutar el proyecto e identificar qué escenas y scripts controlan al jugador, la pesca, la venta y la interfaz. Comprobar cuáles de esos sistemas ya funcionan de principio a fin.

Crear una escena nueva para el pueblo dentro del mismo proyecto. Reutilizar el jugador, sus controles y el inventario existentes. Conservar la isla como escena de comparación durante el desarrollo. Los nombres de nodos y escenas existentes deben comprobarse en el proyecto.

Los enlaces siguientes son relativos. Para compartir la guía, colocar el Markdown y los archivos enlazados en la misma carpeta.

| Recurso | Contenido y destino |
|---|---|
| [Imagen del pueblo](pueblo-costero.png) | Referencia principal para cámara, distribución, alturas y color. |
| [Piezas del pueblo](pueblo-meshy.zip) | Tres casas, roca de orilla, peñasco, puesto de mercado y ciprés. |
| [Mobiliario y arbustos](plaza-meshy.zip) | Mesita con sombrilla, arbusto verde, buganvilla baja y macetero vacío. |
| [Macetero con planta verde](macetero-con-planta-verde.png) | Pieza completa para colocar a ambos lados de las entradas. |
| [Complementos del puerto](complementos-puerto.zip) | Capilla con campanario, pino mediterráneo, malecón, escalera, cajas apiladas, bandera con pez y poste de amarre. Incluye las escenas editables `godot/malecon.tscn` y `godot/escalera.tscn`. |
| [Piezas de la isla](isla-meshy.zip) | Muelle modular, quiosco, bote de remos, farol, flotador de flamenco y lancha de cabina. Reutilizar los modelos ya importados que correspondan al puerto. |
| [Pescador](personaje-pescador.png) | Referencia del protagonista. Usar su modelo jugable como patrón de escala. |
| [Palmera curvada](palmera-alta-curvada.png) y [palmera frondosa alta](palmera-frondosa-alta.png) | Vegetación disponible para dar continuidad con la isla. En la ladera del pueblo predominan los pinos y cipreses. |

Los PNG sirven como entradas individuales para Meshy. Las dos escenas TSCN se pueden copiar directamente al proyecto. Ambas se cargaron en Godot 4.7.2. La transitabilidad se debe probar con el controlador real del juego.

## 2. Distribución y cámara

La tierra debe continuar fuera de la pantalla por detrás y por la derecha. El agua ocupa el primer plano y la izquierda. Desde la cámara de juego se ve una cala abierta, con la plaza entre la primera fila de casas y el malecón. Este contorno es el cambio principal respecto a la isla circular del prototipo.

| Zona en pantalla | Disposición | Función |
|---|---|---|
| Primer plano e izquierda | Mar abierto, con espacio libre alrededor de la punta del muelle. | Mostrar el lanzamiento y la picada. |
| Centro | Plaza baja amplia, delimitada por el muro de piedra. | Aparición y distribución hacia el mercado, el puerto y la escalera. |
| Centro hacia abajo a la izquierda | Muelle principal conectado a la plaza y orientado en diagonal. | Recorrido de pesca y punto de lanzamiento. |
| Derecha de la escalera | Puesto con toldo a rayas, mostrador hacia la plaza, mesita a un lado. | Venta de pescado. |
| Fondo | Escalera visible entre grupos de viviendas y terraza superior transitable. | Segundo recorrido explorable. |
| Fondo a la derecha del centro | Capilla ligeramente elevada. Dejar visible el hueco de la campana. | Destino del paseo y punto de orientación. |
| Extremos laterales | Peñascos, árboles y embarcaderos pequeños. | Enmarcar la cala y señalar el límite del recorrido. |

Usar una cámara 3D ortogonal elevada en tres cuartos. Empezar con la orientación del prototipo y ajustar el tamaño ortogonal mirando simultáneamente al personaje, la punta del muelle y el campanario. Las fachadas deben conservar suficiente altura en pantalla para reconocer puertas y ventanas. Revisar el encuadre también con el contador y los avisos visibles.

Hacer la primera prueba con tres cajas como casas, una plataforma superior, la escalera y el muelle. Desde el punto de aparición deben reconocerse la ruta de pesca, el mercado y la subida. Corregir las posiciones antes de añadir vegetación.

## 3. Terreno y superficies transitables

1. Dibujar un contorno irregular de tierra con una entrada amplia para el agua y dos salientes rocosos. Construirlo con polígonos extruidos en Godot o con una malla low poly sencilla. Incluir caras laterales visibles y una superficie superior continua.
2. Definir dos niveles. El inferior es una plaza de piedra cálida. El superior sostiene viviendas, vegetación y capilla. El suelo debe extenderse detrás de las casas hasta salir de cámara.
3. Como punto de partida, situar el agua en Y = 0 m y la plaza y el tablero del muelle en Y = 0,80 m. Con la escalera incluida, la terraza superior quedaría en Y = 2,24 m. Son medidas iniciales ajustables a la escala del pescador.
4. Instanciar tramos de malecón de 4 m de longitud y 1 m de alto. Con la base en Y = −0,20 m, la coronación queda al nivel propuesto de la plaza. Girar cada tramo alrededor del eje vertical siguiendo la forma de la cala. Revisar las juntas desde arriba y cubrir huecos en esquinas con piezas cortas. Alinear el acceso al muelle.
5. Colocar la escalera de ocho peldaños. Su anchura es de 2,40 m, su recorrido horizontal de 2,88 m y su desnivel de 1,44 m. El punto bajo debe coincidir con el suelo de la plaza y el alto con el descanso superior. Dejar paso suficiente en ambos extremos. La colisión en rampa facilita el recorrido continuo.
6. Añadir colisiones sencillas al suelo, las casas, las rocas grandes y los puestos. Probar caminando en diagonal en las uniones entre superficies. Colocar las cajas, macetas y postes de forma que se pueda girar en la punta del muelle y frente al mostrador.

## 4. Agua y contacto con la orilla

**Color y profundidad aparente.** Extender un plano de agua más allá de todo el encuadre. Probar azul petróleo `#125A70` para el mar abierto y turquesa `#269798` para las aguas bajas. Evaluar ambos tonos bajo la iluminación final. Crear una máscara vista desde arriba que marque en blanco las aguas bajas y en negro las profundas. El material mezcla ambos colores según esa máscara. Alinear sus coordenadas con el terreno para que los bajos sigan la costa aunque se mueva la cámara.

**Forma de los bajos.** Ensanchar la zona turquesa en una pequeña ensenada y estrecharla al pie del muro. Añadir manchas irregulares alrededor de las rocas. La transición debe variar tanto en anchura como en dirección a lo largo de la costa.

**Espuma y fondo.** Añadir trazos finos y discontinuos de un crema claro junto a algunas rocas y puntos del malecón. Dejar intervalos de agua limpia. Sugerir rocas sumergidas mediante unas pocas siluetas angulares oscuras. Con agua opaca pueden pintarse en la textura o el material. Con agua transparente pueden usarse mallas bajo la superficie.

**Movimiento y pesca.** Animar reflejos pequeños y lentos. Reservar el movimiento más reconocible para la picada. Aplicar el balanceo de los botes a sus nodos visuales y mantener estables el punto de lanzamiento y el área de interacción. Probar la boya en agua azul y turquesa. Debe distinguirse en reposo y comunicar el instante de captura incluso con el resto del puerto en movimiento.

## 5. Modelos, colocación y escala

**Viviendas y capilla.** Comenzar con seis a nueve viviendas a partir de tres variantes. La casa ocre sirve para repetir en las terrazas, la coral estrecha añade altura y la casa ancha con buganvilla domina la plaza baja. Variar orden, orientación y separación entre fachadas. Mantener puertas y ventanas a una escala común. Alinear cada entrada con su calle. Colocar la capilla donde la torre sobresalga entre los tejados y dejar un pequeño espacio accesible ante la puerta.

**Mercado y plaza.** Orientar el mostrador hacia el recorrido del jugador. El área de venta queda delante del puesto. Colocar la mesita y su sombrilla a un lado para que el toldo a rayas siga siendo visible. Usar maceteros con planta verde junto a las puertas y buganvillas bajas en otros puntos del paseo. Unas pocas losas irregulares pueden sugerir el camino entre muelle, mercado y escalera.

**Muelle y embarcaciones.** Alinear los tramos de madera y comprobar que sus juntas se atraviesan sin tropiezos. Si hace falta, cubrir el tablero con una colisión continua. Situar el farol cerca de la entrada, las cajas y la bandera a un lado, y los postes de amarre en el borde del malecón. Dejar libre el punto de lanzamiento. Amarrar la lancha paralela al paseo y distribuir los botes junto a los embarcaderos. Ajustar cada casco hasta que la línea de flotación resulte natural.

**Rocas y vegetación.** Situar peñascos grandes en los extremos de la cala y rocas bajas parcialmente sumergidas. Repetirlas con rotaciones, tamaños y profundidades distintos. Colocar cipreses en los huecos verticales entre viviendas y pinos de copa ancha en los extremos de la ladera. Agrupar arbustos junto a desniveles. Comprobar desde cámara que las copas dejan ver al pescador, las puertas y la salida de la escalera.

### Flujo de Meshy a Godot

1. Localizar primero los GLB ya importados. Para cada modelo pendiente, subir a Image to 3D un solo PNG del objeto completo.
2. Revisar la reconstrucción girando el modelo. Inspeccionar la campana y sus huecos, el espacio bajo el toldo, las patas de la mesa, el mástil de la sombrilla y la unión de ramas y copa.
3. Exportar el GLB con materiales. Revisarlo bajo la luz del juego y a la distancia real de cámara. Corregir materiales excesivamente brillantes o texturas con sombras que oscurezcan dos veces la misma fachada.
4. Crear una escena reutilizable por pieza, con un nodo raíz de colocación, un hijo visual y una colisión sencilla cuando afecte al movimiento. Corregir la orientación y la escala en la escena base antes de duplicarla.
5. Usar el centro de la base como punto de colocación para casas, árboles y macetas. En los módulos encajables utilizar un extremo reconocible. En los botes identificar la altura de flotación.
6. Comparar cada modelo con el personaje. Debe caber bajo las puertas, quedar a una altura razonable frente al mostrador y poder cruzar el muelle con holgura.

## 6. Luz y materiales

Iluminar la plaza de lado con una luz direccional cálida y rellenar las sombras con luz ambiental suave. Conservar las diferencias de color entre paredes, troncos y pavimento en sombra. Añadir luz cálida localizada en la puerta en arco de la casa principal y un brillo discreto en el farol.

Usar paredes mate de tonos pastel, tejados terracota, contraventanas verde azulado y sombras suaves. Reservar las superficies más despejadas para la plaza y el mar. Evaluar el resultado con la cámara de juego, prestando especial atención a las siluetas del pescador, la boya, la entrada del mercado y el campanario.

## 7. Bucle de juego e interacciones

Los valores de la tabla son la referencia inicial de diseño. Conservar ajustes que ya se hayan validado con el prototipo y documentar las diferencias al entregar.

| Estado o acción | Resultado esperado |
|---|---|
| Aparición | El pescador aparece sobre la plaza, con el acceso al muelle visible y el contador de peces y monedas actualizado. |
| Movimiento | WASD mueve al personaje en relación con la cámara. Puede llegar al mercado, a la capilla y a la punta del muelle. |
| Preparar el lanzamiento | Al entrar en la zona de pesca aparece **E · Pescar**. Al salir, el aviso desaparece. |
| Lanzar | E orienta al personaje hacia el agua, coloca la boya en un punto despejado y suspende temporalmente el movimiento. Solo hay un intento activo. |
| Esperar y detectar la picada | Tras una espera aleatoria de 2 a 5 segundos, la boya da un tirón y se dibuja una onda visible. |
| Recoger | Pulsar E durante una ventana inicial de 1 segundo concede exactamente un pez. Pulsaciones repetidas cuentan como una sola captura. |
| Terminar el intento | Acierto y fallo retiran la boya y la señal, cancelan los temporizadores del intento y devuelven el control. Debe poder pescarse otra vez. |
| Vender | Con capturas y frente al mercado, **E · Vender** vende el pescado disponible a 3 monedas por pez. Actualizar inventario e interfaz en la misma operación. |
| Completar jornada | Al alcanzar o superar 9 monedas se muestra **Jornada completada**. Debe funcionar vendiendo pez a pez o tres juntos. |

Conectar las zonas nuevas al sistema existente de pesca e inventario. Usar una única fuente para peces y monedas, de la que lean el mercado y la interfaz. Evitar que la pulsación que inicia la pesca se interprete también como recogida o que la misma venta pueda ejecutarse dos veces.

## 8. Orden de implementación

1. Montar la cala, los dos niveles, el malecón, la escalera y el muelle con geometría sencilla. Recorrerlos con el pescador.
2. Conectar pesca y venta en el nuevo mapa y completar una jornada.
3. Fijar la cámara con volúmenes provisionales para las casas, capilla y árboles. Verificar los destinos desde la plaza.
4. Instanciar las viviendas, el mercado, la capilla, los árboles y las rocas. Añadir los botes y detalles pequeños cuando los caminos estén definidos.
5. Ajustar el material del agua, la máscara costera, la espuma, la iluminación y el balanceo de los botes.
6. Repetir el circuito en la versión decorada y registrar las capturas de aceptación.

## 9. Lista de aceptación y entrega

- [ ] El proyecto abre en Godot 4.7.2 y ejecuta la escena del pueblo con todos sus recursos enlazados.
- [ ] Desde la plaza se reconocen el campanario, el mercado y la entrada al muelle. El HUD permite ver los destinos y la boya.
- [ ] El pescador sube y baja la escalera, incluso en diagonal, y cruza la junta entre muelle y plaza sin saltar ni quedar atrapado.
- [ ] El malecón sigue la costa sin huecos visibles. Las puertas están al nivel de las calles y los botes flotan a la altura correcta.
- [ ] Los bajos y la espuma varían con la costa. La boya se distingue tanto en aguas bajas como profundas.
- [ ] Fallar una picada devuelve el control y permite reintentar. Acertar concede exactamente un pez.
- [ ] Se pueden capturar tres peces, venderlos juntos, recibir nueve monedas y completar la jornada. Volver a pulsar venta con el inventario vacío conserva el saldo.
- [ ] Una captura desde la cámara final, con la interfaz oculta, permite comparar el conjunto con la referencia aprobada.
- [ ] Una segunda captura durante la picada, con la interfaz visible, muestra la legibilidad del juego en uso.

**Entrega del desarrollador.** Incluir la escena jugable, sus recursos y materiales, los controles utilizados y la ruta para abrirla desde el proyecto. Adjuntar las dos capturas anteriores e indicar cualquier diferencia relevante respecto al diseño o a las mecánicas acordadas.
