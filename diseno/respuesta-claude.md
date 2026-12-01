# Respuesta de Claude: primera revisión (frutera)

Fecha: 2026-12-01
Proyecto: `isla-pesca-godot` (Godot 4.7.2), escena `scenes/pueblo.tscn`

## Petición

Comprobar si la frutera se ve desde la cámara jugable y ajustar dónde saluda, para que se vean la mano y la fruta sin romper la venta. Usar los modelos existentes.

## Diagnóstico

- **Antes:** saludaba sin moverse, en su sitio detrás del mostrador (8.0, −3.6). Desde la cámara jugable (ortográfica, yaw 45°, pitch 38°, tamaño 22) el mostrador le tapaba el cuerpo. Solo asomaba la cabeza, entre la fruta.
- **Saludo de Meshy:** `Wave_One_Hand` sube la mano a la altura de la cara. Visto desde arriba, en este modelo de cabeza grande, la mano queda pegada a la cabeza y no se distingue.

## Cambios

1. **Sitio del saludo nuevo**, fuera del puesto, junto a su esquina delantera izquierda: marcador `Rutas/Frutera/Saludo` en (6.2, −2.45).
   - Sale por el lateral del puesto (marcador `SalidaIzq` en (6.2, −3.6)) para no atravesar el mostrador.
   - Desde ahí mira al jugador y queda de cara a la cámara.
   - En pantalla aparece por encima del jugador cuando éste está en `SellSpot`, así que no le tapa.
   - Queda a la izquierda de la fruta y no la oculta.
2. **Saludo nuevo hecho en Godot**, `saludar_amplio`, a partir de la pose Idle del mismo esqueleto. El brazo derecho se abre casi horizontal y el antebrazo oscila hacia fuera. La mano queda separada de la cabeza en la vista de juego.
3. **Venta:** se mantiene la señal `sold` → `Rutinas.venta`. Si el jugador vende nada más llegar, la frutera primero sale a saludar y le entrega la compra allí mismo, a la vista. Después vuelve al punto del puesto donde estaba. Si vende con ella ya dentro, atiende desde el mostrador como antes.
4. **Velocidad:** al salir a saludar camina un poco más rápido, 1.3 m/s.

### Archivos tocados

| Archivo | Cambio |
|---|---|
| `tools/construir_vecinos.gd` | Marcadores `SalidaIzq` y `Saludo`. `scenes/pueblo/vecinos.tscn` se ha regenerado con él |
| `scripts/vecinos/frutera.gd` | Recorrido del saludo, gesto `saludar_amplio`, entrega durante el saludo y prioridad del saludo sobre la venta |
| `README.md` | Fila de la frutera en la tabla de animaciones |

No hay modelos nuevos ni créditos de Meshy gastados.

## Pruebas

Las pruebas se hicieron en juego, con todos los vecinos activos.

| Caso | Resultado |
|---|---|
| Visibilidad en la cámara jugable a 1920×1080 | Comprobada en las 8 capturas tomadas durante el saludo: mano derecha y cabeza visibles. Cuerpo entero visible y la fruta del mostrador despejada. Antes solo asomaba la cabeza |
| Llegar y vender enseguida | Sale, saluda y entrega la compra fuera; vuelve a su sitio. Monedas 0 → 6 con 2 peces |
| Vender con ella ya dentro del puesto | Atiende desde el mostrador. Monedas 6 → 9 |
| Irse y volver | Vuelve a salir a saludar y regresa a su rutina de mostrador, cajas y centro |

## Capturas

Las dos capturas están en `diseno/capturas/`:

- `frutera-saludo-camara-jugable.png`: fotograma completo del juego a 1920×1080 durante el saludo.
- `frutera-saludo-antes-despues.png`: la misma zona del puesto ampliada. A la izquierda, antes (tapada tras el mostrador); a la derecha, después (saludando junto a la esquina).

## Límites y peticiones de arte

- **Tamaño en pantalla:** con la cámara jugable actual (tamaño 22) la frutera mide unos 60 px de alto a 1080p. El gesto se lee, pero la mano son pocos píxeles. Si queréis que destaque más, hay dos opciones de diseño:
  - acercar la cámara al mercado;
  - dar a la frutera un color de ropa más contrastado con el suelo rosado. Hoy delantal y falda son de tonos cálidos parecidos al suelo.
- **Venta desde el mostrador:** cuando la venta llega con ella ya dentro, la entrega sigue viéndose a medias tras el mostrador. Es la venta original, que se ha conservado tal cual. Se puede mover también fuera si queréis.
- **Petición de arte (opcional):** una versión del puesto con el mostrador delantero más bajo, unos 20–30 cm menos, para que la frutera se lea entera desde la cámara también cuando trabaja dentro. No es necesaria para el saludo actual.
- **Interpretación:** he entendido "la fruta" como la fruta del mostrador. Si queríais que la frutera saludara con una pieza de fruta en la mano, hace falta un modelo de fruta suelta (una naranja o un limón), o separar una de las del puesto.
- **Carpeta compartida:** cuando hice esta revisión, `Models/imagenes` todavía no existía en `/Users/aithanagabrielle/Documents/Proyecto isla`. No la he necesitado, porque he usado los modelos de `models/vecinos/`.
- **Git:** no he hecho commits; quedan para la entrega de Codex.
