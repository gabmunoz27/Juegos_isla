# Isla de pesca (prototipo en Godot 4)

Una isla tropical pequeña vista con cámara ortogonal fija en tres cuartos. Pescas en la punta del muelle, vendes en el quiosco y completas la jornada al juntar 9 monedas.

## Abrirlo

1. Instala Godot 4.3 o una versión más nueva (la estándar, no la .NET).
2. En el Project Manager, elige **Import** y selecciona `project.godot` de esta carpeta.
3. Pulsa el botón ▶ arriba a la derecha, o **Cmd+B** en Mac (**F5** en Windows/Linux). Se abre la escena principal, el pueblo costero (`scenes/pueblo.tscn`).
4. Para jugar en la isla original (`scenes/main.tscn`), ábrela y pulsa **Cmd+R** (*Run Current Scene*).

Usa el renderizador **Compatibility** (OpenGL), que es más liviano en Macs con Intel.

## Controles

| Tecla | Acción |
|---|---|
| W A S D | Caminar (en relación con la cámara) |
| E | Lanzar la boya, tirar cuando pica o vender en el quiosco |

## Cómo se juega

1. Camina hasta la punta del muelle. Abajo aparece **[E] Lanzar la boya**.
2. Entre 2 y 5 segundos después, la boya se hunde y sale una onda. Tienes **1 segundo** para pulsar E.
   Si pulsas antes de tiempo, el pez se asusta.
3. Lleva los peces al quiosco y pulsa E: cada pez vale 3 monedas.
4. Con 9 monedas aparece **Jornada completada**.

Las reglas (monedas por pez, meta, tiempos, radios) y la cámara se ajustan en el Inspector del nodo `Main`.

## Modelos de Meshy

Todos los modelos de `models/` ya están asignados y se generaron con Meshy (imagen a 3D, textura `meshy-n1`):

- Muelle, quiosco, bote, farol, flamenco, lancha y las dos palmeras (`meshy-t2`).
- Pescador (`meshy-t2.5`) con esqueleto y animaciones de Meshy (`pescador_acciones.glb`):
  - Quieto: **Idle** (respira).
  - Al moverse: **correr**.
  - Al lanzar: un tramo de **Over_Shoulder_Throw**; luego sostiene la caña con los brazos al frente.
  - Al atrapar: un tirón de **Pull_Radish** y después **Cheer_with_One_Hand_Up**; ese festejo también se usa al completar la jornada.

  Los tramos y velocidades de cada acción se ajustan en el Inspector de `Player` (grupo «Tramos de las acciones»). La caña solo aparece mientras pesca.

La palmera curvada está en `scenes/props/palm.tscn` y la alta en `scenes/props/palm_tall.tscn`.

Para quitar un modelo y volver a las formas, borra el campo **Model** del nodo `Visual`.

## Cambiar las formas por tus GLB de Meshy

Cada pieza sigue la misma estructura y la colisión **no** depende del modelo:

```
Kiosk (StaticBody3D)
├── Collision (CollisionShape3D)   ← la que usa el juego
└── Visual (Node3D + model_slot.gd) ← formas provisionales
```

1. Copia el `.glb` a `models/` (Godot lo importa solo).
2. Abre la escena de la pieza en `scenes/props/` (o `scenes/player.tscn`) y selecciona `Visual`.
3. Arrastra el `.glb` a **Model** en el Inspector. Las formas se ocultan y aparece tu modelo, también en el editor.
4. Ajusta **Model Scale**, **Model Offset** y **Model Rotation Degrees** hasta que encaje con la colisión
   (para verla, activa Debug → Visible Collision Shapes).

| Pieza | Escena | Imagen de Meshy |
|---|---|---|
| Tramo de muelle | `scenes/props/pier_segment.tscn` | 01-muelle |
| Quiosco | `scenes/props/kiosk.tscn` | 02-quiosco |
| Bote de remos | `scenes/props/rowboat.tscn` | 03-bote |
| Farol | `scenes/props/lantern.tscn` | 04-farol |
| Flotador de flamenco | `scenes/props/flamingo.tscn` | 05-flamenco |
| Lancha | `scenes/props/workboat.tscn` | 06-lancha |
| Palmera curvada / alta | `scenes/props/palm.tscn`, `palm_tall.tscn` | palmera-alta-curvada / palmera-frondosa-alta |
| Pescador | `scenes/player.tscn` | personaje-pescador |

Como el muelle es modular, al cambiar `pier_segment.tscn` se actualizan todos los tramos.
En el pescador, la caña está en `RodPivot` (fuera de `Visual`); de `RodTip` sale el sedal.

## Pueblo costero (`scenes/pueblo.tscn`)

Una cala mediterránea con plaza baja, malecón, muelle de pesca, mercado, escalera a la terraza alta y capilla. Usa el mismo pescador, los mismos controles y las mismas reglas que la isla (`scripts/main.gd`). Se vende en el puesto con toldo a rayas.

- **Niveles:** agua en Y = 0, plaza y muelle en Y = 0,80, terraza alta en Y = 2,24. La escalera tiene 8 peldaños.
- **Piezas:** cada pieza nueva está en `scenes/pueblo/props/` y tiene la colisión, un nodo `Visual` con el GLB de Meshy y una forma provisional. El malecón y la escalera son las escenas de `Models/godot`.
- **Agua:** `shaders/water_pueblo.gdshader` mezcla azul petróleo (#125A70) y turquesa (#269798) según la máscara `textures/pueblo_mascara.png`. En esa máscara, R marca los bajos, G la zona de contacto de la espuma y B las rocas sumergidas pintadas. Con `shallow_strength` en el material del nodo `Water` se ajusta cuánto turquesa se ve.
- **Barcos:** se balancea su nodo `Visual` (opción `target_path` de `bob.gd`); la colisión no se mueve.
- **Regenerar:** el pueblo se monta con `tools/construir_pueblo.gd`, que también contiene los contornos de la costa y las posiciones de las piezas:
  `Godot --headless --path . --script res://tools/construir_pueblo.gd`
  Al regenerar se **sobrescribe** `scenes/pueblo.tscn`. Si la retocaste a mano en Godot, haz antes una copia.

Modelos generados en Meshy para el pueblo (Image to 3D, meshy-t2 + textura meshy-n1), en `models/pueblo/`:
casa_pescador, casa_estrecha, casa_plaza, capilla, roca_orilla, penasco, cipres, pino, puesto_mercado, mesita_sombrilla, arbusto_redondo, buganvilla, macetero_planta, cajas, bandera, poste_amarre.

Capturas: `captura-pueblo.png` (vista general sin interfaz), `captura-pueblo-picada.png` (picada con interfaz), `comparacion-pueblo.png` (antes/después con miniaturas) y `ensayos-camara.png` (inclinación 40°, 35° y 30°).

### Revisión visual del puerto

- **Cámara** (nodo `Pueblo`, grupo *Cámara*): ortogonal, inclinación **30°** (antes 40°), giro **45°**, tamaño **28**, foco **(-1,2; 1,2; -0,4)** (antes (2; 1,2; -2)). La cámara antigua está en `captura-pueblo-antes.png`.
- **Casas:** dos frentes alrededor de la escalera. A la izquierda, la casa con buganvilla y la casa ocre. A la derecha del mercado, una casa ocre y otra coral, con un callejón entre ellas. Una calle alta lleva a la capilla, y hay una fila de fondo en una terraza intermedia con borde de piedra.
- **Escalera:** mide 3,36 m de ancho (escala 1,4 en X). Su descanso continúa en la calle empedrada hasta la puerta de la capilla, con un murete y arbustos a la derecha y una casa a la izquierda.
- **Paso cerrado:** el `MureteIzquierdo` cierra el paso por detrás de las casas de la plaza, porque ahí los tejados tapaban al pescador.
- **Suelo:** `shaders/suelo.gdshader` da variaciones amplias de tono a la plaza, la calle y la ladera. Las losas se agrupan ante la puerta principal, al pie de la escalera, frente al mercado y en el acceso al muelle.
- **Agua:** la banda turquesa es estrecha delante del malecón y más ancha junto a rocas y ensenadas. La espuma es más fina y discontinua (más escasa a la derecha). El mar abierto es algo más oscuro.

### Luz de tarde y agua en movimiento

Todos estos valores se fijan en `tools/construir_pueblo.gd` (luz) y en `shaders/water_pueblo.gdshader` (agua). También se pueden retocar en el editor: nodo `Sun`, `WorldEnvironment` y el material del nodo `Water`.

- **Sol** (`Sun`): está a 24° sobre el horizonte, con un giro de -70°. Entra desde el mar por la izquierda y roza la plaza, y las sombras del farol y del pescador caen hacia el fondo a la derecha. Su color es albaricoque claro, `Color(1.0, 0.8, 0.62)`, con energía 1,15 y opacidad de sombra 0,65. Antes estaba a 35,5° con el color `Color(1, 0.8, 0.6)`.
- **Entorno:** relleno lavanda `Color(0.74, 0.67, 0.9)` con energía 0,7, saturación 1,0 (antes 1,1) y exposición 1,0.
- **Pavimento:** la plaza es durazno, `Color(0.84, 0.58, 0.47)` / `Color(0.78, 0.52, 0.46)`, y la calle y las losas se oscurecieron en la misma proporción.
- **Ondas:** hay dos trenes en coordenadas del mundo que se resuelven en el fragmento:

  | Tren | Longitud | Velocidad | Dirección |
  |---|---|---|---|
  | `wave1` | 2,6 m | 0,28 m/s | (0,3; -1) |
  | `wave2` | 1,5 m | 0,18 m/s | (-0,5; -1) |

  - Su pendiente inclina la normal y aclara u oscurece el color (`ripple_contrast` 0,09).
  - Sobre las crestas aparecen trazos cortos (`glint_strength` 0,32) y algunos destellos puntuales (`sparkle_strength` 0,7).
  - El desplazamiento vertical sigue siendo mínimo (`wave_height` 0,02).
- **Espuma:**
  - G guarda un degradado desde el contacto con la roca o el muro, apagado por tramos para que la espuma sea discontinua.
  - El borde de la espuma sube y baja por ese degradado (`foam_speed` 0,55, `foam_reach` 0,22, `foam_width` 0,07), así avanza y retrocede sin que se mueva la costa.
- **Transparencia:**
  - La opacidad es `shallow_alpha` 0,8 en los bajos y `deep_alpha` 0,99 en mar abierto, y la espuma es opaca.
  - Debajo hay un `LechoMarino` de arena apagada, que baja de -0,8 m junto a la orilla a -3,2 m mar adentro.
  - Hay 14 piedras sumergidas (`PiedrasSumergidas`) junto al saliente izquierdo, los embarcaderos y el arranque del muelle. En esos puntos se quitaron las rocas pintadas en B para que no salgan duplicadas.
- **Orden de dibujado:** el agua tiene `render_priority` -1 para que las ondas de la picada se dibujen encima.

Capturas:
- `captura-luz-antes.png` y `captura-luz-despues.png`: mismo encuadre, sin interfaz.
- `comparacion-luz.png`: antes/después, con un detalle de la orilla izquierda.
- `captura-luz-picada.png`: picada con la interfaz visible.
- `clip-muelle.mp4`: 10 s con el pescador quieto en la punta del muelle.
- `clip-muelle-detalle.mp4`: el mismo clip, ampliado a la orilla izquierda.

## Vecinos del puerto (`scenes/pueblo/vecinos.tscn`)

En el pueblo hay cinco vecinos con rutina propia: el abuelo, la frutera, el niño, el perro y el pescador. También hay dos gaviotas. Todos viven en la escena `scenes/pueblo/vecinos.tscn`, que `pueblo.tscn` incluye como instancia. Los scripts están en `scripts/vecinos/`.

- **Rutas:** los `Marker3D` del nodo `Vecinos/Rutas` están apoyados sobre el suelo real. Se colocaron con un rayo hacia abajo y se pueden mover en el editor.
- **Perchas:** los marcadores de `Vecinos/Perchas` están en la cara superior de cada poste.
- **Coordinación:** `rutinas.gd` coordina a los vecinos.
  - Lleva el juego de pelota del niño y el perro, con una sola pelota, y las reservas de postes de las gaviotas.
  - Gestiona las reacciones: a la venta, a las gaviotas en vuelo y al perro.
  - Todo ese estado vive en la escena, así que al recargar no quedan pelotas duplicadas ni postes reservados.
- **Desplazamiento:** el proyecto no tiene navegación por malla. Los vecinos recorren sus marcadores por distancia y tiempo, y giran antes de cada acción. Ceden el paso si el jugador está justo delante. La velocidad de la animación se ajusta a la zancada.
- **Ajustes:** tiempos, velocidades y distancias son propiedades exportadas de cada vecino (por ejemplo `sentado_min`/`sentado_max` del abuelo, `pausa_ladrido` del perro o `reposo_min`/`reposo_max` de las gaviotas).
- **Regenerar:** se hace con dos órdenes, en este orden:
  `Godot --headless --path . --script res://tools/construir_vecinos.gd`
  `Godot --headless --path . --script res://tools/construir_pueblo.gd`
  `construir_vecinos.gd` coloca la banca y calibra su altura con la cadera del abuelo sentado.
- **Pesca y venta:** `main.gd` emite ahora `sold` y `fishing_changed` y suena un aviso corto en la picada. El perro no ladra mientras el jugador pesca. La boya del protagonista y la del pescador salen de `scripts/aparejo.gd`, cada una como instancia propia.

### Animaciones

| Vecino | De Meshy (Animate, sobre su rig) | Creadas en Godot |
|---|---|---|
| Abuelo | Walking (incluida con el rig), Idle (0), Stand_to_Sit_Transition_M (57), Chair_Sit_Idle_M (33), Sit_to_Stand_Transition_M (53) | Giro de cabeza hacia los botes y las gaviotas (`MiradaHueso`). Compensación de la cadera entre clips para que no salte en la banca |
| Frutera | Walking, Idle (0), Female_Stand_Pick_Fruit_Basket (278) para atender la venta, Wave_One_Hand (290, ya no se usa en el saludo) | `saludar_amplio`: brazo derecho abierto para que la mano se lea desde la cámara jugable. Permanece delante del mostrador desde el inicio y atiende desde ese mismo punto |
| Niño | Walking y Running (incluidas con el rig), Idle (0), Female_Crouch_Pick_Throw_Forward (280), de la que se usa solo el tramo de agacharse y recoger (0–1,55 s) | `sostener`, `lanzar_abajo` (suelta a 0,6 s) y `aplaudir`, hechas sobre los huesos de los brazos a partir de la pose Idle. Mirada al perro y a la pelota |
| Pescador | Walking, Idle (0), Wave_One_Hand (290), Male_Bend_Over_Pick_Up (276), Over_Shoulder_Throw (421): el lance de 2,35–3,5 s y la pose de espera de 1,9 s, como el protagonista | Mirada a la boya y al protagonista |
| Perro | Ninguna. La API de Meshy solo crea rigs bípedos y rechazó los clips de perro | Todas, con la malla separada en piezas: `quieto`, `menear`, `caminar`, `correr`, `caminar_boca`, `correr_boca`, `sentado`, `olfatear`, `invitar`, `ladrar` (mandíbula, cabeza y pecho sincronizados con el sonido), `recoger` y `soltar` |
| Gaviotas | Ninguna | Todas, con las alas en pivotes de hombro: `posada`, `agacharse`, `aleteo_rapido`, `aletear`, `planear`, `frenar` y `plegar`, más el giro de cabeza al estar posada |

Los modelos nuevos de Meshy están en `models/vecinos/`. Son abuelo, frutera, niño, pescador, perro, gaviota (alas abiertas), banca y pelota, hechos con Image to 3D (meshy-t2.5 o meshy-t2, textura meshy-n1). Coste: 184 créditos.

Clips de prueba: `clip-nino-perro.mp4` (invitación, lanzamiento, recogida y devolución, con el ladrido) y `clip-gaviota-vuelo.mp4` (despegue, vuelo, aterrizaje y plegado).
