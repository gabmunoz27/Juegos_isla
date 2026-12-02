extends Node3D
## Reglas del prototipo: pescar en la punta del muelle, vender en el quiosco
## y completar la jornada al llegar a la meta de monedas.

enum Fishing { IDLE, CASTING, WAITING, BITE, REELING }

## Se emite al vender (los vecinos reaccionan).
signal sold(fish_count: int)
## Se emite cada vez que cambia el estado de la pesca.
signal fishing_changed(new_state: int)

@export_group("Reglas")
@export var coins_per_fish: int = 3
@export var goal_coins: int = 9
@export var min_wait: float = 2.0
@export var max_wait: float = 5.0
@export var bite_window: float = 1.0
@export var fishing_radius: float = 1.6
@export var sell_radius: float = 1.9
## Pausa tras terminar un intento: una pulsación repetida no relanza la boya sin querer.
@export var retry_delay: float = 0.5

@export_group("Aparejo")
## Largo del sedal que cuelga de la punta antes del lance (m).
@export var hang_length: float = 0.38
## Vuelo de la boya desde que sale de la punta hasta el agua (s).
@export var cast_flight_time: float = 0.8
## Velocidad de recogida (m/s).
@export var reel_speed: float = 3.0
## Tiempo de bajar y guardar la caña antes de poder moverse (s).
@export var recover_time: float = 0.5
## Nombre del sitio de venta en los avisos («quiosco», «mercado»…).
@export var market_name: String = "quiosco"

@export_group("Cámara")
@export var camera_focus: Vector3 = Vector3(4.5, 0.0, -0.5)
@export var camera_yaw_degrees: float = 45.0
@export var camera_pitch_degrees: float = 38.0
@export var camera_size: float = 22.0

var fish: int = 0
var coins: int = 0
var state: Fishing = Fishing.IDLE
var day_complete: bool = false

var _timer: float = 0.0
var _cooldown: float = 0.0
var _bobber: Node3D
var _line_mesh: ImmediateMesh
var _cast_end: Vector3
## La boya cuelga de la punta hasta que el golpe la suelta.
var _released: bool = false
var _hang_velocity: Vector3 = Vector3.ZERO
var _line_sag: float = 0.0
## Recogida: puntos por los que vuelve la boya y distancia ya recorrida.
var _reel_path: PackedVector3Array = PackedVector3Array()
var _reel_done: float = 0.0
var _reel_caught: bool = false
var _fish_on_line: Node3D

@onready var player: Player = $Player
@onready var camera: Camera3D = $Camera3D
@onready var fishing_spot: Marker3D = $Markers/FishingSpot
@onready var cast_target: Marker3D = $Markers/CastTarget
@onready var sell_spot: Marker3D = $Markers/SellSpot
@onready var hud: Hud = $HUD


var sonido_venta := AudioStreamPlayer.new()


func _ready() -> void:
	# Después de las animaciones: la boya y el sedal siguen la punta en el mismo fotograma.
	process_priority = 100
	randomize()
	_ensure_input_actions()
	_setup_camera()
	player.camera = camera
	player.line_released.connect(_on_line_released)
	_setup_line()
	# Banda sonora (rota los temas de audio/musica y baja durante la picada).
	var musica := Musica.new()
	musica.name = "Musica"
	add_child(musica)
	var orilla := AudioStreamPlayer.new()
	orilla.stream = preload("res://audio/puerto/orilla.ogg")
	orilla.volume_db = -23.0
	add_child(orilla)
	orilla.play()
	sonido_venta.stream = preload("res://audio/puerto/monedas.wav")
	sonido_venta.volume_db = -10.0
	add_child(sonido_venta)
	_update_hud()


func _setup_camera() -> void:
	var yaw := deg_to_rad(camera_yaw_degrees)
	var pitch := deg_to_rad(camera_pitch_degrees)
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 60.0
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = camera_size
	camera.near = 0.1
	camera.far = 200.0
	camera.look_at_from_position(camera_focus + offset, camera_focus, Vector3.UP)


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	match state:
		Fishing.CASTING:
			if not _released:
				_hang_bobber(delta)
		Fishing.REELING:
			_advance_reel(delta)
		Fishing.WAITING:
			_timer -= delta
			if _timer <= 0.0:
				_start_bite()
		Fishing.BITE:
			_timer -= delta
			if _timer <= 0.0:
				_start_reel(false, false, "Se escapó… vuelve a intentarlo.")
	_draw_line()
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or event.is_echo():
		return
	match state:
		Fishing.IDLE:
			if _cooldown > 0.0:
				return
			if _near(fishing_spot, fishing_radius):
				_cast()
			elif _near(sell_spot, sell_radius) and fish > 0:
				_sell()
		Fishing.WAITING:
			_start_reel(false, true, "Demasiado pronto: el pez se asustó.")
		Fishing.BITE:
			fish += 1
			_start_reel(true, true, "¡Atrapaste un pez!")
		# CASTING y REELING ignoran las pulsaciones repetidas.


# --- Pesca -------------------------------------------------------------------

func _cast() -> void:
	_set_state(Fishing.CASTING)
	player.can_move = false
	var to_water := cast_target.global_position - player.global_position
	to_water.y = 0.0
	player.face(to_water.normalized())
	_cast_end = cast_target.global_position + Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6))
	_bobber = _make_bobber()
	add_child(_bobber)
	_released = false
	_hang_velocity = Vector3.ZERO
	_line_sag = 0.0
	player.play_cast()
	_bobber.global_position = player.rod_tip_position() + Vector3.DOWN * hang_length


## Mientras prepara, la boya cuelga de la punta y se balancea con la caña.
func _hang_bobber(delta: float) -> void:
	if not is_instance_valid(_bobber):
		return
	var target := player.rod_tip_position() + Vector3.DOWN * hang_length
	var p := _bobber.global_position
	_hang_velocity += (target - p) * 90.0 * delta
	_hang_velocity *= exp(-7.0 * delta)
	p += _hang_velocity * delta
	# El sedal no se estira: la boya queda a hang_length de la punta como mucho.
	var tip := player.rod_tip_position()
	if p.distance_to(tip) > hang_length:
		p = tip + (p - tip).normalized() * hang_length
	_bobber.global_position = p


## El golpe pasa por delante: la boya sale de la punta hacia el agua.
func _on_line_released() -> void:
	if state != Fishing.CASTING or not is_instance_valid(_bobber) or _released:
		return
	_released = true
	_line_sag = 0.08
	var start := _bobber.global_position
	var forward := _cast_end - player.global_position
	forward.y = 0.0
	var control := player.rod_tip_position() + forward.normalized() * 1.6 + Vector3.UP * 1.8
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		if is_instance_valid(_bobber):
			var a := start.lerp(control, t)
			var b := control.lerp(_cast_end, t)
			_bobber.global_position = a.lerp(b, t), 0.0, 1.0, cast_flight_time)
	tween.tween_callback(_on_cast_landed)


func _on_cast_landed() -> void:
	if state != Fishing.CASTING:
		return
	_splash(_cast_end, 0.6)
	_line_sag = 0.35
	_set_state(Fishing.WAITING)
	_timer = randf_range(min_wait, max_wait)


func _start_bite() -> void:
	_set_state(Fishing.BITE)
	_play_bite_sound()
	player.play_bite()
	_timer = bite_window
	if is_instance_valid(_bobber):
		var tween := create_tween()
		tween.tween_property(_bobber, "position:y", _bobber.position.y - 0.3, 0.12)
		_splash(_bobber.global_position, 1.0)
		hud.flash_action()


## Recogida continua: la boya vuelve por el agua hasta el muelle y sube a la
## punta. Con pez, éste cuelga del anzuelo. `strike`: el jugador ha tirado.
func _start_reel(caught: bool, strike: bool, message: String) -> void:
	_set_state(Fishing.REELING)
	hud.show_message(message)
	_reel_caught = caught
	_reel_done = 0.0
	_line_sag = 0.12
	player.play_reel(strike)
	if not is_instance_valid(_bobber):
		_finish_reel()
		return
	var start := _bobber.global_position
	var shore := player.global_position + (start - player.global_position) * Vector3(1, 0, 1)
	var near := player.global_position + (shore - player.global_position).normalized() * 1.3
	near.y = 0.05
	_reel_path = PackedVector3Array([start, Vector3(start.x, 0.05, start.z), near])
	if caught:
		_fish_on_line = Aparejo.hacer_pez()
		_bobber.add_child(_fish_on_line)
		_fish_on_line.position = Vector3(0, -0.28, 0)


func _advance_reel(delta: float) -> void:
	if not is_instance_valid(_bobber):
		return
	# El último tramo sube hasta colgar de la punta, que se mueve con la caña.
	var path := _reel_path.duplicate()
	path.append(player.rod_tip_position() + Vector3.DOWN * hang_length)
	var speed := reel_speed if _reel_done < _path_length(path, path.size() - 2) else reel_speed * 0.6
	_reel_done += speed * delta
	var left := _reel_done
	for i in path.size() - 1:
		var seg := path[i].distance_to(path[i + 1])
		if left <= seg:
			_bobber.global_position = path[i].lerp(path[i + 1], left / maxf(seg, 0.001))
			if is_instance_valid(_fish_on_line):
				_fish_on_line.rotation.z = sin(_reel_done * 9.0) * 0.5
			return
		left -= seg
	_bobber.global_position = path[path.size() - 1]
	_finish_reel()


func _path_length(path: PackedVector3Array, upto: int) -> float:
	var total := 0.0
	for i in upto:
		total += path[i].distance_to(path[i + 1])
	return total


## La boya llega a la punta: guarda la caña y vuelve a dejar moverse.
func _finish_reel() -> void:
	if state != Fishing.REELING:
		return
	var caught := _reel_caught
	if is_instance_valid(_bobber):
		_bobber.queue_free()
	_bobber = null
	_fish_on_line = null
	player.play_recover(caught)
	await get_tree().create_timer(recover_time).timeout
	if state != Fishing.REELING:
		return
	_set_state(Fishing.IDLE)
	_cooldown = retry_delay
	player.can_move = true


# --- Venta -------------------------------------------------------------------

func _sell() -> void:
	var earned := fish * coins_per_fish
	var sold_count := fish
	coins += earned
	hud.show_message("Vendiste %d %s por %d monedas." % [fish, "pez" if fish == 1 else "peces", earned])
	fish = 0
	sold.emit(sold_count)
	sonido_venta.play()
	if coins >= goal_coins and not day_complete:
		day_complete = true
		hud.show_day_complete()
		player.play_cheer()


# --- Interfaz ----------------------------------------------------------------

func _update_hud() -> void:
	hud.set_counts(fish, coins, goal_coins)
	hud.set_action(_current_action())


func _current_action() -> String:
	match state:
		Fishing.CASTING:
			return "Lanzando…"
		Fishing.WAITING:
			return "Esperando a que piquen…"
		Fishing.BITE:
			return "[E] ¡Tira ahora!"
		Fishing.REELING:
			return "Recogiendo el sedal…"
	if _near(fishing_spot, fishing_radius):
		return "[E] Lanzar la boya"
	if _near(sell_spot, sell_radius):
		if fish > 0:
			return "[E] Vender %d %s (+%d monedas)" % [fish, "pez" if fish == 1 else "peces", fish * coins_per_fish]
		return "%s: trae peces para vender" % market_name.capitalize()
	if fish > 0:
		return "Lleva tus peces al %s" % market_name
	return "Ve a la punta del muelle a pescar"


func _near(marker: Marker3D, radius: float) -> bool:
	var a := player.global_position
	var b := marker.global_position
	return Vector2(a.x - b.x, a.z - b.z).length() <= radius


# --- Efectos -----------------------------------------------------------------

func _make_bobber() -> Node3D:
	return Aparejo.hacer_boya()


func _set_state(new_state: Fishing) -> void:
	state = new_state
	fishing_changed.emit(new_state)


## Aviso corto y claro de picada (dos notas). Los vecinos no ladran encima.
func _play_bite_sound() -> void:
	var player_node := get_node_or_null("BiteSound") as AudioStreamPlayer
	if player_node == null:
		player_node = AudioStreamPlayer.new()
		player_node.name = "BiteSound"
		player_node.volume_db = -6.0
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = 22050
		var data := PackedByteArray()
		var n := int(0.32 * 22050)
		data.resize(n * 2)
		for i in n:
			var t := i / 22050.0
			var f := 880.0 if t < 0.14 else 1320.0
			var local := t if t < 0.14 else t - 0.16
			var env := 0.0 if (t > 0.14 and t < 0.16) else exp(-local * 18.0)
			var v := int(clampf(sin(TAU * f * t) * env * 0.6, -1.0, 1.0) * 32767.0)
			data.encode_s16(i * 2, v)
		wav.data = data
		player_node.stream = wav
		add_child(player_node)
	player_node.play()


## Onda que se expande y se desvanece sobre el agua.
func _splash(at: Vector3, strength: float) -> void:
	for i in 2:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.42
		torus.outer_radius = 0.5
		torus.rings = 24
		torus.ring_segments = 4
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1, 1, 1, 0.9)
		torus.material = mat
		ring.mesh = torus
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		ring.global_position = Vector3(at.x, 0.06, at.z)
		ring.scale = Vector3(0.3, 0.15, 0.3)
		var size := (2.0 + i * 1.2) * strength
		var tween := create_tween().set_parallel(true)
		tween.tween_property(ring, "scale", Vector3(size, 0.15, size), 0.9 + i * 0.3).set_delay(i * 0.18)
		tween.tween_property(mat, "albedo_color:a", 0.0, 0.9 + i * 0.3).set_delay(i * 0.18)
		tween.chain().tween_callback(ring.queue_free)


func _setup_line() -> void:
	_line_mesh = ImmediateMesh.new()
	var line := MeshInstance3D.new()
	line.name = "FishingLine"
	line.mesh = _line_mesh
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.98, 0.95, 0.88)
	line.material_override = mat
	add_child(line)


func _draw_line() -> void:
	_line_mesh.clear_surfaces()
	if not is_instance_valid(_bobber):
		return
	var a := player.rod_tip_position()
	var b := _bobber.global_position + Vector3.UP * 0.1
	_line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 9:
		var t := i / 8.0
		var p := a.lerp(b, t)
		p.y -= sin(t * PI) * _line_sag * minf(a.distance_to(b) / 3.0, 1.0)  # comba
		_line_mesh.surface_add_vertex(p)
	_line_mesh.surface_end()


## Respaldo por si el mapa de controles de project.godot no se cargó.
func _ensure_input_actions() -> void:
	var keys := {
		"move_forward": KEY_W, "move_back": KEY_S,
		"move_left": KEY_A, "move_right": KEY_D, "interact": KEY_E,
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		if InputMap.action_get_events(action).is_empty():
			var ev := InputEventKey.new()
			ev.physical_keycode = keys[action]
			InputMap.action_add_event(action, ev)
