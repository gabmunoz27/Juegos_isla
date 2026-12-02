extends Habitante
## Gaviota. El modelo de Meshy (alas abiertas) se separa en cuerpo, cabeza,
## cola, patas y dos alas con pivote en el hombro; las animaciones se crean
## aquí (plegar, aletear, planear, frenar, despegar).
##
## Rutina: posada en un poste gira la cabeza 10–25 s; reserva otro poste
## libre, despega (flexiona patas y da dos aleteos rápidos), vuela por una
## curva alta alternando aleteo y planeo, frena con las alas abiertas,
## adelanta las patas, se posa sobre el poste y pliega las alas.

## Perchas preferidas, en orden (nombres de los Marker3D de Perchas).
@export var ruta: PackedStringArray = []
@export var percha_inicial: String = ""
@export var escala_modelo: float = 0.9
@export var giro_modelo: float = -14.0
@export var retraso_inicial: float = 0.0
@export var reposo_min: float = 10.0
@export var reposo_max: float = 25.0
@export var velocidad_vuelo: float = 4.2
## Altura mínima de la curva sobre el punto más alto de origen y destino.
@export var altura_vuelo: float = 3.6
## Desplazamiento lateral de la curva (m): positivo, hacia el mar (+Z).
@export var arco_lateral: float = 4.0
## El perro la espanta si se acerca a menos de esta distancia.
@export var distancia_susto: float = 2.3

@export_group("Graznidos")
@export var volumen_graznido_db: float = -6.0
## Distancia (m) a la que suena a volumen completo; luego se atenúa.
@export var distancia_graznido: float = 5.0
@export var distancia_max_graznido: float = 45.0
## Probabilidad de graznar al despegar (al huir del perro grazna siempre).
@export var prob_graznido_despegue: float = 0.6
## Graznidos sueltos mientras está posada: uno cada tantos segundos (al azar).
@export var graznido_posada_min: float = 25.0
@export var graznido_posada_max: float = 60.0
## Pausa mínima entre graznidos de cualquier gaviota, para que no se pisen.
@export var pausa_entre_gaviotas: float = 6.0

## Graznidos (CC0, del juego Loch Morag; ver audio/animales/CREDITOS.md).
const GRAZNIDOS := [
	preload("res://audio/animales/graznido_1.wav"), preload("res://audio/animales/graznido_2.wav"),
	preload("res://audio/animales/graznido_3.wav"),
]
## Último graznido de cualquier gaviota (s, reloj del juego).
static var _ultimo_graznido_global: float = -1e9

var ap: AnimationPlayer
var modelo: Node3D
var piezas: Dictionary = {}
var percha: Marker3D
var en_vuelo: bool = false
var anim_actual: StringName = &""
var _patas_offset: float = 0.0
var _indice_ruta: int = 0
var voz: AudioStreamPlayer3D
var _ultima_muestra: int = -1
var _proximo_graznido: float = 0.0
var _huye: bool = false


static func clasificar(p: Vector3) -> String:
	var cx := -0.03
	if absf(p.x - cx) > 0.17 and p.y > -0.06:
		return "ala_izq" if p.x > cx else "ala_der"
	if p.y < -0.15 and p.z > -0.16:
		return "patas"
	if p.y > 0.11 and p.z > -0.08:
		return "cabeza"
	if p.z < -0.2:
		return "cola"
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
	_patas_offset = 0.258 * s
	modelo.position.y = _patas_offset
	piezas = Piezas.montar(modelo, partes, {
		"cuerpo": Vector3(-0.03, 0.0, 0.0) * s,
		"cabeza": Vector3(-0.04, 0.12, 0.06) * s,
		"cola": Vector3(-0.03, -0.08, -0.18) * s,
		"patas": Vector3(-0.03, -0.12, -0.02) * s,
		"ala_izq": Vector3(0.15, 0.08, 0.05) * s,
		"ala_der": Vector3(-0.2, 0.08, 0.05) * s,
	}, {"cabeza": "cuerpo", "cola": "cuerpo", "patas": "cuerpo", "ala_izq": "cuerpo", "ala_der": "cuerpo"})
	ap = AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	modelo.add_child(ap)
	_crear_animaciones()
	poner(&"posada", 0.0)
	voz = AudioStreamPlayer3D.new()
	voz.name = "Graznido"
	voz.unit_size = distancia_graznido
	voz.max_distance = distancia_max_graznido
	voz.volume_db = volumen_graznido_db
	(piezas["cabeza"] as Node3D).add_child(voz)
	_proximo_graznido = azar(graznido_posada_min * 0.4, graznido_posada_max)
	_rutina.call_deferred()


# --- Animaciones creadas en Godot -------------------------------------------

const PLEGADA_IZQ := Vector3(-8, 86, -32)
const PLEGADA_DER := Vector3(-8, -86, 32)


func _nueva(largo: float, bucle: bool) -> Animation:
	var a := Animation.new()
	a.length = largo
	a.loop_mode = Animation.LOOP_LINEAR if bucle else Animation.LOOP_NONE
	return a


func _alas(a: Animation, claves_izq: Array) -> void:
	Piezas.pista_giro(a, ^"Cuerpo/AlaIzq", claves_izq)
	var der: Array = []
	for k in claves_izq:
		var v: Vector3 = k[1]
		der.append([k[0], Vector3(v.x, -v.y, -v.z)])
	Piezas.pista_giro(a, ^"Cuerpo/AlaDer", der)


func _crear_animaciones() -> void:
	var lib := AnimationLibrary.new()
	ap.add_animation_library(&"", lib)
	var b: Vector3 = (piezas["cuerpo"] as Node3D).position
	# Posada: alas plegadas; respira un poco. La cabeza la gira la rutina.
	var posada := _nueva(2.0, true)
	_alas(posada, [[0.0, PLEGADA_IZQ]])
	Piezas.pista_giro(posada, ^"Cuerpo", [[0.0, Vector3(-4, 0, 0)]])
	Piezas.pista_pos(posada, ^"Cuerpo", [[0.0, b], [1.0, b + Vector3(0, 0.004, 0)], [2.0, b]])
	Piezas.pista_giro(posada, ^"Cuerpo/Patas", [[0.0, Vector3.ZERO]])
	Piezas.pista_giro(posada, ^"Cuerpo/Cola", [[0.0, Vector3.ZERO]])
	lib.add_animation(&"posada", posada)
	# Aletear: batido amplio; las patas recogidas.
	var aletear := _nueva(0.34, true)
	_alas(aletear, [[0.0, Vector3(0, 0, 42)], [0.17, Vector3(0, -8, -36)], [0.34, Vector3(0, 0, 42)]])
	Piezas.pista_giro(aletear, ^"Cuerpo", [[0.0, Vector3(4, 0, 0)]])
	Piezas.pista_pos(aletear, ^"Cuerpo", [[0.0, b], [0.17, b + Vector3(0, 0.03, 0)], [0.34, b]])
	Piezas.pista_giro(aletear, ^"Cuerpo/Patas", [[0.0, Vector3(55, 0, 0)]])
	Piezas.pista_giro(aletear, ^"Cuerpo/Cola", [[0.0, Vector3(0, 0, 0)]])
	lib.add_animation(&"aletear", aletear)
	# Aleteo rápido del despegue.
	var rapido := aletear.duplicate(true) as Animation
	rapido.length = 0.22
	rapido.clear()
	_alas(rapido, [[0.0, Vector3(0, 0, 50)], [0.11, Vector3(0, -10, -40)], [0.22, Vector3(0, 0, 50)]])
	Piezas.pista_giro(rapido, ^"Cuerpo", [[0.0, Vector3(-18, 0, 0)]])
	Piezas.pista_pos(rapido, ^"Cuerpo", [[0.0, b]])
	Piezas.pista_giro(rapido, ^"Cuerpo/Patas", [[0.0, Vector3(20, 0, 0)]])
	Piezas.pista_giro(rapido, ^"Cuerpo/Cola", [[0.0, Vector3(-10, 0, 0)]])
	lib.add_animation(&"aleteo_rapido", rapido)
	# Planear: alas abiertas con un diedro leve y pequeñas correcciones.
	var planear := _nueva(2.4, true)
	_alas(planear, [[0.0, Vector3(0, 0, 8)], [1.2, Vector3(0, 0, 4)], [2.4, Vector3(0, 0, 8)]])
	Piezas.pista_giro(planear, ^"Cuerpo", [[0.0, Vector3(2, 0, -3)], [1.2, Vector3(2, 0, 3)], [2.4, Vector3(2, 0, -3)]])
	Piezas.pista_pos(planear, ^"Cuerpo", [[0.0, b]])
	Piezas.pista_giro(planear, ^"Cuerpo/Patas", [[0.0, Vector3(55, 0, 0)]])
	Piezas.pista_giro(planear, ^"Cuerpo/Cola", [[0.0, Vector3(0, 0, 0)]])
	lib.add_animation(&"planear", planear)
	# Frenar: cuerpo erguido, alas adelantadas y abiertas, cola abajo, patas delante.
	var frenar := _nueva(0.3, true)
	_alas(frenar, [[0.0, Vector3(0, -28, 30)], [0.15, Vector3(0, -34, 20)], [0.3, Vector3(0, -28, 30)]])
	Piezas.pista_giro(frenar, ^"Cuerpo", [[0.0, Vector3(-38, 0, 0)]])
	Piezas.pista_pos(frenar, ^"Cuerpo", [[0.0, b]])
	Piezas.pista_giro(frenar, ^"Cuerpo/Patas", [[0.0, Vector3(-40, 0, 0)]])
	Piezas.pista_giro(frenar, ^"Cuerpo/Cola", [[0.0, Vector3(28, 0, 0)]])
	lib.add_animation(&"frenar", frenar)
	# Plegar: de alas abiertas (tras posarse) a plegadas.
	var plegar := _nueva(0.55, false)
	_alas(plegar, [[0.0, Vector3(0, -20, 34)], [0.2, Vector3(0, 30, 10)], [0.55, PLEGADA_IZQ]])
	Piezas.pista_giro(plegar, ^"Cuerpo", [[0.0, Vector3(-30, 0, 0)], [0.55, Vector3(-4, 0, 0)]])
	Piezas.pista_pos(plegar, ^"Cuerpo", [[0.0, b]])
	Piezas.pista_giro(plegar, ^"Cuerpo/Patas", [[0.0, Vector3.ZERO]])
	Piezas.pista_giro(plegar, ^"Cuerpo/Cola", [[0.0, Vector3(20, 0, 0)], [0.55, Vector3.ZERO]])
	lib.add_animation(&"plegar", plegar)
	# Flexión de patas antes de despegar (el cuerpo baja y se inclina).
	var agacharse := _nueva(0.35, false)
	_alas(agacharse, [[0.0, PLEGADA_IZQ], [0.35, Vector3(0, 40, 10)]])
	Piezas.pista_giro(agacharse, ^"Cuerpo", [[0.0, Vector3(-4, 0, 0)], [0.35, Vector3(16, 0, 0)]])
	Piezas.pista_pos(agacharse, ^"Cuerpo", [[0.0, b], [0.35, b + Vector3(0, -0.05, 0)]])
	Piezas.pista_giro(agacharse, ^"Cuerpo/Patas", [[0.0, Vector3.ZERO], [0.35, Vector3(-14, 0, 0)]])
	Piezas.pista_giro(agacharse, ^"Cuerpo/Cola", [[0.0, Vector3.ZERO], [0.35, Vector3(-12, 0, 0)]])
	lib.add_animation(&"agacharse", agacharse)


func poner(nombre: StringName, mezcla: float = 0.2) -> void:
	if anim_actual == nombre and ap.is_playing():
		return
	anim_actual = nombre
	ap.play(nombre, mezcla)


# --- Rutina ------------------------------------------------------------------

func _rutina() -> void:
	if rutinas == null:
		return
	# Si empieza la picada mientras grazna, calla en el acto (el graznido más
	# largo dura 1,2 s y la picada llega como pronto 2 s después de caer la boya).
	if rutinas.main and rutinas.main.has_signal("fishing_changed"):
		rutinas.main.fishing_changed.connect(func(estado: int) -> void:
			if estado == int(rutinas.main.Fishing.BITE) and voz.playing:
				voz.stop())
	percha = rutinas.get_node_or_null("Perchas/" + percha_inicial) as Marker3D
	if percha == null or not rutinas.reservar(percha, self):
		for p in rutinas.perchas():
			if rutinas.reservar(p, self):
				percha = p
				break
	_posar_en(percha)
	await esperar(retraso_inicial)
	while true:
		await _reposar(azar(reposo_min, reposo_max))
		var destino := await _elegir_destino()
		await _volar(destino)


func _posar_en(p: Marker3D) -> void:
	global_position = p.global_position
	rotation.y = p.global_rotation.y


## Gira la cabeza de vez en cuando; se va antes si el perro se acerca.
func _reposar(segundos: float) -> void:
	poner(&"posada", 0.3)
	var cabeza: Node3D = piezas["cabeza"]
	var t := 0.0
	var siguiente := azar(1.0, 3.0)
	while t < segundos:
		t += await _tick
		siguiente -= get_physics_process_delta_time()
		if siguiente <= 0.0:
			siguiente = azar(1.2, 3.5)
			var tw := create_tween()
			tw.tween_property(cabeza, "rotation", Vector3(deg_to_rad(azar(-10, 15)), deg_to_rad(azar(-70, 70)), 0), 0.25).set_trans(Tween.TRANS_SINE)
		_proximo_graznido -= get_physics_process_delta_time()
		if _proximo_graznido <= 0.0:
			_proximo_graznido = azar(graznido_posada_min, graznido_posada_max)
			graznar(-3.0)
		var perro: Node3D = rutinas.perro
		if is_instance_valid(perro) and distancia_plana(perro.global_position, global_position) < distancia_susto and rutinas.puede_huir():
			rutinas.marcar_huida()
			_huye = true
			break
	var tw2 := create_tween()
	tw2.tween_property(cabeza, "rotation", Vector3.ZERO, 0.2)


## Reserva el siguiente poste libre de su ruta (o cualquiera libre).
## Si todos están ocupados, espera en su poste.
func _elegir_destino() -> Marker3D:
	while true:
		var candidatos: Array = []
		for k in ruta.size():
			var nombre := ruta[(_indice_ruta + 1 + k) % ruta.size()]
			var m := rutinas.get_node_or_null("Perchas/" + nombre) as Marker3D
			if m and m != percha:
				candidatos.append(m)
		for m in rutinas.perchas():
			if m != percha and not candidatos.has(m):
				candidatos.append(m)
		for m in candidatos:
			if rutinas.libre(m) and rutinas.reservar(m, self):
				var idx := ruta.find(m.name)
				if idx >= 0:
					_indice_ruta = idx
				return m
		await esperar(2.0)
	return percha


func _bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3


func _volar(destino: Marker3D) -> void:
	var origen := percha
	# Despegue: flexiona las patas y da dos aleteos rápidos.
	poner(&"agacharse", 0.15)
	await esperar(0.35)
	rutinas.liberar(origen, self)
	# Al huir del perro grazna siempre; al despegar sin prisa, a veces.
	if _huye or randf() < prob_graznido_despegue:
		graznar(0.0, _huye)
	_huye = false
	en_vuelo = true
	rutinas.gaviotas_en_vuelo.append(self)
	poner(&"aleteo_rapido", 0.05)
	var p0 := global_position
	var p3 := destino.global_position
	var dir := plano(p3 - p0).normalized()
	var lateral := Vector3(0, 0, 1) * arco_lateral
	var cima := maxf(p0.y, p3.y) + altura_vuelo
	var p1 := p0 + Vector3(0, 1.6, 0) + dir * 1.5
	p1.y = maxf(p1.y, cima * 0.7)
	var p2 := p3 - dir * 4.0 + lateral * 0.5
	p2.y = cima
	p1 += lateral
	# Longitud aproximada de la curva.
	var largo := 0.0
	var prev := p0
	for k in range(1, 33):
		var q := _bezier(p0, p1, p2, p3, k / 32.0)
		largo += q.distance_to(prev)
		prev = q
	var s := 0.0
	var t := 0.0
	var fase_tiempo := 0.0
	var aleteando := true
	var rapido_restante := 0.44  # dos aleteos rápidos
	while t < 1.0:
		var d: float = await _tick
		var quedan := largo * (1.0 - t)
		var v := velocidad_vuelo
		if s < 1.5:
			v = lerpf(1.6, velocidad_vuelo, s / 1.5)
		if quedan < 3.0:
			v = lerpf(0.9, velocidad_vuelo, quedan / 3.0)
		s += v * d
		t = minf(s / largo, 1.0)
		var p := _bezier(p0, p1, p2, p3, t)
		var tang := _bezier(p0, p1, p2, p3, minf(t + 0.01, 1.0)) - p
		global_position = p
		if Vector2(tang.x, tang.z).length() > 0.001:
			rotation.y = rotate_toward(rotation.y, atan2(tang.x, tang.z), 4.0 * d)
		# Alterna aleteo y planeo; frena al final.
		if rapido_restante > 0.0:
			rapido_restante -= d
			if rapido_restante <= 0.0:
				poner(&"aletear", 0.1)
		elif quedan < 2.2:
			poner(&"frenar", 0.2)
		else:
			fase_tiempo -= d
			if fase_tiempo <= 0.0:
				aleteando = not aleteando if tang.y < 0.004 else true
				fase_tiempo = azar(1.2, 2.2) if aleteando else azar(1.5, 2.6)
				poner(&"aletear" if aleteando else &"planear", 0.3)
	# Toca el poste: las patas a la altura exacta y luego pliega las alas.
	global_position = destino.global_position
	percha = destino
	en_vuelo = false
	rutinas.gaviotas_en_vuelo.erase(self)
	poner(&"plegar", 0.1)
	var giro := destino.global_rotation.y
	var tw := create_tween()
	tw.tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, giro), 0.5)
	await esperar(0.55)


# --- Graznidos ----------------------------------------------------------------

## Grazna con una muestra al azar (sin repetir la anterior) si la otra
## gaviota no acaba de graznar y el jugador no espera la picada.
## `alarma`: huyendo del perro, se salta la pausa entre gaviotas.
func graznar(ganancia_db: float = 0.0, alarma: bool = false) -> void:
	if voz == null or not _puede_sonar():
		return
	# Reloj del juego (fotogramas de física), común a todas las gaviotas.
	var ahora := float(Engine.get_physics_frames()) / Engine.physics_ticks_per_second
	if not alarma and ahora - _ultimo_graznido_global < pausa_entre_gaviotas:
		return
	_ultimo_graznido_global = ahora
	var i := randi() % GRAZNIDOS.size()
	if i == _ultima_muestra:
		i = (i + 1) % GRAZNIDOS.size()
	_ultima_muestra = i
	voz.stream = GRAZNIDOS[i]
	voz.volume_db = volumen_graznido_db + ganancia_db
	voz.pitch_scale = azar(0.92, 1.08)
	voz.play()


## Calla mientras el jugador espera la picada o la tiene encima.
func _puede_sonar() -> bool:
	var m: Node = rutinas.main if rutinas else null
	if m == null or not "state" in m:
		return true
	return not int(m.state) in [int(m.Fishing.WAITING), int(m.Fishing.BITE)]
