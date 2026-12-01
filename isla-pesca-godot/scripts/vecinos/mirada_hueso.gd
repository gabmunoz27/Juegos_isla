class_name MiradaHueso
extends SkeletonModifier3D
## Gira la cabeza de un personaje con esqueleto hacia un punto o un nodo,
## encima de la animación que esté sonando. Se mezcla con suavidad y limita
## el ángulo para que el cuello no se tuerza.

var objetivo: Node3D
var punto: Vector3 = Vector3.ZERO
var peso: float = 0.0
var peso_deseado: float = 0.0
var max_angulo: float = deg_to_rad(70.0)
var velocidad_mezcla: float = 2.5

var _hueso: int = -1
var _cuello: int = -1
var _adelante_local: Vector3 = Vector3.FORWARD


func configurar(sk: Skeleton3D) -> void:
	_hueso = sk.find_bone("Head")
	_cuello = sk.find_bone("neck")
	if _hueso < 0:
		return
	# El esqueleto de Meshy no está girado respecto al modelo: +Z es "delante".
	var rest := sk.get_bone_global_rest(_hueso)
	_adelante_local = (rest.basis.inverse() * Vector3(0, 0, 1)).normalized()


## Mira a un nodo (o a un punto si `nodo` es null).
func mirar(nodo: Node3D, a_punto: Vector3 = Vector3.ZERO, intensidad: float = 1.0) -> void:
	objetivo = nodo
	punto = a_punto
	peso_deseado = intensidad


func soltar() -> void:
	peso_deseado = 0.0


func _process_modification_with_delta(delta: float) -> void:
	peso = move_toward(peso, peso_deseado, delta * velocidad_mezcla)
	if peso <= 0.001 or _hueso < 0:
		return
	var sk := get_skeleton()
	var destino := punto
	if is_instance_valid(objetivo):
		destino = objetivo.global_position
	elif objetivo != null:
		objetivo = null
		peso_deseado = 0.0
	var gp := sk.get_bone_global_pose(_hueso)
	var local_destino := sk.global_transform.affine_inverse() * destino
	var deseada := local_destino - gp.origin
	if deseada.length_squared() < 1e-6:
		return
	deseada = deseada.normalized()
	var actual := (gp.basis * _adelante_local).normalized()
	var q := Quaternion(actual, deseada)
	var angulo := q.get_angle()
	var f := peso * minf(1.0, max_angulo / maxf(angulo, 0.001))
	# Reparte el giro: un tercio en el cuello y el resto en la cabeza.
	if _cuello >= 0:
		var q_cuello := Quaternion.IDENTITY.slerp(q, f * 0.35)
		var cp := sk.get_bone_global_pose(_cuello)
		cp.basis = Basis(q_cuello) * cp.basis
		sk.set_bone_global_pose(_cuello, cp)
		gp = sk.get_bone_global_pose(_hueso)
		actual = (gp.basis * _adelante_local).normalized()
		q = Quaternion(actual, deseada)
		f = peso * minf(1.0, max_angulo * 0.7 / maxf(q.get_angle(), 0.001))
	gp.basis = Basis(Quaternion.IDENTITY.slerp(q, f)) * gp.basis
	sk.set_bone_global_pose(_hueso, gp)
