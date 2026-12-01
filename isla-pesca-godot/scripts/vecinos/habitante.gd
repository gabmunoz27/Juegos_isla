class_name Habitante
extends AnimatableBody3D
## Base de todos los habitantes del puerto (personas, perro y gaviotas).
## Las rutinas se escriben como corrutinas que esperan al propio reloj del
## nodo (`_tick`): si la escena se recarga y el nodo desaparece, la rutina
## se detiene sin dejar nada a medias.

signal _tick(delta: float)

## Coordinador del puerto (lo asigna Rutinas al arrancar).
var rutinas: Rutinas
var tiempo: float = 0.0


func _ready() -> void:
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 0


func _physics_process(delta: float) -> void:
	tiempo += delta
	_tick.emit(delta)


func esperar(segundos: float) -> void:
	var left := segundos
	while left > 0.0:
		left -= await _tick


## Espera a que `cond` sea verdadera. Devuelve false si se agotó el tiempo.
func esperar_hasta(cond: Callable, max_segundos: float = 1e9) -> bool:
	var t := 0.0
	while not cond.call():
		t += await _tick
		if t >= max_segundos:
			return false
	return true


func plano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func distancia_plana(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func azar(a: float, b: float) -> float:
	return randf_range(a, b)
