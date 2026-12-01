extends Vecino
## Abuelo: puerta de la casa con buganvilla → borde de la plaza → banca
## mirando al mar → se sienta 20–35 s mirando los botes (y sigue a las
## gaviotas con la cabeza) → se levanta y vuelve a su puerta.

@export var sentado_min: float = 20.0
@export var sentado_max: float = 35.0
@export var pausa_puerta_min: float = 5.0
@export var pausa_puerta_max: float = 10.0
## Distancia máxima a la que sigue con la cabeza a una gaviota en vuelo.
@export var alcance_gaviotas: float = 16.0

const SENTARSE := &"Stand_to_Sit_Transition_M"
const SENTADO := &"Chair_Sit_Idle_M"
const LEVANTARSE := &"Sit_to_Stand_Transition_M"

var sentado: bool = false
var _cadera := {}  # clip -> {inicio, fin} (cadera en espacio del modelo, ya escalada)


func _ready() -> void:
	super._ready()
	for clip in [SENTARSE, SENTADO, LEVANTARSE, &"Idle"]:
		_cadera[clip] = {"inicio": _cadera_en(clip, 0.0), "fin": _cadera_en(clip, ap.get_animation(clip).length)}
	quieto(0.0)
	_rutina.call_deferred()


func _cadera_en(clip: StringName, t: float) -> Vector3:
	ap.play(clip)
	ap.seek(t, true)
	var h := skel.get_bone_global_pose(skel.find_bone("Hips")).origin * 0.01 * escala_modelo
	ap.stop()
	return Vector3(h.x, 0.0, h.z)


## Posición (de pie) desde la que la transición deja la cadera sobre `pelvis`.
func posicion_aproximacion() -> Vector3:
	var pelvis := rutinas.punto("Abuelo/Pelvis")
	var giro := pelvis.global_rotation.y
	var fin: Vector3 = _cadera[SENTARSE].fin
	var p := pelvis.global_position - fin.rotated(Vector3.UP, giro)
	p.y = rutinas.punto("Abuelo/Aproximacion").global_position.y
	return p


func _rutina() -> void:
	await esperar(azar(0.5, 4.0))
	while true:
		await recorrer(rutinas.puntos("Abuelo", ["Plaza", "Borde", "Giro"]))
		await ir_a(posicion_aproximacion())
		await sentarse()
		await descansar_en_banca(azar(sentado_min, sentado_max))
		await levantarse()
		await recorrer(rutinas.puntos("Abuelo", ["Giro", "Borde", "Plaza", "Puerta"]))
		await girar_a(rutinas.punto("Abuelo/Puerta").global_rotation.y)
		mirada.mirar(null, rutinas.punto("Abuelo/Mar").global_position, 0.5)
		await esperar(azar(pausa_puerta_min, pausa_puerta_max))
		mirada.soltar()


func sentarse() -> void:
	var pelvis := rutinas.punto("Abuelo/Pelvis")
	await girar_a(pelvis.global_rotation.y)
	visual.position = Vector3.ZERO
	await actuar(SENTARSE, 0.3)
	# El clip sentado tiene la cadera en otro sitio: se compensa para que no salte.
	var desfase: Vector3 = _cadera[SENTARSE].fin - _cadera[SENTADO].inicio
	_poner(SENTADO, 0.35, 1.0, true)
	var tw := create_tween()
	tw.tween_property(visual, "position", desfase, 0.35)
	sentado = true


func descansar_en_banca(segundos: float) -> void:
	var mar := rutinas.punto("Abuelo/Mar").global_position
	mirada.mirar(null, mar, 0.6)
	var t := 0.0
	var siguiendo: Node3D = null
	while t < segundos:
		t += await _tick
		var g := _gaviota_cercana()
		if g != siguiendo:
			siguiendo = g
			if g:
				mirada.mirar(g, Vector3.ZERO, 1.0)
			else:
				mirada.mirar(null, mar, 0.6)
	mirada.soltar()


func _gaviota_cercana() -> Node3D:
	var mejor: Node3D = null
	var mejor_d := alcance_gaviotas
	for g in rutinas.gaviotas_en_vuelo:
		if is_instance_valid(g):
			var d := g.global_position.distance_to(global_position)
			if d < mejor_d:
				mejor_d = d
				mejor = g
	return mejor


func levantarse() -> void:
	var desfase: Vector3 = _cadera[SENTARSE].fin - _cadera[LEVANTARSE].inicio
	visual.position = desfase
	await actuar(LEVANTARSE, 0.35)
	# De pie otra vez: el cuerpo pasa a donde quedó la cadera.
	var fin_local: Vector3 = desfase + _cadera[LEVANTARSE].fin - _cadera[&"Idle"].inicio
	global_position += fin_local.rotated(Vector3.UP, rotation.y)
	visual.position = Vector3.ZERO
	quieto(0.3)
	sentado = false
