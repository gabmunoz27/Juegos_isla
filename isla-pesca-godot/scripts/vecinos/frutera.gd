extends Vecino
## Frutera: detrás del mostrador → extremo de las cajas → centro del puesto,
## con pausas de 6–12 s. Ordena la fruta, mira a la plaza, saluda una vez
## cuando llega el jugador y atiende desde el mostrador cuando hay venta.

@export var pausa_min: float = 6.0
@export var pausa_max: float = 12.0
## Radio alrededor de SellSpot en que cuenta que el jugador "llega".
@export var radio_llegada: float = 4.0

const ORDENAR := &"Female_Stand_Pick_Fruit_Basket"
const SALUDAR := &"Wave_One_Hand"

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
		if _venta_pendiente:
			await _atender()
			return
		if _saludo_pendiente:
			await _saludar()
			continue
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


func _saludar() -> void:
	_saludo_pendiente = false
	if not is_instance_valid(jugador):
		return
	var giro_antes := rotation.y
	mirada.mirar(jugador, Vector3.ZERO, 1.0)
	await girar_hacia(jugador.global_position)
	await actuar(SALUDAR, 0.25, 1.1, 0.3, 2.6)
	quieto(0.3)
	await girar_a(giro_antes)


## Venta: vuelve detrás del mostrador, mira al jugador y le "entrega" la compra.
func _atender() -> void:
	_venta_pendiente = false
	_saludo_pendiente = false
	await _ir("Mostrador")
	if is_instance_valid(jugador):
		mirada.mirar(jugador, Vector3.ZERO, 1.0)
	await actuar(ORDENAR, 0.25, 1.2, 0.4, 1.9)
	quieto(0.3)
	await esperar(1.5)
	mirada.soltar()
