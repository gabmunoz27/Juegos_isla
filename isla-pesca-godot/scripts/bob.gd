extends Node3D
## Balanceo suave para lo que flota en el agua.

@export var height: float = 0.06
@export var tilt_degrees: float = 3.0
@export var speed: float = 1.2
## Nodo que se balancea. Vacío = este mismo nodo. Usa "Visual" para que la
## colisión y los puntos de interacción se queden quietos.
@export var target_path: NodePath

var _node: Node3D

var _base_position: Vector3
var _base_rotation: Vector3
var _phase: float


func _ready() -> void:
	_node = get_node_or_null(target_path) as Node3D if not target_path.is_empty() else self
	if _node == null:
		_node = self
	_base_position = _node.position
	_base_rotation = _node.rotation
	_phase = randf() * TAU


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0 * speed + _phase
	_node.position.y = _base_position.y + sin(t) * height
	_node.rotation.x = _base_rotation.x + deg_to_rad(sin(t * 0.8) * tilt_degrees)
	_node.rotation.z = _base_rotation.z + deg_to_rad(cos(t * 0.7) * tilt_degrees)
