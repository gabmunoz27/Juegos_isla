extends Node3D
## Reglas del prototipo: pescar en la punta del muelle, vender en el quiosco
## y completar la jornada al llegar a la meta de monedas.

enum Fishing { IDLE, CASTING, WAITING, BITE }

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
var _cast_start: Vector3
var _cast_end: Vector3

@onready var player: Player = $Player
@onready var camera: Camera3D = $Camera3D
@onready var fishing_spot: Marker3D = $Markers/FishingSpot
@onready var cast_target: Marker3D = $Markers/CastTarget
@onready var sell_spot: Marker3D = $Markers/SellSpot
@onready var hud: Hud = $HUD


func _ready() -> void:
	randomize()
	_ensure_input_actions()
	_setup_camera()
	player.camera = camera
	_setup_line()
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
		Fishing.WAITING:
			_timer -= delta
			if _timer <= 0.0:
				_start_bite()
		Fishing.BITE:
			_timer -= delta
			if _timer <= 0.0:
				_end_fishing("Se escapó… vuelve a intentarlo.")
				player.play_idle()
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
			_end_fishing("Demasiado pronto: el pez se asustó.")
			player.play_idle()
		Fishing.BITE:
			fish += 1
			_end_fishing("¡Atrapaste un pez!")
			player.play_catch()


# --- Pesca -------------------------------------------------------------------

func _cast() -> void:
	_set_state(Fishing.CASTING)
	player.can_move = false
	player.show_rod(true)
	var to_water := cast_target.global_position - player.global_position
	to_water.y = 0.0
	player.face(to_water.normalized())
	player.play_cast()

	_bobber = _make_bobber()
	add_child(_bobber)
	_cast_start = player.rod_tip_position()
	_cast_end = cast_target.global_position + Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6))
	_bobber.global_position = _cast_start
	var tween := create_tween()
	tween.tween_method(_move_bobber, 0.0, 1.0, 0.7)
	tween.tween_callback(_on_cast_landed)


func _move_bobber(t: float) -> void:
	if is_instance_valid(_bobber):
		var p := _cast_start.lerp(_cast_end, t)
		p.y += sin(t * PI) * 2.0
		_bobber.global_position = p


func _on_cast_landed() -> void:
	if state != Fishing.CASTING:
		return
	_splash(_cast_end, 0.6)
	_set_state(Fishing.WAITING)
	_timer = randf_range(min_wait, max_wait)


func _start_bite() -> void:
	_set_state(Fishing.BITE)
	_play_bite_sound()
	_timer = bite_window
	if is_instance_valid(_bobber):
		var tween := create_tween()
		tween.tween_property(_bobber, "position:y", _bobber.position.y - 0.3, 0.12)
		_splash(_bobber.global_position, 1.0)
		hud.flash_action()


func _end_fishing(message: String) -> void:
	_set_state(Fishing.IDLE)
	_cooldown = retry_delay
	player.can_move = true
	player.show_rod(false)
	if is_instance_valid(_bobber):
		_bobber.queue_free()
	_bobber = null
	hud.show_message(message)


# --- Venta -------------------------------------------------------------------

func _sell() -> void:
	var earned := fish * coins_per_fish
	var sold_count := fish
	coins += earned
	hud.show_message("Vendiste %d %s por %d monedas." % [fish, "pez" if fish == 1 else "peces", earned])
	fish = 0
	sold.emit(sold_count)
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
		p.y -= sin(t * PI) * 0.35  # un poco de comba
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
