extends Vecino
## Frutera: detrás del mostrador → extremo de las cajas → centro del puesto,
## con pausas de 6–12 s. Ordena la fruta, mira a la plaza, saluda una vez
## cuando llega el jugador y atiende desde el mostrador cuando hay venta.

@export var pausa_min: float = 6.0
@export var pausa_max: float = 12.0
## Radio alrededor de SellSpot en que cuenta que el jugador "llega".
@export var radio_llegada: float = 4.0

const ORDENAR := &"Female_Stand_Pick_Fruit_Basket"
## Saludo de Meshy: la mano queda pegada a la cara vista desde la cámara
## alta, así que el saludo usa SALUDO_AMPLIO (creado en Godot).
const SALUDAR := &"Wave_One_Hand"
const SALUDO_AMPLIO := &"saludar_amplio"
## Marcadores (Rutas/Frutera) para salir del puesto hasta el sitio del saludo.
const SALIDA := ["SalidaIzq", "Saludo"]
## Marcha algo más viva al salir a saludar (m/s).
@export var velocidad_saludo: float = 1.3

var _venta_pendiente: bool = false
var _saludo_pendiente: bool = false
var _jugador_dentro: bool = false
var _sell_spot: Node3D


func _ready() -> void:
	super._ready()
	_rutina.call_deferred()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _sell_spot and is_instance_valid(jugador):
		var dentro := distancia_plana(jugador.global_position, _sell_spot.global_position) < radio_llegada
		if dentro and not _jugador_dentro:
			_saludo_pendiente = true
		_jugador_dentro = dentro


## Saludo con el brazo derecho abierto y alto, separado de la cabeza, para
## que la mano se lea desde la cámara jugable.
func _crear_gestos() -> void:
	var base := PosesHuesos.instantanea(ap, skel, &"Idle", 0.0)
	var arriba_a := PosesHuesos.copiar(base)
	PosesHuesos.brazo(skel, arriba_a, "Right", Vector3(-1.0, 0.2, 0.15), Vector3(-0.8, 0.6, 0.15))
	var arriba_b := PosesHuesos.copiar(base)
	PosesHuesos.brazo(skel, arriba_b, "Right", Vector3(-1.0, 0.2, 0.15), Vector3(-0.5, 0.86, 0.15))
	var claves := [[0.0, base], [0.35, arriba_a]]
	var t := 0.35
	for i in 4:
		t += 0.3
		claves.append([t, arriba_b if i % 2 == 0 else arriba_a])
	claves.append([t + 0.45, base])
	ap.get_animation_library(&"").add_animation(SALUDO_AMPLIO, PosesHuesos.crear(ap, skel, claves,
		PackedStringArray(["RightShoulder", "RightArm", "RightForeArm"]), t + 0.45, false))


func _rutina() -> void:
	rutinas.venta.connect(func(_n: int) -> void: _venta_pendiente = true)
	_sell_spot = rutinas.main.get_node_or_null("Markers/SellSpot") if rutinas.main else null
	await esperar(azar(0.2, 2.0))
	var turno := ["Mostrador", "Cajas", "Centro"]
	while true:
		for nombre in turno:
			await _ir(nombre)
			await _pausa_en_puesto(nombre)


func _ir(nombre: String) -> void:
	var m := rutinas.punto("Frutera/" + nombre)
	await ir_a(m.global_position)
	await girar_a(m.global_rotation.y)
	quieto(0.25)


func _pausa_en_puesto(nombre: String) -> void:
	var dur := azar(pausa_min, pausa_max)
	var t := 0.0
	var ordeno := false
	while t < dur:
		# El saludo va antes: si el jugador vende nada más llegar, la entrega
		# se hace fuera, a la vista, tras saludar.
		if _saludo_pendiente:
			await _saludar()
			continue
		if _venta_pendiente:
			await _atender()
			return
		if not ordeno and nombre != "Centro":
			ordeno = true
			mirada.soltar()
			var antes := tiempo
			await actuar(ORDENAR, 0.3)
			quieto(0.3)
			t += tiempo - antes
			continue
		# Mira hacia la plaza mientras espera.
		mirada.mirar(null, rutinas.punto("Frutera/Plaza").global_position, 0.8)
		t += await _tick
	mirada.soltar()


## Sale por el lateral izquierdo del puesto hasta su esquina delantera, de
## cara a la cámara jugable: así se ven la mano que saluda y la fruta del
## mostrador. Si el jugador vende mientras tanto, le atiende allí mismo.
func _saludar() -> void:
	_saludo_pendiente = false
	if not is_instance_valid(jugador):
		return
	var volver := global_position
	var giro_antes := rotation.y
	mirada.mirar(jugador, Vector3.ZERO, 1.0)
	for n in SALIDA:
		await ir_a(rutinas.punto("Frutera/" + n).global_position, false, velocidad_saludo)
	await girar_hacia(jugador.global_position)
	await actuar(SALUDO_AMPLIO, 0.25)
	if _venta_pendiente:
		_venta_pendiente = false
		await girar_hacia(jugador.global_position)
		await _entregar()
	quieto(0.3)
	await esperar(0.6)
	for i in range(SALIDA.size() - 2, -1, -1):
		await ir_a(rutinas.punto("Frutera/" + SALIDA[i]).global_position, false, velocidad_saludo)
	mirada.soltar()
	await ir_a(volver)
	await girar_a(giro_antes)
	quieto(0.25)


## Venta: vuelve detrás del mostrador, mira al jugador y le "entrega" la compra.
func _atender() -> void:
	_venta_pendiente = false
	_saludo_pendiente = false
	await _ir("Mostrador")
	await _entregar()
	mirada.soltar()


## Gesto de entregar la compra (tramo del clip de ordenar la fruta).
func _entregar() -> void:
	if is_instance_valid(jugador):
		mirada.mirar(jugador, Vector3.ZERO, 1.0)
	await actuar(ORDENAR, 0.25, 1.2, 0.4, 1.9)
	quieto(0.3)
	await esperar(1.5)
