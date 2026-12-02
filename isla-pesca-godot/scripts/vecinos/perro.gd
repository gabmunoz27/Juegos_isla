extends Habitante
## Perro amarillo. Meshy no ofrece rig de cuadrúpedo por la API, así que la
## malla se separa en piezas (cuerpo, cabeza, mandíbula, cola y cuatro patas)
## y todas sus animaciones se crean aquí con un AnimationPlayer.
##
## Rutina: descansa junto a la banca (alterna sentarse y olfatear). Cuando el
## niño está listo, va hacia él, lo invita bajando el pecho, mueve la cola y
## ladra. Corre tras la pelota, la recoge con el hocico y la suelta a los pies
## del niño.

@export var escala_modelo: float = 0.63
@export var giro_modelo: float = 30.0  # endereza el GLB para que mire a +Z
@export var velocidad: float = 0.9
@export var velocidad_carrera: float = 2.8
@export var velocidad_giro: float = 5.0
## Pausa mínima entre ladridos (s). Calla mientras el jugador espera la
## picada o la tiene encima, para que el aviso se oiga solo.
@export var pausa_ladrido: float = 0.55
@export var volumen_ladrido_db: float = -3.0
## Distancia (m) a la que el ladrido suena a volumen completo; luego se atenúa.
@export var distancia_ladrido: float = 6.0
@export var distancia_max_ladrido: float = 40.0
## Probabilidad de un ladrido alegre al dejar la pelota a los pies del niño.
@export var prob_ladrido_entrega: float = 0.5

## Tres llamadas cortas de una misma cría de chihuahua.
const LADRIDOS := [
	preload("res://audio/animales/cachorro_1.wav"),
	preload("res://audio/animales/cachorro_2.wav"),
	preload("res://audio/animales/cachorro_3.wav"),
]
## Dónde se coloca respecto al niño para invitarlo a jugar.
@export var lado_invitacion: Vector3 = Vector3(1.0, 0.0, -1.0)

var ap: AnimationPlayer
var modelo: Node3D
var piezas: Dictionary = {}
var boca: Marker3D
var voz: AudioStreamPlayer3D
var anim_actual: StringName = &""
var con_pelota: bool = false
var _ultimo_ladrido: float = -1e9
var _ultima_muestra: int = -1
var _zancada := {&"caminar": 0.57, &"correr": 1.3, &"correr_boca": 1.3}


static func clasificar(p: Vector3) -> String:
	if p.y < -0.2:
		return ("pata_del_" if p.z > -0.1 else "pata_tra_") + ("izq" if p.x > -0.05 else "der")
	if (p.z < -0.36 and p.y > 0.06) or p.z < -0.45:
		return "cola"
	if p.z > 0.27 and p.y < 0.17 and p.y > 0.04:
		return "mandibula"
	if p.y > 0.06 and p.z > -0.06:
		return "cabeza"
	return "cuerpo"


func _ready() -> void:
	super._ready()
	var glb: Node3D = $Visual
	var malla: MeshInstance3D = glb.find_children("*", "MeshInstance3D", true, false)[0]
	var s := escala_modelo
	var partes := Piezas.separar(malla, Basis(Vector3.UP, deg_to_rad(giro_modelo)), s, clasificar)
	glb.queue_free()
	modelo = Node3D.new()
	modelo.name = "Modelo"
	add_child(modelo)
	modelo.position.y = 0.4758 * s
	piezas = Piezas.montar(modelo, partes, {
		"cuerpo": Vector3(0, -0.12, -0.08) * s,
		"cabeza": Vector3(0.02, 0.08, 0.12) * s,
		"mandibula": Vector3(0.05, 0.17, 0.27) * s,
		"cola": Vector3(0.03, 0.06, -0.36) * s,
		"pata_del_izq": "arriba", "pata_del_der": "arriba",
		"pata_tra_izq": "arriba", "pata_tra_der": "arriba",
	}, {
		"cabeza": "cuerpo", "mandibula": "cabeza", "cola": "cuerpo",
		"pata_del_izq": "cuerpo", "pata_del_der": "cuerpo",
		"pata_tra_izq": "cuerpo", "pata_tra_der": "cuerpo",
	})
	boca = Marker3D.new()
	boca.name = "Boca"
	piezas["mandibula"].add_child(boca)
	boca.position = Vector3(0.06, 0.06, 0.44) * s - Vector3(0.05, 0.17, 0.27) * s
	_crear_voz()
	ap = AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	modelo.add_child(ap)
	_crear_animaciones()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.3, 0.5, 0.6)
	forma.shape = caja
	forma.position = Vector3(0, 0.25, 0)
	add_child(forma)
	poner(&"quieto")
	_rutina.call_deferred()


# --- Animaciones creadas en Godot -------------------------------------------

func _crear_animaciones() -> void:
	var lib := AnimationLibrary.new()
	ap.add_animation_library(&"", lib)
	lib.add_animation(&"quieto", _anim_quieto(2.0, 12.0, 0.5))
	lib.add_animation(&"menear", _anim_quieto(0.6, 35.0, 0.3))
	lib.add_animation(&"caminar", _anim_marcha(0.5, 22.0, 0.012, false, 0.0))
	lib.add_animation(&"correr", _anim_marcha(0.36, 38.0, 0.025, true, 0.0))
	lib.add_animation(&"correr_boca", _anim_marcha(0.36, 38.0, 0.025, true, 14.0))
	lib.add_animation(&"caminar_boca", _anim_marcha(0.5, 22.0, 0.012, false, 14.0))
	lib.add_animation(&"sentado", _anim_sentado())
	lib.add_animation(&"olfatear", _anim_olfatear())
	lib.add_animation(&"invitar", _anim_invitar(false))
	lib.add_animation(&"ladrar", _anim_invitar(true))
	lib.add_animation(&"recoger", _anim_hocico(true))
	lib.add_animation(&"soltar", _anim_hocico(false))


func _cola_meneo(anim: Animation, periodo: float, amp: float, largo: float, inclinacion: float = -15.0) -> void:
	var claves: Array = []
	var t := 0.0
	var signo := 1.0
	while t <= largo + 0.001:
		claves.append([t, Vector3(inclinacion, amp * signo, 0)])
		t += periodo * 0.5
		signo = -signo
	Piezas.pista_giro(anim, ^"Cuerpo/Cola", claves)


func _nueva(largo: float, bucle: bool) -> Animation:
	var a := Animation.new()
	a.length = largo
	a.loop_mode = Animation.LOOP_LINEAR if bucle else Animation.LOOP_NONE
	return a


func _patas(anim: Animation, del_izq: Array, del_der: Array, tra_izq: Array, tra_der: Array) -> void:
	Piezas.pista_giro(anim, ^"Cuerpo/PataDelIzq", del_izq)
	Piezas.pista_giro(anim, ^"Cuerpo/PataDelDer", del_der)
	Piezas.pista_giro(anim, ^"Cuerpo/PataTraIzq", tra_izq)
	Piezas.pista_giro(anim, ^"Cuerpo/PataTraDer", tra_der)


func _fijo(v: Vector3) -> Array:
	return [[0.0, v]]


func _base_cuerpo() -> Vector3:
	return (piezas["cuerpo"] as Node3D).position


func _anim_quieto(largo: float, meneo: float, periodo_cola: float) -> Animation:
	var a := _nueva(largo, true)
	var b := _base_cuerpo()
	Piezas.pista_pos(a, ^"Cuerpo", [[0.0, b], [largo * 0.5, b + Vector3(0, 0.006, 0)], [largo, b]])
	Piezas.pista_giro(a, ^"Cuerpo", _fijo(Vector3.ZERO))
	Piezas.pista_giro(a, ^"Cuerpo/Cabeza", [[0.0, Vector3(-4, 0, 0)], [largo * 0.5, Vector3(-2, 4, 0)], [largo, Vector3(-4, 0, 0)]])
	Piezas.pista_giro(a, ^"Cuerpo/Cabeza/Mandibula", _fijo(Vector3.ZERO))
	_cola_meneo(a, periodo_cola, meneo, largo, -25.0)
	_patas(a, _fijo(Vector3.ZERO), _fijo(Vector3.ZERO), _fijo(Vector3.ZERO), _fijo(Vector3.ZERO))
	return a


## Marcha (patas en diagonal) o carrera (pares delanteros y traseros juntos).
func _anim_marcha(periodo: float, amp: float, bote: float, galope: bool, boca_abierta: float) -> Animation:
	var a := _nueva(periodo, true)
	var b := _base_cuerpo()
	var h := periodo * 0.5
	var adelante := [[0.0, Vector3(-amp, 0, 0)], [h, Vector3(amp, 0, 0)], [periodo, Vector3(-amp, 0, 0)]]
	var atras := [[0.0, Vector3(amp, 0, 0)], [h, Vector3(-amp, 0, 0)], [periodo, Vector3(amp, 0, 0)]]
	if galope:
		_patas(a, adelante, adelante.map(func(k): return [k[0] + 0.0, k[1] * 0.9]), atras, atras.map(func(k): return [k[0], k[1] * 0.9]))
		Piezas.pista_giro(a, ^"Cuerpo", [[0.0, Vector3(-6, 0, 0)], [h, Vector3(6, 0, 0)], [periodo, Vector3(-6, 0, 0)]])
		Piezas.pista_giro(a, ^"Cuerpo/Cabeza", [[0.0, Vector3(4, 0, 0)], [h, Vector3(-4, 0, 0)], [periodo, Vector3(4, 0, 0)]])
		_cola_meneo(a, periodo, 10.0, periodo, 25.0)
	else:
		_patas(a, adelante, atras, atras, adelante)
		Piezas.pista_giro(a, ^"Cuerpo", _fijo(Vector3.ZERO))
		Piezas.pista_giro(a, ^"Cuerpo/Cabeza", [[0.0, Vector3(-2, -3, 0)], [h, Vector3(2, 3, 0)], [periodo, Vector3(-2, -3, 0)]])
		_cola_meneo(a, periodo, 18.0, periodo, -20.0)
	Piezas.pista_pos(a, ^"Cuerpo", [[0.0, b], [h * 0.5, b + Vector3(0, bote, 0)], [h, b], [h * 1.5, b + Vector3(0, bote, 0)], [periodo, b]])
	Piezas.pista_giro(a, ^"Cuerpo/Cabeza/Mandibula", _fijo(Vector3(boca_abierta, 0, 0)))
	return a


func _anim_sentado() -> Animation:
	var a := _nueva(3.0, true)
	var b := _base_cuerpo()
	var s := escala_modelo
	Piezas.pista_pos(a, ^"Cuerpo", _fijo(b + Vector3(0, -0.07 * s * 1.6, -0.05 * s)))
	Piezas.pista_giro(a, ^"Cuerpo", _fijo(Vector3(-26, 0, 0)))
	Piezas.pista_giro(a, ^"Cuerpo/Cabeza", [[0.0, Vector3(18, 0, 0)], [1.5, Vector3(14, 10, 0)], [3.0, Vector3(18, 0, 0)]])
	Piezas.pista_giro(a, ^"Cuerpo/Cabeza/Mandibula", _fijo(Vector3.ZERO))
	_patas(a, _fijo(Vector3(26, 0, 0)), _fijo(Vector3(26, 0, 0)), _fijo(Vector3(-62, 0, 0)), _fijo(Vector3(-62, 0, 0)))
	_cola_meneo(a, 1.5, 8.0, 3.0, 40.0)
	return a


func _anim_olfatear() -> Animation:
	var a := _nueva(1.2, true)
	var b := _base_cuerpo()
	Piezas.pista_pos(a, ^"Cuerpo", _fijo(b + Vector3(0, -0.01, 0)))
	Piezas.pista_giro(a, ^"Cuerpo", _fijo(Vector3(9, 0, 0)))
	Piezas.pista_giro(a, ^"Cuerpo/Cabeza", [[0.0, Vector3(38, -8, 0)], [0.3, Vector3(44, -4, 0)], [0.6, Vector3(38, 6, 0)], [0.9, Vector3(44, 2, 0)], [1.2, Vector3(38, -8, 0)]])
	Piezas.pista_giro(a, ^"Cuerpo/Cabeza/Mandibula", _fijo(Vector3.ZERO))
	_patas(a, _fijo(Vector3(-9, 0, 0)), _fijo(Vector3(-9, 0, 0)), _fijo(Vector3(-9, 0, 0)), _fijo(Vector3(-9, 0, 0)))
	_cola_meneo(a, 0.6, 10.0, 1.2, -10.0)
	return a


## Reverencia de juego: pecho abajo, patas delanteras estiradas, cola rápida.
## Con `ladrido`, añade un golpe de mandíbula y cabeza (0,4 s).
func _anim_invitar(ladrido: bool) -> Animation:
	var largo := 0.4 if ladrido else 0.6
	var a := _nueva(largo, not ladrido)
	var b := _base_cuerpo()
	Piezas.pista_giro(a, ^"Cuerpo", _fijo(Vector3(16, 0, 0)))
	if ladrido:
		Piezas.pista_pos(a, ^"Cuerpo", [[0.0, b + Vector3(0, -0.04, 0)], [0.06, b + Vector3(0, -0.035, 0.02)], [0.4, b + Vector3(0, -0.04, 0)]])
		Piezas.pista_giro(a, ^"Cuerpo/Cabeza", [[0.0, Vector3(-25, 0, 0)], [0.06, Vector3(-36, 0, 0)], [0.25, Vector3(-25, 0, 0)], [0.4, Vector3(-25, 0, 0)]])
		Piezas.pista_giro(a, ^"Cuerpo/Cabeza/Mandibula", [[0.0, Vector3.ZERO], [0.05, Vector3(30, 0, 0)], [0.18, Vector3(6, 0, 0)], [0.4, Vector3.ZERO]])
	else:
		Piezas.pista_pos(a, ^"Cuerpo", _fijo(b + Vector3(0, -0.04, 0)))
		Piezas.pista_giro(a, ^"Cuerpo/Cabeza", [[0.0, Vector3(-25, -5, 0)], [0.3, Vector3(-25, 5, 0)], [0.6, Vector3(-25, -5, 0)]])
		Piezas.pista_giro(a, ^"Cuerpo/Cabeza/Mandibula", _fijo(Vector3(4, 0, 0)))
	_patas(a, _fijo(Vector3(-58, 0, 0)), _fijo(Vector3(-52, 0, 0)), _fijo(Vector3(-16, 0, 0)), _fijo(Vector3(-16, 0, 0)))
	_cola_meneo(a, 0.2, 38.0, largo, -35.0)
	return a


## Bajar el hocico al suelo: recoger (cierra la boca a 0,5 s) o soltar (la abre a 0,4 s).
func _anim_hocico(recoger: bool) -> Animation:
	var a := _nueva(1.0, false)
	var b := _base_cuerpo()
	Piezas.pista_pos(a, ^"Cuerpo", [[0.0, b], [0.35, b + Vector3(0, -0.02, 0)], [0.75, b + Vector3(0, -0.02, 0)], [1.0, b]])
	Piezas.pista_giro(a, ^"Cuerpo", [[0.0, Vector3.ZERO], [0.35, Vector3(12, 0, 0)], [0.75, Vector3(12, 0, 0)], [1.0, Vector3.ZERO]])
	Piezas.pista_giro(a, ^"Cuerpo/Cabeza", [[0.0, Vector3(0, 0, 0)], [0.35, Vector3(52, 0, 0)], [0.65, Vector3(52, 0, 0)], [1.0, Vector3(-4, 0, 0)]])
	if recoger:
		Piezas.pista_giro(a, ^"Cuerpo/Cabeza/Mandibula", [[0.0, Vector3(6, 0, 0)], [0.25, Vector3(28, 0, 0)], [0.45, Vector3(28, 0, 0)], [0.55, Vector3(14, 0, 0)], [1.0, Vector3(14, 0, 0)]])
	else:
		Piezas.pista_giro(a, ^"Cuerpo/Cabeza/Mandibula", [[0.0, Vector3(14, 0, 0)], [0.3, Vector3(14, 0, 0)], [0.42, Vector3(30, 0, 0)], [0.8, Vector3(4, 0, 0)], [1.0, Vector3.ZERO]])
	_patas(a, [[0.0, Vector3.ZERO], [0.35, Vector3(-12, 0, 0)], [0.75, Vector3(-12, 0, 0)], [1.0, Vector3.ZERO]], [[0.0, Vector3.ZERO], [0.35, Vector3(-12, 0, 0)], [0.75, Vector3(-12, 0, 0)], [1.0, Vector3.ZERO]], _fijo(Vector3.ZERO), _fijo(Vector3.ZERO))
	_cola_meneo(a, 0.3, 25.0, 1.0, -20.0)
	return a


func poner(nombre: StringName, mezcla: float = 0.25, vel: float = 1.0) -> void:
	if anim_actual == nombre and ap.is_playing():
		ap.speed_scale = vel
		return
	anim_actual = nombre
	ap.speed_scale = vel
	ap.play(nombre, mezcla)


func actuar(nombre: StringName, mezcla: float = 0.2) -> void:
	poner(nombre, mezcla, 1.0)
	await esperar(ap.get_animation(nombre).length)


# --- Ladrido -----------------------------------------------------------------

func _crear_voz() -> void:
	voz = AudioStreamPlayer3D.new()
	voz.name = "Ladrido"
	voz.unit_size = distancia_ladrido
	voz.max_distance = distancia_max_ladrido
	voz.volume_db = volumen_ladrido_db
	voz.max_polyphony = 2  # la cola de un ladrido no se corta con el siguiente
	(piezas["cabeza"] as Node3D).add_child(voz)
	_escuchar_pesca.call_deferred()


## Si empieza la picada mientras ladra, calla en el acto.
func _escuchar_pesca() -> void:
	if rutinas and rutinas.main and rutinas.main.has_signal("fishing_changed"):
		rutinas.main.fishing_changed.connect(func(estado: int) -> void:
			if estado == int(rutinas.main.Fishing.BITE) and voz.playing:
				voz.stop())


## Calla mientras el jugador espera la picada o la tiene encima.
func _puede_sonar() -> bool:
	var m: Node = rutinas.main if rutinas else null
	if m == null or not "state" in m:
		return true
	return not int(m.state) in [int(m.Fishing.WAITING), int(m.Fishing.BITE)]


## Ladra una vez (golpe de mandíbula y una muestra al azar, sin repetir la
## anterior) si ha pasado la pausa mínima. Sin sonido durante la picada.
func ladrar() -> void:
	if tiempo - _ultimo_ladrido < pausa_ladrido:
		await esperar(pausa_ladrido - (tiempo - _ultimo_ladrido))
	_ultimo_ladrido = tiempo
	poner(&"ladrar", 0.08)
	ap.seek(0.0, true)
	if _puede_sonar():
		var i := randi() % LADRIDOS.size()
		if i == _ultima_muestra:
			i = (i + 1) % LADRIDOS.size()
		_ultima_muestra = i
		voz.stream = LADRIDOS[i]
		voz.pitch_scale = 1.0
		voz.play()
	await esperar(0.4)


# --- Desplazamiento -----------------------------------------------------------

func adelante() -> Vector3:
	return Vector3(sin(rotation.y), 0.0, cos(rotation.y))


func girar_a(angulo: float) -> void:
	if absf(angle_difference(rotation.y, angulo)) > 0.4:
		poner(&"caminar", 0.2, 0.8)
	while absf(angle_difference(rotation.y, angulo)) > 0.03:
		var d: float = await _tick
		rotation.y = rotate_toward(rotation.y, angulo, velocidad_giro * d)
	rotation.y = angulo


func girar_hacia(p: Vector3) -> void:
	var dir := plano(p - global_position)
	if dir.length() > 0.01:
		await girar_a(atan2(dir.x, dir.z))


func ir_a(destino: Vector3, correr: bool = false) -> void:
	var inicio := global_position
	var total := distancia_plana(inicio, destino)
	if total < 0.04:
		return
	var dir0 := plano(destino - inicio).normalized()
	if absf(angle_difference(rotation.y, atan2(dir0.x, dir0.z))) > 1.2:
		await girar_a(atan2(dir0.x, dir0.z))
	var vel := velocidad_carrera if correr else velocidad
	var anim: StringName = (&"correr" if correr else &"caminar")
	if con_pelota:
		anim = &"correr_boca" if correr else &"caminar_boca"
	var zancada: float = _zancada.get(anim, _zancada[&"caminar"] if not correr else _zancada[&"correr"])
	poner(anim, 0.15, vel / zancada)
	while true:
		var d: float = await _tick
		var resto := plano(destino - global_position)
		var dist := resto.length()
		var paso := vel * minf(1.0, 0.4 + dist) * d  # frena al llegar
		if paso >= dist:
			global_position = destino
			break
		var dir := resto / dist
		rotation.y = rotate_toward(rotation.y, atan2(dir.x, dir.z), velocidad_giro * d)
		var p := global_position + dir * paso
		p.y = lerpf(inicio.y, destino.y, clampf(1.0 - (dist - paso) / total, 0.0, 1.0))
		global_position = p


func recorrer(puntos: Array, correr: bool = false) -> void:
	for p in puntos:
		await ir_a((p as Node3D).global_position if p is Node3D else p, correr)


## Se coloca de modo que el hocico quede sobre `punto`.
func ir_hocico_a(punto: Vector3, correr: bool) -> void:
	var dir := plano(punto - global_position)
	var giro := atan2(dir.x, dir.z) if dir.length() > 0.2 else rotation.y
	var alcance := (boca.global_position - global_position)
	var frente := Vector3(sin(giro), 0, cos(giro))
	var largo_boca := Vector2(alcance.x, alcance.z).length()
	var destino := punto - frente * largo_boca
	destino.y = global_position.y
	await ir_a(destino, correr)
	await girar_a(giro)


# --- Rutina ------------------------------------------------------------------

func _rutina() -> void:
	if rutinas == null:
		return
	await esperar(azar(0.3, 1.5))
	while true:
		if rutinas.nino_listo and is_instance_valid(rutinas.nino):
			await jugar()
		else:
			await reposar()


func reposar() -> void:
	var reposo := rutinas.punto("Perro/Reposo")
	if distancia_plana(global_position, reposo.global_position) > 0.3:
		await recorrer(rutinas.puntos("Perro", ["Paso3", "Paso2", "Paso1"]) + [reposo])
		await girar_a(reposo.global_rotation.y)
	var accion: StringName = &"sentado" if randf() < 0.6 else &"olfatear"
	poner(accion, 0.45)
	var dur := azar(4.0, 8.0) if accion == &"sentado" else azar(2.0, 4.0)
	await esperar_hasta(func() -> bool: return rutinas.nino_listo, dur)


## Se pone de lado respecto a la cámara para que la reverencia se lea de perfil.
func _lugar_invitacion() -> Vector3:
	var nino: Node3D = rutinas.nino
	var p := nino.global_position + lado_invitacion
	p.y = nino.global_position.y
	return p


func jugar() -> void:
	var nino: Node3D = rutinas.nino
	var pelota := rutinas.pelota
	poner(&"caminar", 0.2)
	await recorrer(rutinas.puntos("Perro", ["Paso1", "Paso2", "Paso3"]), true)
	while rutinas.nino_listo:
		await ir_a(_lugar_invitacion(), true)
		await girar_hacia(nino.global_position)
		# Invitación: reverencia, cola y uno o dos ladridos cortos.
		await actuar(&"invitar", 0.25)
		for i in randi_range(1, 2):
			await ladrar()
		poner(&"invitar", 0.1)
		rutinas.invitado = true
		if not await esperar_hasta(func() -> bool: return rutinas.lanzada or not rutinas.nino_listo, 25.0):
			break
		if not rutinas.nino_listo:
			break
		poner(&"menear", 0.15)
		await esperar(0.2)
		if rutinas.forzar_fallo_perro:
			await _no_alcanza()
			continue
		# Sale tras la pelota y la recoge con el hocico.
		await ir_hocico_a(rutinas.destino_lanzamiento, true)
		await esperar_hasta(func() -> bool: return pelota.estado == Pelota.Estado.SUELO, 3.0)
		if not await _recoger(pelota):
			rutinas.perro_fallo = true
			continue
		# La devuelve a los pies del niño.
		await ir_hocico_a(rutinas.punto_entrega, true)
		await _soltar(pelota, rutinas.punto_entrega)
		rutinas.devuelta = true
		if randf() < prob_ladrido_entrega:
			await ladrar()
		poner(&"menear", 0.2)
		await esperar_hasta(func() -> bool: return not rutinas.devuelta or not rutinas.nino_listo, 12.0)
	await recorrer(rutinas.puntos("Perro", ["Paso3", "Paso2", "Paso1"]))


func _recoger(pelota: Pelota) -> bool:
	var t := 0.0
	while distancia_plana(boca.global_position, pelota.suelo()) > 0.12 and t < 6.0:
		await ir_hocico_a(pelota.suelo(), false)
		t += 1.0
	if distancia_plana(boca.global_position, pelota.suelo()) > 0.25:
		return false
	poner(&"recoger", 0.1)
	await esperar(0.5)
	pelota.sostener(self, func() -> Vector3: return boca.global_position + Vector3.DOWN * 0.04)
	con_pelota = true
	await esperar(0.5)
	return true


func _soltar(pelota: Pelota, donde: Vector3) -> void:
	poner(&"soltar", 0.1)
	await esperar(0.42)
	pelota.dejar_en(Vector3(boca.global_position.x, donde.y, boca.global_position.z))
	con_pelota = false
	await esperar(0.58)


## Prueba del caso en que el perro no llega: se queda a medio camino.
func _no_alcanza() -> void:
	rutinas.forzar_fallo_perro = false
	var medio := global_position.lerp(rutinas.destino_lanzamiento, 0.4)
	await ir_a(medio, true)
	await esperar_hasta(func() -> bool: return rutinas.pelota.estado == Pelota.Estado.SUELO, 3.0)
	poner(&"olfatear", 0.3)
	rutinas.perro_fallo = true
	await esperar_hasta(func() -> bool: return rutinas.pelota.portador == rutinas.nino, 12.0)
