class_name Pelota
extends Node3D
## La única pelota del juego del niño y el perro.
## Estados: en el suelo, en una mano o en el hocico (sigue a un punto),
## o en vuelo (arco, rebote corto y queda quieta).

signal aterrizo(posicion: Vector3)

enum Estado { SUELO, SOSTENIDA, VUELO }

@export var radio: float = 0.13

var estado: Estado = Estado.SUELO
var portador: Node = null
var _seguir: Callable
var _vuelo_t: float = 0.0
var _tramos: Array = []  # [desde, hasta, altura, duración]
var _giro: Vector3 = Vector3.ZERO


## La pelota sigue a `seguir()` (mano del niño u hocico del perro).
func sostener(quien: Node, seguir: Callable) -> void:
	estado = Estado.SOSTENIDA
	portador = quien
	_seguir = seguir


## Queda en el suelo en `pos` (pos es el punto del suelo).
func dejar_en(pos: Vector3) -> void:
	estado = Estado.SUELO
	portador = null
	global_position = pos + Vector3.UP * radio


## Lanza desde su posición actual hasta `destino` (punto del suelo).
func lanzar(destino: Vector3, altura: float = 0.9, duracion: float = 0.85) -> void:
	estado = Estado.VUELO
	portador = null
	var desde := global_position
	var hasta := destino + Vector3.UP * radio
	var dir := Vector3(hasta.x - desde.x, 0, hasta.z - desde.z).normalized()
	var rebote := hasta + dir * 0.45
	var rodar := rebote + dir * 0.25
	_tramos = [[desde, hasta, altura, duracion], [hasta, rebote, 0.18, 0.3], [rebote, rodar, 0.0, 0.35]]
	_vuelo_t = 0.0
	_giro = dir.cross(Vector3.UP) * -9.0


func _process(delta: float) -> void:
	match estado:
		Estado.SOSTENIDA:
			if _seguir.is_valid():
				global_position = _seguir.call()
		Estado.VUELO:
			_vuelo_t += delta
			var t := _vuelo_t
			for tramo in _tramos:
				var dur: float = tramo[3]
				if t <= dur:
					var k := t / dur
					var a: Vector3 = tramo[0]
					var b: Vector3 = tramo[1]
					var p := a.lerp(b, k if tramo[2] > 0.0 else 1.0 - pow(1.0 - k, 2.0))
					p.y += sin(k * PI) * float(tramo[2])
					global_position = p
					rotate(_giro.normalized() if _giro.length() > 0 else Vector3.RIGHT, _giro.length() * delta * (1.0 - k * 0.5))
					return
				t -= dur
			var final: Vector3 = _tramos[-1][1]
			global_position = final
			estado = Estado.SUELO
			aterrizo.emit(final - Vector3.UP * radio)


func suelo() -> Vector3:
	return global_position - Vector3.UP * radio
