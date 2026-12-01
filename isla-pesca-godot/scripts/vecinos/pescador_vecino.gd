extends Vecino
## Pescador del puerto: lancha → cajas del embarcadero lateral → puesto de
## pesca al final del embarcadero → lancha. Prepara el aparejo junto a las
## cajas, lanza con su propia caña (en la mano, animaciones de PescaAnim),
## sedal y boya, espera 15–25 s mirando el agua y recoge el sedal. Saluda a veces al protagonista al cruzarse. Su pesca no toca la
## captura del jugador.

@export var espera_min: float = 15.0
@export var espera_max: float = 25.0
@export var radio_saludo: float = 3.2
@export var pausa_saludo: float = 40.0

const AGACHARSE := &"Male_Bend_Over_Pick_Up"
const SALUDAR := &"Wave_One_Hand"
const COLGADO := 0.38
const VUELO := 0.8
const RECOGIDA := 2.6

var _cana_pivote: Node3D
var _punta: Marker3D
var _boya_colgando: bool = false
## Transform de la caña en la mano para pescar (calibrado por PescaAnim).
var _cana_en_mano: Transform3D
var _mezcla_cana: float = 0.0
var _vel_boya: Vector3 = Vector3.ZERO
var _sedal: MeshInstance3D
var _boya: Node3D
var _ultimo_saludo: float = -1e9
var _lanzando: bool = false


func _ready() -> void:
	super._ready()
	process_priority = 100  # la boya colgada sigue a la punta ya animada
	_sedal = Aparejo.hacer_sedal()
	add_child(_sedal)
	_sedal.top_level = true
	_sedal.global_transform = Transform3D.IDENTITY
	quieto(0.0)
	_rutina.call_deferred()


## Caña en la mano derecha y animaciones de pesca (las mismas que el protagonista).
func _crear_gestos() -> void:
	PescaAnim.crear(ap, skel, PosesHuesos.instantanea(ap, skel, &"Idle", 0.0))
	var cana := PescaAnim.montar_cana(skel)
	_cana_pivote = cana[0]
	_punta = cana[1]
	_cana_en_mano = _punta.get_parent().transform


func _punta_ahora() -> Vector3:
	return PescaAnim.punta_global(skel, _punta)


func _process(delta: float) -> void:
	if _sedal == null:
		return
	_llevar_cana(delta)
	if _boya_colgando and is_instance_valid(_boya):
		# Antes del golpe la boya cuelga de la punta y se balancea.
		var objetivo := _punta_ahora() + Vector3.DOWN * COLGADO
		_vel_boya += (objetivo - _boya.global_position) * 90.0 * delta
		_vel_boya *= exp(-7.0 * delta)
		var p := _boya.global_position + _vel_boya * delta
		if p.distance_to(_punta_ahora()) > COLGADO:
			p = _punta_ahora() + (p - _punta_ahora()).normalized() * COLGADO
		_boya.global_position = p
	if is_instance_valid(_boya):
		Aparejo.dibujar_sedal(_sedal, _punta_ahora(), _boya.global_position + Vector3.UP * 0.1)
	else:
		Aparejo.dibujar_sedal(_sedal, Vector3.ZERO, Vector3.ZERO, false)


## Al caminar con la caña la lleva inclinada hacia atrás, apoyada en el
## hombro: el agarre sigue en la mano y la punta no toca el suelo.
func _llevar_cana(delta: float) -> void:
	var cana := _punta.get_parent() as Node3D
	# 0 = al hombro, 1 = en la mano para pescar; el paso dura un cuarto de segundo.
	_mezcla_cana = move_toward(_mezcla_cana, 1.0 if _lanzando else 0.0, delta * 4.0)
	if not _cana_pivote.visible or _mezcla_cana >= 1.0:
		cana.transform = _cana_en_mano
		return
	var mano := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("RightHand"))
	var dir := (global_basis * Vector3(-0.12, 0.8, -0.6)).normalized()
	var escala := cana.global_basis.get_scale()
	var hombro := Transform3D(Basis(Quaternion(Vector3.UP, dir)).scaled(escala),
			mano.origin + dir * (PescaAnim.LARGO_CANA * 0.5 - PescaAnim.AGARRE))
	var en_mano := mano * _cana_en_mano
	var t := hombro.interpolate_with(en_mano, smoothstep(0.0, 1.0, _mezcla_cana))
	cana.global_transform = Transform3D(t.basis.orthonormalized().scaled(escala), t.origin)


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
	_boya = Aparejo.hacer_boya()
	_boya.name = "BoyaPescador"
	rutinas.add_child(_boya)
	_boya.global_position = _punta_ahora() + Vector3.DOWN * COLGADO
	_vel_boya = Vector3.ZERO
	_boya_colgando = true
	# Preparación y golpe: la boya sale de la punta cuando la caña pasa por delante.
	accion_actual = PescaAnim.LANCE
	ap.speed_scale = 1.0
	ap.play(PescaAnim.LANCE, 0.2)
	await esperar(PescaAnim.SUELTA)
	_boya_colgando = false
	var desde := _boya.global_position
	var hasta := agua.global_position + Vector3(azar(-0.5, 0.5), 0.0, azar(-0.5, 0.5))
	var control := _punta_ahora() + plano(hasta - global_position).normalized() * 1.5 + Vector3.UP * 1.6
	var t := 0.0
	while t < VUELO:
		t += await _tick
		var k := minf(t / VUELO, 1.0)
		_boya.global_position = desde.lerp(control, k).lerp(control.lerp(hasta, k), k)
	await esperar(maxf(0.0, PescaAnim.LARGO_LANCE - PescaAnim.SUELTA - VUELO))
	# Espera con la caña al frente; mira la boya.
	_poner(PescaAnim.ESPERA, 0.2, 1.0, true)
	mirada.mirar(_boya, Vector3.ZERO, 0.8)
	var espera := azar(espera_min, espera_max)
	var trans := 0.0
	var base_y := hasta.y
	while trans < espera:
		trans += await _tick
		if is_instance_valid(_boya):
			_boya.global_position.y = base_y + sin(trans * 2.2) * 0.03
	# Recoge sin prisa: la boya vuelve por el agua y sube hasta la punta.
	_poner(PescaAnim.RECOGER, 0.2, 0.7, true)
	if is_instance_valid(_boya):
		var inicio := _boya.global_position
		var cerca := global_position + plano(inicio - global_position).normalized() * 1.2
		cerca.y = 0.05
		trans = 0.0
		while trans < RECOGIDA:
			trans += await _tick
			var k := minf(trans / RECOGIDA, 1.0)
			var fin := _punta_ahora() + Vector3.DOWN * COLGADO
			_boya.global_position = inicio.lerp(cerca, minf(k / 0.75, 1.0)) if k < 0.75 \
					else cerca.lerp(fin, (k - 0.75) / 0.25)
		_boya.queue_free()
	_boya = null
	await actuar(PescaAnim.GUARDAR, 0.15)
	_cana(false)
	mirada.soltar()
	_lanzando = false
	quieto(0.3)
