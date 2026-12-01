class_name Player
extends CharacterBody3D
## Pescador: camina con WASD en relación con la cámara y no se cae al agua.

@export var speed: float = 3.6
## Escena con la animación de correr (de Meshy). Se suma al AnimationPlayer del modelo.
@export var run_animation_source: PackedScene
## Velocidad de la animación al moverse (ajústala si los pies "patinan").
@export var run_animation_speed: float = 0.95
## Escena con las acciones de Meshy: Idle, Over_Shoulder_Throw, Pull_Radish y Cheer_with_One_Hand_Up.
@export var actions_animation_source: PackedScene
## Momento de la animación de caminar que se usa como pose quieta si no hay "Idle".
@export var idle_pose_time: float = 0.27

@export_group("Tramos de las acciones (segundos)")
## Lance: tramo de Over_Shoulder_Throw en que suelta la boya.
@export var cast_from: float = 2.35
@export var cast_to: float = 3.5
@export var cast_speed: float = 1.6
## Pose de espera con los brazos al frente, como sosteniendo la caña.
@export var hold_pose_time: float = 1.9
## Tirón al atrapar: tramo de Pull_Radish.
@export var pull_from: float = 2.9
@export var pull_to: float = 3.8
@export var pull_speed: float = 1.4
@export var turn_speed: float = 12.0
@export var gravity: float = 20.0
## Distancia por delante en la que se busca suelo antes de dar un paso.
@export var edge_probe: float = 0.4

var can_move: bool = true
var camera: Camera3D

var _anim: AnimationPlayer
var _walk_name: StringName = &""
var _run_name: StringName = &""
var _moving: bool = false
var _busy: bool = false  # una acción (lance, espera, tirón, festejo) manda sobre la pose quieta
var _sequence: int = 0

@onready var visual: Node3D = $Visual
@onready var rod_pivot: Node3D = $RodPivot
@onready var rod_tip: Marker3D = $RodPivot/RodTip


func _ready() -> void:
	_setup_animations()
	_set_idle_pose()


## Muestra u oculta la caña (solo se ve mientras pesca).
func show_rod(value: bool) -> void:
	rod_pivot.visible = value


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3.ZERO
	if can_move and input != Vector2.ZERO and camera:
		var forward := -camera.global_basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var right := camera.global_basis.x
		right.y = 0.0
		right = right.normalized()
		direction = (right * input.x - forward * input.y).normalized()

	var horizontal := direction * speed
	# No dejar que camine fuera de la isla o del muelle; se desliza por el borde.
	if horizontal != Vector3.ZERO and not _has_ground_ahead(horizontal):
		var only_x := Vector3(horizontal.x, 0, 0)
		var only_z := Vector3(0, 0, horizontal.z)
		if only_x.length() > 0.01 and _has_ground_ahead(only_x):
			horizontal = only_x
		elif only_z.length() > 0.01 and _has_ground_ahead(only_z):
			horizontal = only_z
		else:
			horizontal = Vector3.ZERO

	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravity * delta
	move_and_slide()

	if direction != Vector3.ZERO:
		face(direction, delta)
	rod_pivot.rotation.y = visual.rotation.y
	_update_animation(Vector2(velocity.x, velocity.z).length() > 0.1)


## Gira el modelo para que mire hacia `direction` (el frente del modelo es -Z).
func face(direction: Vector3, delta: float = 1.0) -> void:
	var target := atan2(-direction.x, -direction.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, target, clampf(turn_speed * delta, 0.0, 1.0))
	rod_pivot.rotation.y = visual.rotation.y


func rod_tip_position() -> Vector3:
	return rod_tip.global_position


func _has_ground_ahead(horizontal: Vector3) -> bool:
	var probe := global_position + horizontal.normalized() * edge_probe + Vector3.UP * 0.8
	var query := PhysicsRayQueryParameters3D.create(probe, probe + Vector3.DOWN * 2.0)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.position.y > global_position.y - 0.5


# --- Animación del modelo de Meshy -------------------------------------------

const IDLE := &"Idle"
const THROW := &"Over_Shoulder_Throw"
const PULL := &"Pull_Radish"
const CHEER := &"Cheer_with_One_Hand_Up"


## Lanza la boya y se queda sosteniendo la caña.
func play_cast() -> void:
	if not _has(THROW):
		return
	var id := _begin_action()
	_anim.speed_scale = 1.0
	_anim.play_section(THROW, cast_from, cast_to, 0.15, cast_speed)
	await _anim.animation_finished
	if id == _sequence:
		_hold_pose()


## Tira de la caña y festeja el pez.
func play_catch() -> void:
	var id := _begin_action()
	_anim.speed_scale = 1.0
	if _has(PULL):
		show_rod(true)
		_anim.play_section(PULL, pull_from, pull_to, 0.1, pull_speed)
		await _anim.animation_finished
		show_rod(false)
		if id != _sequence:
			return
	play_cheer(id)


## Festeja con la mano en alto y vuelve a la pose quieta.
func play_cheer(id: int = -1) -> void:
	if not _has(CHEER):
		play_idle()
		return
	if id < 0:
		id = _begin_action()
	_anim.speed_scale = 1.0
	_anim.play(CHEER, 0.15)
	await _anim.animation_finished
	if id == _sequence:
		play_idle()


## Vuelve a la pose quieta (por ejemplo, si el pez se escapa).
func play_idle() -> void:
	_sequence += 1
	_busy = false
	_set_idle_pose()


func _begin_action() -> int:
	_sequence += 1
	_busy = true
	return _sequence


func _hold_pose() -> void:
	_anim.play(THROW, 0.2)
	_anim.seek(hold_pose_time, true)
	_anim.pause()


func _has(anim_name: StringName) -> bool:
	return _anim != null and _anim.has_animation(anim_name)


func _setup_animations() -> void:
	var players := visual.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return  # formas primitivas: sin animación
	_anim = players[0]
	var names := _anim.get_animation_list()
	if names.is_empty():
		_anim = null
		return
	_walk_name = names[0]
	_anim.get_animation(_walk_name).loop_mode = Animation.LOOP_LINEAR
	_run_name = _walk_name
	var library := _anim.get_animation_library(&"")
	for anim in _copy_animations(run_animation_source):
		library.add_animation(&"correr", anim)
		_run_name = &"correr"
		break
	for anim in _copy_animations(actions_animation_source):
		library.add_animation(StringName(anim.resource_name), anim)
	if _has(IDLE):
		_anim.get_animation(IDLE).loop_mode = Animation.LOOP_LINEAR
	for one_shot in [THROW, PULL, CHEER]:
		if _has(one_shot):
			_anim.get_animation(one_shot).loop_mode = Animation.LOOP_NONE
	_anim.get_animation(_run_name).loop_mode = Animation.LOOP_LINEAR


## Copia las animaciones de otro .glb con el mismo esqueleto.
func _copy_animations(source_scene: PackedScene) -> Array[Animation]:
	var result: Array[Animation] = []
	if source_scene == null:
		return result
	var source := source_scene.instantiate()
	var source_players := source.find_children("*", "AnimationPlayer", true, false)
	if not source_players.is_empty():
		var source_player: AnimationPlayer = source_players[0]
		for anim_name in source_player.get_animation_list():
			var anim: Animation = source_player.get_animation(anim_name).duplicate()
			anim.resource_name = anim_name
			result.append(anim)
	source.free()
	return result


func _update_animation(moving: bool) -> void:
	if _anim == null:
		return
	if moving:
		if not _moving or _busy:
			_sequence += 1
			_busy = false
			_anim.speed_scale = run_animation_speed
			_anim.play(_run_name, 0.15)
	elif _moving:
		_set_idle_pose()
	_moving = moving


func _set_idle_pose() -> void:
	if _anim == null:
		return
	_anim.speed_scale = 1.0
	if _has(IDLE):
		_anim.play(IDLE, 0.2)
		return
	_anim.play(_walk_name, 0.15)
	_anim.seek(idle_pose_time, true)
	_anim.pause()
