class_name PosesHuesos
## Crea animaciones de huesos en Godot para los gestos que la biblioteca de
## Meshy no tiene (aplaudir, sostener la pelota, lanzar por abajo).
## Parte de una pose de Meshy y orienta los huesos de los brazos hacia
## direcciones dadas en el espacio del modelo (+Z delante, +X a la izquierda
## del personaje, +Y arriba).


## Lee la pose de todos los huesos en el instante `t` de `anim`.
static func instantanea(ap: AnimationPlayer, sk: Skeleton3D, anim: StringName, t: float) -> Dictionary:
	ap.play(anim)
	ap.seek(t, true)
	var pose := {}
	for i in sk.get_bone_count():
		pose[i] = [sk.get_bone_pose_position(i), sk.get_bone_pose_rotation(i)]
	ap.stop()
	return pose


static func copiar(pose: Dictionary) -> Dictionary:
	var out := {}
	for i in pose:
		out[i] = [pose[i][0], pose[i][1]]
	return out


static func _global(sk: Skeleton3D, pose: Dictionary, i: int) -> Transform3D:
	var t := Transform3D(Basis(pose[i][1] as Quaternion), pose[i][0] as Vector3)
	var p := sk.get_bone_parent(i)
	return t if p < 0 else _global(sk, pose, p) * t


## Gira `hueso` para que su segmento hacia `hijo` apunte en `dir`.
static func apuntar(sk: Skeleton3D, pose: Dictionary, hueso: String, hijo: String, dir: Vector3) -> void:
	var i := sk.find_bone(hueso)
	var c := sk.find_bone(hijo)
	if i < 0 or c < 0:
		return
	var g := _global(sk, pose, i)
	var actual := (g.basis * (pose[c][0] as Vector3)).normalized()
	var q := Quaternion(actual, dir.normalized())
	var nueva := Basis(q) * g.basis
	var p := sk.get_bone_parent(i)
	var padre := Basis() if p < 0 else _global(sk, pose, p).basis
	pose[i][1] = (padre.inverse() * nueva).get_rotation_quaternion()


## Brazo completo: brazo y antebrazo. `lado` es "Left" o "Right".
static func brazo(sk: Skeleton3D, pose: Dictionary, lado: String, dir_brazo: Vector3, dir_antebrazo: Vector3) -> void:
	apuntar(sk, pose, lado + "Arm", lado + "ForeArm", dir_brazo)
	apuntar(sk, pose, lado + "ForeArm", lado + "Hand", dir_antebrazo)


## Construye una animación: los huesos de `huesos` siguen las `claves`
## ([tiempo, pose]); el resto queda fijo en la pose de la primera clave.
static func crear(ap: AnimationPlayer, sk: Skeleton3D, claves: Array, huesos: PackedStringArray, largo: float, bucle: bool) -> Animation:
	var anim := Animation.new()
	anim.length = largo
	anim.loop_mode = Animation.LOOP_LINEAR if bucle else Animation.LOOP_NONE
	var skel_path := String(ap.get_node(ap.root_node).get_path_to(sk))
	var base: Dictionary = claves[0][1]
	for i in sk.get_bone_count():
		var nombre := sk.get_bone_name(i)
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, NodePath(skel_path + ":" + nombre))
		if nombre in huesos:
			for k in claves:
				anim.rotation_track_insert_key(tr, k[0], (k[1] as Dictionary)[i][1])
		else:
			anim.rotation_track_insert_key(tr, 0.0, base[i][1])
		if nombre == "Hips":
			var tp := anim.add_track(Animation.TYPE_POSITION_3D)
			anim.track_set_path(tp, NodePath(skel_path + ":" + nombre))
			anim.position_track_insert_key(tp, 0.0, base[i][0])
	return anim
