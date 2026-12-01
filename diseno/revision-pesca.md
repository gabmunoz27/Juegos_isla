# Revisión de la animación de pesca

Fecha: 2026-12-01
Proyecto: `isla-pesca-godot` (Godot 4.7.2), escena `scenes/pueblo.tscn`

## Problemas encontrados

### Protagonista (`player.gd`, `main.gd`)

- **La caña no estaba en la mano.** Era un nodo hijo del cuerpo (`RodPivot`) que solo copiaba el giro horizontal del modelo. Durante el lance y el tirón quedaba fija mientras los brazos se movían.
- **La boya salía al empezar el lance**, en el mismo fotograma de la pulsación. Volaba hacia el agua mientras el personaje aún empezaba el clip de Meshy, y su posición inicial era la punta de esa caña fija.
- **La boya desaparecía al empezar el tirón**: `_end_fishing()` la borraba en el mismo fotograma de la pulsación. El sedal desaparecía con ella y la caña se ocultaba al terminar el clip `Pull_Radish`.
- **Sedal un fotograma por detrás de la punta.** La boya y el sedal se calculaban antes de que el esqueleto aplicara la pose.

### Pescador del puerto (`pescador_vecino.gd`)

Tenía el mismo problema:
- su caña también estaba fijada al cuerpo;
- la boya salía a 0.35 s de empezar el lance, sin relación con el golpe;
- al recoger, la boya volvía a la caña con un salto de unos 0.6 s en línea recta.

## Cambios

| Archivo | Cambio |
|---|---|
| `scripts/pesca_anim.gd` (nuevo) | Animaciones de pesca hechas en Godot sobre los esqueletos de Meshy (los dos personajes usan los mismos huesos). Monta la caña en la mano derecha con un `BoneAttachment3D`. Cada pose orienta la caña girando la muñeca, así que el agarre es real |
| `scripts/player.gd` | Usa esas fases y emite `line_released` en el momento del golpe. La biblioteca de animaciones ahora es propia, igual que la de los vecinos. Si el jugador se mueve con una acción en curso, la caña se guarda |
| `scripts/main.gd` | Nuevo estado `REELING`. La boya cuelga de la punta durante la preparación, sale de la punta con `line_released` y vuelve por el agua hasta la punta. Hay pez solo si se ha atrapado. La caña se guarda después. La boya y el sedal se calculan después de la animación (`process_priority = 100` y punta calculada con la pose del fotograma) |
| `scripts/aparejo.gd` | Pez dorado hecho con formas simples, sin modelo nuevo. Caña de bambú más clara y algo más gruesa para que se distinga del muelle desde la cámara jugable |
| `scripts/vecinos/pescador_vecino.gd` | Las mismas animaciones y la misma lógica de boya. Mientras camina lleva la caña apoyada en el hombro, inclinada hacia atrás para que no toque el suelo. Al empezar a pescar, la caña pasa a la mano en 0.25 s |

Exportables nuevos en `main.gd` (grupo «Aparejo»):

| Exportable | Valor |
|---|---|
| `hang_length` | 0.38 m |
| `cast_flight_time` | 0.8 s |
| `reel_speed` | 3 m/s |
| `recover_time` | 0.5 s |

### Fases del protagonista

| Fase | Animación (Godot) | Qué pasa |
|---|---|---|
| Preparación | `pesca_lance` 0–0.6 s | La caña va atrás por encima del hombro y la boya cuelga de la punta, a 0.38 m como máximo |
| Golpe | `pesca_lance` 0.6–0.86 s | La caña pasa por delante. **A los 0.74 s sale la boya desde la punta** (`PescaAnim.SUELTA`) |
| Vuelo y caída | — | Curva de 0.8 s hasta el agua y onda al caer |
| Espera | `pesca_espera` (bucle) | Sostiene la caña al frente con una ligera respiración, y la boya flota |
| Picada | `pesca_picada` (bucle) | La punta cabecea, la boya se hunde, suena el aviso y el texto parpadea |
| Tirón | `pesca_tiron` | Clava: la caña sube (solo si el jugador pulsa) |
| Recogida | `pesca_recoger` (bucle) | Caña alta y la mano izquierda gira el carrete. La boya vuelve sin saltos por el agua y sube hasta la punta, con el pez colgando si se atrapó |
| Recuperación | `pesca_guardar` | Baja la caña, la guarda y festeja si hay pez (`Cheer_with_One_Hand_Up`, de Meshy). Después se puede mover |

Los clips de Meshy `Over_Shoulder_Throw` y `Pull_Radish` ya no se usan en la pesca.

## Pruebas

Se hicieron con el juego en marcha y los vecinos activos, simulando pulsaciones reales de la acción `interact`, en una simulación de 60 fotogramas por segundo.

### Protagonista: lance

| Comprobación | Resultado |
|---|---|
| Caña en la mano | Distancia entre la mano y la punta constante en todo el lance (variación 0.0000 m) |
| Preparación | La boya cuelga de la punta: como máximo a 0.38 m, sin salir antes del golpe |
| Salida | A 0.77 s de la pulsación (esperado 0.74 s más el fotograma de entrada), desde la punta (0.38 m), con la punta a 1.0 m por delante del jugador |
| Caída | La boya queda sobre el agua y empieza la espera |

### Protagonista: casos de juego

| Caso | Resultado |
|---|---|
| Captura | Pica, la boya se hunde y la punta cabecea. Al pulsar, la boya sigue y recoge en 1.97 s con avance máximo de 0.05 m por fotograma. El pez cuelga del anzuelo. La boya llega a la punta (0.38 m) antes de quitarse. La caña se guarda en la recuperación. Peces 0 → 1 |
| Fallo (el pez se escapa) | Recoge sin pulsar y sin pez en 2.23 s. No suma |
| Intento temprano | Pulsar durante la espera recoge sin pez. No suma |
| Reintento | Una pulsación justo al terminar se ignora (pausa de 0.5 s). Después vuelve a lanzar con normalidad |
| Pulsaciones repetidas | 5 durante el lance no lo interrumpen. 3 en la picada cuentan un solo pez. Durante la recogida se ignoran |
| Venta | En el quiosco, monedas 0 → 3 y la señal `sold` llega con 1 pez (la frutera reacciona) |
| Recarga a mitad de lance | En `pueblo.tscn` y en `main.tscn` no quedan boyas sueltas, la pesca vuelve al estado inicial y la caña queda guardada |

### Pescador del puerto

- **Ciclo completo en 25 s:** caña en la mano, boya colgando antes del golpe y vuelta a la punta antes de quitarse.
- **Movimiento de la boya:** sin teletransportes. El paso más largo es de 0.355 m por fotograma, en el golpe, cuando la punta va a unos 20 m/s.

### Prueba de Codex

`pruebas/pesca.gd` pasa entera: 13 de 13 OK.

## Clips

Los dos clips están en `diseno/clips/`. Duran 24 s a 30 fotogramas por segundo, sin audio, y muestran captura, fallo por escape e intento temprano seguidos.

| Archivo | Contenido |
|---|---|
| `pesca-camara-jugable.mp4` | Cámara jugable completa, tal como se juega |
| `pesca-camara-jugable-ampliado.mp4` | Los mismos fotogramas, recorte 2× del final del muelle, grabado a 1920×1080 |

## Límites y peticiones de arte

- **Tamaño en pantalla:** desde la cámara jugable (tamaño 22) el pescador mide unos 60 px de alto a 1080p. Los gestos de muñeca y el carrete apenas se distinguen. Lo que más se lee es la caña clara, la boya y el sedal. Si queréis más detalle, haría falta acercar la cámara mientras se pesca.
- **Pez:** es provisional, hecho con dos formas simples. **Petición de arte:** un pez pequeño (unos 25 cm) con la boca arriba para colgar del anzuelo y, si es posible, una caña con carrete en el mismo estilo que los personajes.
- **Poses hechas en Godot:** solo mueven brazos y muñecas, y piernas y tronco mantienen la pose quieta. Un clip de Meshy de lance con caña, si existe en la biblioteca, daría más peso al cuerpo; la caña seguiría en la mano con el mismo montaje.
- **Audio:** sin sonidos de carrete ni de salpicadura al recoger. Solo está el aviso de picada que ya existía.
- **Git:** no he hecho commits. Tu commit `6cb9d24` recoge el código. Después cambié solo el color y el grosor de la caña y el color del pez en `scripts/aparejo.gd`, y he añadido los clips y esta nota.
