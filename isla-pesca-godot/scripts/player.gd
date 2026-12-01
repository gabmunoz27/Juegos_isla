class_name Player
extends CharacterBody3D
## Pescador: camina con WASD en relación con la cámara y no se cae al agua.
## Pesca con la caña en la mano derecha (PescaAnim): prepara, lanza (la boya
## sale de la punta en el golpe), espera, nota la picada, recoge y guarda.

## La caña pasa por delante en el golpe: main suelta la boya desde la punta.
signal line_released

@export var speed: float = 3.6
## Escena con la animación de correr (de Meshy). Se suma al AnimationPlayer del modelo.
@export var run_animation_source: PackedScene
## Velocidad de la animación al moverse (ajústala si los pies "patinan").
@export var run_animation_speed: float = 0.95
## Escena con las acciones de Meshy: Idle, Over_Shoulder_Throw, Pull_Radish y Cheer_with_One_Hand_Up.
@export var actions_animation_source: PackedScene
## Momento de la animación de caminar que se usa como pose quieta si no hay "Idle".
@export var idle_pose_time: float = 0.27

@export_group("Pesca")
## Velocidad de la animación del lance (preparación + golpe).
@export var cast_speed: float = 1.0
## Sin esqueleto (formas primitivas): segundos hasta soltar la boya.
@export var fallback_release: float = 0.35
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
var _skeleton: Skeleton3D
var _hand_rod: Node3D  # caña en la mano (BoneAttachment3D)
var _hand_tip: Marker3D

@onready var visual: Node3D = $Visual
@onready var rod_pivot: Node3D = $RodPivot
@onready var rod_tip: Marker3D = $RodPivot/RodTip


func _ready() -> void:
	_setup_animations()
	_set_idle_pose()


## Muestra u oculta la caña (solo se ve mientras pesca).
func show_rod(value: bool) -> void:
	if _hand_rod:
		_hand_rod.visible = value
		rod_pivot.visible = false
	else:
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
	if _hand_rod:
		return PescaAnim.punta_global(_skeleton, _hand_tip)
	return rod_tip.global_position


func _has_ground_ahead(horizontal: Vector3) -> bool:
	var probe := global_position + horizontal.normalized() * edge_probe + Vector3.UP * 0.8
	var query := PhysicsRayQueryParameters3D.create(probe, probe + Vector3.DOWN * 2.0)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.position.y > global_position.y - 0.5


# --- Animación del modelo de Meshy -------------------------------------------

const IDLE := &"Idle"
const CHEER := &"Cheer_with_One_Hand_Up"


## Prepara y lanza. Emite line_released cuando la caña pasa por delante y
## termina sosteniendo la caña al frente (pesca_espera).
func play_cast() -> void:
	var id := _begin_action()
	show_rod(true)
	if not _has(PescaAnim.LANCE):
		await get_tree().create_timer(fallback_release).timeout
		if id == _sequence:
			line_released.emit()
		return
	_anim.speed_scale = 1.0
	_anim.play(PescaAnim.LANCE, 0.15, cast_speed)
	while id == _sequence and _anim.current_animation == PescaAnim.LANCE \
			and _anim.current_animation_position < PescaAnim.SUELTA:
		await get_tree().process_frame
	if id != _sequence:
		return
	line_released.emit()
	while id == _sequence and _anim.is_playing() and _anim.current_animation == PescaAnim.LANCE:
		await get_tree().process_frame
	if id == _sequence:
		_play_loop(PescaAnim.ESPERA, 0.2)


## La punta cabecea mientras pica.
func play_bite() -> void:
	if _busy and _has(PescaAnim.PICADA):
		_play_loop(PescaAnim.PICADA, 0.08)


## Vuelve a sostener quieto (la picada terminó sin tirar).
func play_wait() -> void:
	if _busy and _has(PescaAnim.ESPERA):
		_play_loop(PescaAnim.ESPERA, 0.15)


## Recoge el sedal: clava (si `strike`) y gira el carrete hasta stop_reel().
func play_reel(strike: bool) -> void:
	var id := _begin_action()
	show_rod(true)
	if not _has(PescaAnim.RECOGER):
		return
	_anim.speed_scale = 1.0
	if strike:
		_anim.play(PescaAnim.TIRON, 0.05)
		await get_tree().create_timer(PescaAnim.LARGO_TIRON).timeout
		if id != _sequence:
			return
	_play_loop(PescaAnim.RECOGER, 0.12)


## Baja y guarda la caña; luego festeja o vuelve a la pose quieta.
func play_recover(cheer: bool) -> void:
	var id := _begin_action()
	if _has(PescaAnim.GUARDAR):
		_anim.speed_scale = 1.0
		_anim.play(PescaAnim.GUARDAR, 0.12)
		await get_tree().create_timer(PescaAnim.LARGO_GUARDAR).timeout
		if id != _sequence:
			return
	show_rod(false)
	if cheer:
		play_cheer(id)
	else:
		play_idle()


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


## Vuelve a la pose quieta.
func play_idle() -> void:
	_sequence += 1
	_busy = false
	_set_idle_pose()


func _begin_action() -> int:
	_sequence += 1
	_busy = true
	return _sequence


func _play_loop(anim_name: StringName, blend: float) -> void:
	_anim.speed_scale = 1.0
	_anim.play(anim_name, blend)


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
	# Biblioteca propia: la del .glb es un recurso compartido entre recargas.
	var original := _anim.get_animation_library(&"")
	var library := AnimationLibrary.new()
	for n in names:
		library.add_animation(n, original.get_animation(n).duplicate())
	_anim.remove_animation_library(&"")
	_anim.add_animation_library(&"", library)
	_walk_name = names[0]
	_anim.get_animation(_walk_name).loop_mode = Animation.LOOP_LINEAR
	_run_name = _walk_name
	for anim in _copy_animations(run_animation_source):
		library.add_animation(&"correr", anim)
		_run_name = &"correr"
		break
	for anim in _copy_animations(actions_animation_source):
		library.add_animation(StringName(anim.resource_name), anim)
	if _has(IDLE):
		_anim.get_animation(IDLE).loop_mode = Animation.LOOP_LINEAR
	if _has(CHEER):
		_anim.get_animation(CHEER).loop_mode = Animation.LOOP_NONE
	_anim.get_animation(_run_name).loop_mode = Animation.LOOP_LINEAR
	var skeletons := visual.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty() or not _has(IDLE):
		return
	_skeleton = skeletons[0]
	PescaAnim.crear(_anim, _skeleton, PosesHuesos.instantanea(_anim, _skeleton, IDLE, 0.0))
	var rod := PescaAnim.montar_cana(_skeleton)
	_hand_rod = rod[0]
	_hand_tip = rod[1]
	rod_pivot.visible = false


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
			if _busy:
				show_rod(false)
			_sequence += 1
			_busy = false
			_anim.speed_scale = run_animation_speed
			_anim.play(_run_name, 0.15)
	elif _moving and not _busy:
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
