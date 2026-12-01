extends Vecino
## Pescador del puerto: lancha → cajas del embarcadero lateral → puesto de
## pesca al final del embarcadero → lancha. Prepara el aparejo junto a las
## cajas, lanza con su propia caña, sedal y boya, y espera 15–25 s mirando
## el agua. Saluda a veces al protagonista al cruzarse. Su pesca no toca la
## captura del jugador.

@export var espera_min: float = 15.0
@export var espera_max: float = 25.0
@export var radio_saludo: float = 3.2
@export var pausa_saludo: float = 40.0

const AGACHARSE := &"Male_Bend_Over_Pick_Up"
const LANZAR := &"Over_Shoulder_Throw"
const SALUDAR := &"Wave_One_Hand"
# Tramos del lance (los mismos que usa el protagonista).
const LANCE_DESDE := 2.35
const LANCE_HASTA := 3.5
const LANCE_VEL := 1.6
const POSE_ESPERA := 1.9

var _cana_pivote: Node3D
var _punta: Marker3D
var _sedal: MeshInstance3D
var _boya: Node3D
var _ultimo_saludo: float = -1e9
var _lanzando: bool = false


func _ready() -> void:
	super._ready()
	# Caña fija al cuerpo, como la del protagonista (que mira a -Z; aquí +Z).
	_cana_pivote = Node3D.new()
	_cana_pivote.name = "CanaPivote"
	add_child(_cana_pivote)
	var cana := Aparejo.hacer_cana()
	_cana_pivote.add_child(cana)
	cana.position = Vector3(-0.28, 1.15, 0.55)
	cana.rotation = Vector3(1.0, 0, 0)
	_punta = Marker3D.new()
	_punta.name = "Punta"
	_cana_pivote.add_child(_punta)
	_punta.position = cana.position + Basis.from_euler(cana.rotation) * Vector3(0, 0.7, 0)
	_cana_pivote.visible = false
	_sedal = Aparejo.hacer_sedal()
	add_child(_sedal)
	_sedal.top_level = true
	_sedal.global_transform = Transform3D.IDENTITY
	quieto(0.0)
	_rutina.call_deferred()


func _process(_delta: float) -> void:
	if _sedal == null:
		return
	if is_instance_valid(_boya):
		Aparejo.dibujar_sedal(_sedal, _punta.global_position, _boya.global_position + Vector3.UP * 0.1)
	else:
		Aparejo.dibujar_sedal(_sedal, Vector3.ZERO, Vector3.ZERO, false)


func _cana(visible_: bool) -> void:
	_cana_pivote.visible = visible_


func _rutina() -> void:
	await esperar(azar(0.5, 3.0))
	while true:
		await _en_lancha()
		await _caminar(["Paseo", "Cajas"])
		await _preparar_aparejo()
		await _caminar(["Embarcadero", "Puesto"])
		await _pescar()
		await _caminar(["Embarcadero", "Cajas", "Paseo", "Lancha"])


func _caminar(nombres: Array) -> void:
	for n in nombres:
		var destino := rutinas.punto("Pescador/" + n).global_position
		while distancia_plana(global_position, destino) > 0.05:
			# Si se cruza con el protagonista, lo saluda de vez en cuando.
			if jugador_cerca(radio_saludo) and tiempo - _ultimo_saludo > pausa_saludo and not _lanzando:
				_ultimo_saludo = tiempo
				await _saludar()
			await ir_a(destino)
	quieto()


func _saludar() -> void:
	var giro := rotation.y
	mirada.mirar(jugador, Vector3.ZERO, 1.0)
	await girar_hacia(jugador.global_position)
	await actuar(SALUDAR, 0.25, 1.2, 0.3, 2.4)
	mirada.soltar()
	await girar_a(giro)


func _en_lancha() -> void:
	var m := rutinas.punto("Pescador/Lancha")
	await girar_a(m.global_rotation.y)
	mirada.mirar(null, rutinas.punto("Pescador/LanchaMira").global_position, 0.7)
	await actuar(AGACHARSE, 0.3, 1.0, 0.0, 4.6)
	quieto(0.3)
	await esperar(azar(3.0, 6.0))
	mirada.soltar()


func _preparar_aparejo() -> void:
	await girar_a(rutinas.punto("Pescador/Cajas").global_rotation.y)
	await actuar(AGACHARSE, 0.3, 1.0, 0.0, 3.0)
	_cana(true)  # coge la caña de las cajas
	await actuar(AGACHARSE, 0.1, 1.0, 3.0, 5.2)
	quieto(0.3)
	await esperar(1.0)


func _pescar() -> void:
	var agua := rutinas.punto("Pescador/Agua")
	await girar_a(rutinas.punto("Pescador/Puesto").global_rotation.y)
	_lanzando = true
	accion_actual = LANZAR
	ap.play_section(LANZAR, LANCE_DESDE, LANCE_HASTA, 0.2, LANCE_VEL)
	await esperar(0.35)
	_boya = Aparejo.hacer_boya()
	_boya.name = "BoyaPescador"
	rutinas.add_child(_boya)
	var desde := _punta.global_position
	var hasta := agua.global_position + Vector3(azar(-0.5, 0.5), 0.0, azar(-0.5, 0.5))
	var t := 0.0
	while t < 0.7:
		t += await _tick
		var k := minf(t / 0.7, 1.0)
		var p := desde.lerp(hasta, k)
		p.y += sin(k * PI) * 1.8
		_boya.global_position = p
	await esperar(maxf(0.0, (LANCE_HASTA - LANCE_DESDE) / LANCE_VEL - 1.05))
	# Pose de espera con la caña al frente; mira la boya.
	ap.play(LANZAR, 0.25)
	ap.seek(POSE_ESPERA, true)
	ap.pause()
	mirada.mirar(_boya, Vector3.ZERO, 0.8)
	var espera := azar(espera_min, espera_max)
	var trans := 0.0
	var base_y := hasta.y
	while trans < espera:
		trans += await _tick
		if is_instance_valid(_boya):
			_boya.global_position.y = base_y + sin(trans * 2.2) * 0.03
	# Recoge: la boya vuelve hacia la caña.
	ap.play()
	await actuar(AGACHARSE, 0.3, 1.4, 1.2, 2.6)
	if is_instance_valid(_boya):
		var tw := create_tween()
		tw.tween_property(_boya, "global_position", _punta.global_position, 0.6)
		await esperar(0.65)
		_boya.queue_free()
	_boya = null
	_cana(false)
	mirada.soltar()
	_lanzando = false
	quieto(0.3)
