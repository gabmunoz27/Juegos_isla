extends Vecino
## Niño: mesita con sombrilla → zona despejada → punto de juego → mesita.
## Recoge la pelota, espera la invitación del perro, la lanza por abajo
## unos 2–3 m hacia el interior de la plaza, espera la devolución y aplaude.
## Tras dos o tres lanzamientos descansa junto a la mesita.

@export var lanzamientos_min: int = 2
@export var lanzamientos_max: int = 3
@export var distancia_min: float = 2.0
@export var distancia_max: float = 2.6
@export var descanso_min: float = 8.0
@export var descanso_max: float = 14.0

const RECOGER := &"Female_Crouch_Pick_Throw_Forward"
const T_AGARRE := 0.91  # momento del clip en que la mano toca el suelo
const FIN_RECOGER := 1.55
const T_SUELTA := 0.6  # momento de "lanzar_abajo" en que suelta la pelota

var _toque_local: Vector3  # dónde queda la pelota respecto a los pies al recogerla


func _ready() -> void:
	super._ready()
	ap.play(RECOGER)
	ap.seek(T_AGARRE, true)
	var mano := skel.get_bone_global_pose(skel.find_bone("RightHand")).origin * 0.01 * escala_modelo
	ap.stop()
	_toque_local = Vector3(mano.x, 0.0, mano.z + 0.03)
	quieto(0.0)
	_rutina.call_deferred()


## Gestos creados en Godot a partir de la pose Idle de Meshy.
func _crear_gestos() -> void:
	var lib := ap.get_animation_library(&"")
	var base := PosesHuesos.instantanea(ap, skel, &"Idle", 0.0)
	var brazos := PackedStringArray(["LeftArm", "LeftForeArm", "RightArm", "RightForeArm"])
	# Sostener la pelota con las dos manos delante del pecho.
	var sost := PosesHuesos.copiar(base)
	PosesHuesos.brazo(skel, sost, "Right", Vector3(-0.2, -0.75, 0.55), Vector3(0.45, 0.05, 0.9))
	PosesHuesos.brazo(skel, sost, "Left", Vector3(0.2, -0.75, 0.55), Vector3(-0.45, 0.05, 0.9))
	lib.add_animation(&"sostener", PosesHuesos.crear(ap, skel, [[0.0, sost], [1.0, sost]], brazos, 1.0, true))
	# Lanzar por abajo: el brazo derecho va atrás y sube por delante.
	var atras := PosesHuesos.copiar(sost)
	PosesHuesos.brazo(skel, atras, "Right", Vector3(-0.25, -0.85, -0.45), Vector3(-0.1, -0.9, -0.35))
	PosesHuesos.brazo(skel, atras, "Left", Vector3(0.35, -0.8, 0.2), Vector3(0.2, -0.6, 0.6))
	var suelta := PosesHuesos.copiar(atras)
	PosesHuesos.brazo(skel, suelta, "Right", Vector3(-0.15, -0.4, 0.9), Vector3(0.0, 0.15, 1.0))
	var sigue := PosesHuesos.copiar(suelta)
	PosesHuesos.brazo(skel, sigue, "Right", Vector3(-0.1, 0.35, 0.93), Vector3(0.0, 0.65, 0.75))
	lib.add_animation(&"lanzar_abajo", PosesHuesos.crear(ap, skel,
		[[0.0, sost], [0.38, atras], [T_SUELTA, suelta], [0.85, sigue], [1.35, base]], brazos, 1.35, false))
	# Aplaudir: manos que se juntan y se separan delante del pecho.
	var abiertas := PosesHuesos.copiar(base)
	PosesHuesos.brazo(skel, abiertas, "Right", Vector3(-0.35, -0.45, 0.8), Vector3(0.25, 0.35, 0.9))
	PosesHuesos.brazo(skel, abiertas, "Left", Vector3(0.35, -0.45, 0.8), Vector3(-0.25, 0.35, 0.9))
	var juntas := PosesHuesos.copiar(base)
	PosesHuesos.brazo(skel, juntas, "Right", Vector3(-0.35, -0.45, 0.8), Vector3(0.8, 0.3, 0.5))
	PosesHuesos.brazo(skel, juntas, "Left", Vector3(0.35, -0.45, 0.8), Vector3(-0.8, 0.3, 0.5))
	lib.add_animation(&"aplaudir", PosesHuesos.crear(ap, skel,
		[[0.0, abiertas], [0.14, juntas], [0.3, abiertas]], brazos, 0.3, true))


func _manos() -> Vector3:
	var a := hueso_global("RightHand")
	var b := hueso_global("LeftHand")
	return (a + b) * 0.5 + adelante() * 0.06


func _mano_derecha() -> Vector3:
	return hueso_global("RightHand") + adelante() * 0.05


func _rutina() -> void:
	var pelota := rutinas.pelota
	pelota.dejar_en(rutinas.punto("Nino/Pelota").global_position)
	await esperar(azar(1.0, 4.0))
	while true:
		# Junto a la mesita: recoge la pelota.
		await recoger_pelota()
		_poner(&"sostener", 0.3, 1.0, true)
		await recorrer(rutinas.puntos("Nino", ["Despejado", "Juego"]))
		await jugar(randi_range(lanzamientos_min, lanzamientos_max))
		# Vuelve a la mesita y deja la pelota.
		await recorrer(rutinas.puntos("Nino", ["Despejado", "Mesita"]))
		await dejar_pelota(rutinas.punto("Nino/Pelota").global_position)
		mirada.mirar(null, rutinas.punto("Nino/Juego").global_position, 0.4)
		await esperar(azar(descanso_min, descanso_max))
		mirada.soltar()


## Se coloca, se agacha y coge la pelota del suelo.
func recoger_pelota() -> void:
	var pelota := rutinas.pelota
	var donde := pelota.suelo()
	var dir := plano(donde - global_position)
	var giro := atan2(dir.x, dir.z) if dir.length() > 0.3 else rotation.y
	var pie := donde - _toque_local.rotated(Vector3.UP, giro)
	pie.y = global_position.y
	if distancia_plana(pie, global_position) > 0.05:
		await ir_a(pie)
	await girar_a(giro)
	mirada.mirar(pelota, Vector3.ZERO, 0.8)
	accion_actual = RECOGER
	ap.play_section(RECOGER, 0.0, FIN_RECOGER, 0.25, 1.0)
	await esperar(T_AGARRE)
	pelota.sostener(self, _mano_derecha)
	await esperar(FIN_RECOGER - T_AGARRE)
	pelota.sostener(self, _manos)
	mirada.soltar()


func dejar_pelota(donde: Vector3) -> void:
	var pelota := rutinas.pelota
	# Se coloca para que la mano llegue justo al sitio de la pelota.
	var giro := rotation.y
	var pie := donde - _toque_local.rotated(Vector3.UP, giro)
	pie.y = global_position.y
	await ir_a(pie)
	await girar_a(giro)
	accion_actual = RECOGER
	ap.play_section(RECOGER, 0.0, FIN_RECOGER, 0.25, 1.0)
	await esperar(T_AGARRE)
	pelota.dejar_en(donde)
	await esperar(FIN_RECOGER - T_AGARRE)
	quieto(0.3)


func jugar(veces: int) -> void:
	var perro: Node3D = rutinas.perro
	var juego := rutinas.punto("Nino/Juego")
	var hacia := rutinas.punto("Nino/Lanzamiento").global_position
	rutinas.empezar_ronda()
	rutinas.nino_listo = true
	for i in veces:
		await girar_hacia(hacia)
		_poner(&"sostener", 0.3, 1.0, true)
		# Mira al perro y espera a que lo invite a jugar.
		if is_instance_valid(perro):
			mirada.mirar(perro, Vector3.ZERO, 1.0)
		if not await esperar_hasta(func() -> bool: return rutinas.invitado, 25.0):
			break
		await esperar(0.4)
		# Lanzamiento por abajo hacia el interior de la plaza.
		var dist := azar(distancia_min, distancia_max)
		var lateral := azar(-0.5, 0.5)
		var dir := plano(hacia - global_position).normalized()
		var destino := global_position + dir * dist + dir.cross(Vector3.UP) * lateral
		destino.y = juego.global_position.y
		rutinas.destino_lanzamiento = destino
		rutinas.punto_entrega = global_position + _toque_local.rotated(Vector3.UP, rotation.y)
		rutinas.devuelta = false
		accion_actual = &"lanzar_abajo"
		ap.play(&"lanzar_abajo", 0.2)
		await esperar(T_SUELTA)
		rutinas.pelota.lanzar(destino, 0.75, 0.8)
		rutinas.lanzada = true
		mirada.mirar(rutinas.pelota, Vector3.ZERO, 1.0)
		await esperar(1.35 - T_SUELTA)
		quieto(0.3)
		# Espera a que el perro la devuelva a sus pies.
		var ok := await esperar_hasta(func() -> bool: return rutinas.devuelta or rutinas.perro_fallo, 14.0)
		rutinas.invitado = false
		rutinas.lanzada = false
		if not ok or rutinas.perro_fallo:
			# El perro no la alcanzó: el niño va a buscarla y vuelve.
			mirada.mirar(rutinas.pelota, Vector3.ZERO, 1.0)
			await recoger_pelota()
			_poner(&"sostener", 0.3, 1.0, true)
			await ir_a(juego.global_position)
			rutinas.perro_fallo = false
			break
		# Aplaude al perro con la pelota ya a sus pies y luego la recoge.
		if is_instance_valid(perro):
			mirada.mirar(perro, Vector3.ZERO, 1.0)
		await mantener(&"aplaudir", 1.5, 0.15)
		quieto(0.2)
		mirada.mirar(rutinas.pelota, Vector3.ZERO, 1.0)
		await recoger_pelota()
		_poner(&"sostener", 0.3, 1.0, true)
		await ir_a(juego.global_position)
		rutinas.devuelta = false
	rutinas.terminar_juego()
	mirada.soltar()
