extends Vecino
## Atiende en un punto fijo delante del mostrador, de cara a la plaza.

## Radio alrededor de SellSpot en que cuenta que el jugador "llega".
@export var radio_llegada: float = 4.0

const ORDENAR := &"Female_Stand_Pick_Fruit_Basket"
const SALUDO_AMPLIO := &"saludar_amplio"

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
	quieto()
	while true:
		if _venta_pendiente:
			_venta_pendiente = false
			_saludo_pendiente = false
			mirada.mirar(jugador, Vector3.ZERO, 1.0)
			await actuar(ORDENAR, 0.25, 1.2, 0.4, 1.9)
			quieto(0.25)
			mirada.soltar()
		elif _saludo_pendiente:
			_saludo_pendiente = false
			mirada.mirar(jugador, Vector3.ZERO, 1.0)
			await actuar(SALUDO_AMPLIO, 0.25)
			quieto(0.25)
			mirada.soltar()
		await _tick
