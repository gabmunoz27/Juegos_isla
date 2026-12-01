class_name Vecino
extends Habitante
## Vecino con esqueleto de Meshy: camina por marcadores, gira antes de cada
## acción, reproduce los clips de Meshy y los gestos creados en Godot, y
## puede girar la cabeza hacia algo (MiradaHueso).
##
## El nodo hijo `Visual` es el GLB de caminar del personaje. Las acciones de
## Meshy (otro GLB con el mismo esqueleto) se copian a su AnimationPlayer.

## GLB de Meshy con las acciones de este personaje (mismo esqueleto).
@export var acciones: PackedScene
## GLB opcional con la carrera de Meshy.
@export var carrera: PackedScene
@export var escala_modelo: float = 0.9
## Velocidad de marcha en m/s. La animación se ajusta a la zancada.
@export var velocidad: float = 1.0
@export var velocidad_carrera: float = 2.4
## Giro en el sitio (rad/s) antes de echar a andar o de actuar.
@export var velocidad_giro: float = 3.5
@export var radio: float = 0.26
@export var altura: float = 1.4

var ap: AnimationPlayer
var skel: Skeleton3D
var visual: Node3D
var mirada: MiradaHueso
var jugador: Node3D
var accion_actual: StringName = &""
## Velocidad de la zancada (m/s) con la animación a velocidad 1, ya escalada.
var zancada: float = 0.85
var zancada_carrera: float = 2.0


func _ready() -> void:
	super._ready()
	visual = $Visual
	visual.scale = Vector3.ONE * escala_modelo
	ap = visual.find_children("*", "AnimationPlayer", true, false)[0]
	skel = visual.find_children("*", "Skeleton3D", true, false)[0]
	# Biblioteca propia: la del GLB es un recurso compartido (al recargar la
	# escena ya tendría los cambios de la vez anterior).
	var original := ap.get_animation_library(&"")
	var primera: StringName = original.get_animation_list()[0]
	var lib := AnimationLibrary.new()
	for n in original.get_animation_list():
		lib.add_animation(&"caminar" if n == primera else n, original.get_animation(n).duplicate())
	ap.remove_animation_library(&"")
	ap.add_animation_library(&"", lib)
	ap.get_animation(&"caminar").loop_mode = Animation.LOOP_LINEAR
	for anim in _copiar(acciones):
		lib.add_animation(StringName(anim.resource_name), anim)
	for anim in _copiar(carrera):
		lib.add_animation(&"correr", anim)
		anim.loop_mode = Animation.LOOP_LINEAR
		break
	if ap.has_animation(&"Idle"):
		ap.get_animation(&"Idle").loop_mode = Animation.LOOP_LINEAR
	zancada = _medir_zancada(&"caminar")
	if ap.has_animation(&"correr"):
		zancada_carrera = _medir_zancada(&"correr")
	_crear_gestos()
	mirada = MiradaHueso.new()
	mirada.name = "Mirada"
	skel.add_child(mirada)
	mirada.configurar(skel)
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = radio
	capsula.height = altura
	forma.shape = capsula
	forma.position.y = altura * 0.5
	add_child(forma)
	quieto(0.0)


## Gestos propios del personaje (los crea cada subclase).
func _crear_gestos() -> void:
	pass


func _copiar(escena: PackedScene) -> Array[Animation]:
	var result: Array[Animation] = []
	if escena == null:
		return result
	var src := escena.instantiate()
	var players := src.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		var p: AnimationPlayer = players[0]
		for n in p.get_animation_list():
			var a: Animation = p.get_animation(n).duplicate()
			a.resource_name = n
			a.loop_mode = Animation.LOOP_NONE
			result.append(a)
	src.free()
	return result


## Velocidad a la que el pie apoyado va hacia atrás con la animación a 1x.
func _medir_zancada(anim: StringName) -> float:
	var largo := ap.get_animation(anim).length
	var pie := skel.find_bone("LeftFoot")
	ap.play(anim)
	var muestras: Array[Vector3] = []
	for k in 24:
		ap.seek(largo * k / 24.0, true)
		muestras.append(skel.get_bone_global_pose(pie).origin * 0.01)
	ap.stop()
	var min_y := 1e9
	for m in muestras:
		min_y = minf(min_y, m.y)
	# Tramo apoyado: el pie está cerca del suelo y retrocede.
	var dist := 0.0
	var t := 0.0
	for k in 24:
		var a := muestras[k]
		var b := muestras[(k + 1) % 24]
		if a.y < min_y + 0.03 and b.y < min_y + 0.03 and b.z < a.z:
			dist += a.z - b.z
			t += largo / 24.0
	if t <= 0.0:
		return 0.85 * escala_modelo
	return dist / t * escala_modelo


# --- Animación ---------------------------------------------------------------

func quieto(mezcla: float = 0.3) -> void:
	_poner(&"Idle", mezcla, 1.0, true)


func _poner(nombre: StringName, mezcla: float, vel: float, bucle: bool) -> void:
	if not ap.has_animation(nombre):
		return
	if bucle:
		ap.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	if accion_actual == nombre and ap.is_playing() and bucle:
		ap.speed_scale = vel
		return
	accion_actual = nombre
	ap.speed_scale = 1.0
	ap.play(nombre, mezcla, vel)


## Reproduce un clip (o un tramo) y espera a que acabe.
func actuar(nombre: StringName, mezcla: float = 0.3, vel: float = 1.0, desde: float = 0.0, hasta: float = -1.0) -> void:
	if not ap.has_animation(nombre):
		await esperar(0.5)
		return
	var largo := ap.get_animation(nombre).length
	var fin := hasta if hasta > 0.0 else largo
	accion_actual = nombre
	ap.speed_scale = 1.0
	ap.play_section(nombre, desde, fin, mezcla, vel)
	await esperar((fin - desde) / vel)


## Mantiene en bucle un clip durante `segundos`.
func mantener(nombre: StringName, segundos: float, mezcla: float = 0.3) -> void:
	_poner(nombre, mezcla, 1.0, true)
	await esperar(segundos)


# --- Desplazamiento ------------------------------------------------------------

func rumbo() -> float:
	return rotation.y


func adelante() -> Vector3:
	return Vector3(sin(rotation.y), 0.0, cos(rotation.y))


## Gira en el sitio hasta mirar hacia `punto`.
func girar_hacia(punto: Vector3) -> void:
	var dir := plano(punto - global_position)
	if dir.length() < 0.01:
		return
	await girar_a(atan2(dir.x, dir.z))


func girar_a(angulo: float) -> void:
	var diff := absf(angle_difference(rotation.y, angulo))
	if diff < 0.05:
		rotation.y = angulo
		return
	if diff > 0.5:
		quieto(0.2)
	while absf(angle_difference(rotation.y, angulo)) > 0.02:
		var d: float = await _tick
		rotation.y = rotate_toward(rotation.y, angulo, velocidad_giro * d)
	rotation.y = angulo


## Camina por una lista de puntos (Vector3 o Marker3D).
func recorrer(puntos: Array, correr: bool = false) -> void:
	for p in puntos:
		var destino: Vector3 = p.global_position if p is Node3D else p
		await ir_a(destino, correr)
	quieto()


func ir_a(destino: Vector3, correr: bool = false, vel_override: float = -1.0) -> void:
	var inicio := global_position
	var total := distancia_plana(inicio, destino)
	if total < 0.05:
		return
	var dir0 := plano(destino - inicio).normalized()
	# Gira primero si el cambio de rumbo es grande.
	if absf(angle_difference(rotation.y, atan2(dir0.x, dir0.z))) > 0.9:
		await girar_a(atan2(dir0.x, dir0.z))
	var vel := vel_override if vel_override > 0.0 else (velocidad_carrera if correr else velocidad)
	var anim := &"correr" if correr and ap.has_animation(&"correr") else &"caminar"
	var natural := zancada_carrera if anim == &"correr" else zancada
	_poner(anim, 0.2, vel / maxf(natural, 0.1), true)
	var bloqueado := 0.0
	while true:
		var d: float = await _tick
		if _jugador_delante() and bloqueado < 2.5:
			bloqueado += d
			if accion_actual != &"Idle":
				quieto(0.15)
			continue
		if accion_actual != anim:
			_poner(anim, 0.2, vel / maxf(natural, 0.1), true)
		var resto := plano(destino - global_position)
		var dist := resto.length()
		var paso := vel * d
		var hecho := 1.0 - (dist - paso) / total
		if paso >= dist:
			global_position = destino
			break
		var dir := resto / dist
		rotation.y = rotate_toward(rotation.y, atan2(dir.x, dir.z), velocidad_giro * 1.5 * d)
		var p := global_position + dir * paso
		p.y = lerpf(inicio.y, destino.y, clampf(hecho, 0.0, 1.0))
		global_position = p


## Cede el paso si el jugador está justo delante.
func _jugador_delante() -> bool:
	if not is_instance_valid(jugador):
		return false
	var to := plano(jugador.global_position - global_position)
	return to.length() < 0.95 and to.normalized().dot(adelante()) > 0.5


func jugador_cerca(radio_m: float) -> bool:
	return is_instance_valid(jugador) and distancia_plana(jugador.global_position, global_position) < radio_m


## Posición del hueso en el mundo.
func hueso_global(nombre: String) -> Vector3:
	var i := skel.find_bone(nombre)
	return skel.global_transform * skel.get_bone_global_pose(i).origin
