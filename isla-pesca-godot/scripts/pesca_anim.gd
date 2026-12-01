class_name PescaAnim
## Animaciones de pesca creadas en Godot para los esqueletos de Meshy (el
## protagonista y el pescador del puerto comparten nombres de huesos).
##
## La caña va dentro de la mano derecha (BoneAttachment3D) y cada pose fija
## hacia dónde apunta, girando la muñeca. Direcciones en el espacio del
## modelo: +Z delante, +X a la izquierda del personaje, +Y arriba.
##
## Animaciones que añade:
##   pesca_lance    preparación atrás + golpe hacia el agua (sale la boya en SUELTA)
##   pesca_espera   sostiene la caña al frente (bucle con respiración)
##   pesca_picada   la punta cabecea mientras pica (bucle corto)
##   pesca_tiron    clava: la caña sube de golpe
##   pesca_recoger  recogida continua: caña alta y la mano izquierda girando el carrete (bucle)
##   pesca_guardar  baja la caña hasta la pose quieta

const LANCE := &"pesca_lance"
const ESPERA := &"pesca_espera"
const PICADA := &"pesca_picada"
const TIRON := &"pesca_tiron"
const RECOGER := &"pesca_recoger"
const GUARDAR := &"pesca_guardar"

## Momento de pesca_lance en que la boya sale de la punta (la caña pasa
## hacia delante, a unos 45°).
const SUELTA := 0.74
const LARGO_LANCE := 1.25
const LARGO_TIRON := 0.3
const LARGO_GUARDAR := 0.45

## Distancia de la empuñadura (donde está la mano) al extremo inferior.
const AGARRE := 0.32
const LARGO_CANA := 1.4

const HUESOS := ["RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand"]

## Dirección de la caña en la pose de espera (sirve para calibrar el agarre).
const DIR_ESPERA := Vector3(-0.06, 0.42, 0.9)


## Crea las animaciones de pesca en la biblioteca "" de `ap`.
static func crear(ap: AnimationPlayer, sk: Skeleton3D, pose_base: Dictionary) -> void:
	var lib := ap.get_animation_library(&"")
	var mano := sk.find_bone("RightHand")
	# Dirección de la caña en el espacio local de la mano, medida en la pose de espera.
	var espera := _pose(sk, pose_base, Vector3(-0.28, -0.72, 0.62), Vector3(-0.08, 0.12, 1.0),
			Vector3(0.22, -0.78, 0.55), Vector3(-0.42, 0.1, 0.9))
	var u := (_global(sk, espera, mano).basis.inverse() * DIR_ESPERA).normalized()
	sk.set_meta(&"pesca_dir_mano", u)
	_cana(sk, espera, u, DIR_ESPERA)

	var respira := PosesHuesos.copiar(espera)
	_cana(sk, respira, u, Vector3(-0.06, 0.47, 0.88))

	# Preparación: la mano sube junto al hombro y la caña queda atrás, alta.
	var atras := _pose(sk, pose_base, Vector3(-0.55, 0.5, 0.15), Vector3(-0.15, 0.95, -0.05),
			Vector3(0.25, -0.7, 0.5), Vector3(-0.3, 0.35, 0.9))
	_cana(sk, atras, u, Vector3(-0.08, 0.6, -0.8))
	var carga := PosesHuesos.copiar(atras)
	_cana(sk, carga, u, Vector3(-0.08, 0.42, -0.9))
	# Golpe: brazo al frente y la caña hacia el agua.
	var paso := _pose(sk, pose_base, Vector3(-0.35, 0.35, 0.85), Vector3(-0.1, 0.55, 0.85),
			Vector3(0.25, -0.65, 0.6), Vector3(-0.35, 0.2, 0.9))
	_cana(sk, paso, u, Vector3(-0.06, 0.75, 0.65))
	var golpe := _pose(sk, pose_base, Vector3(-0.2, -0.25, 0.95), Vector3(-0.05, -0.05, 1.0),
			Vector3(0.22, -0.7, 0.6), Vector3(-0.4, 0.0, 0.9))
	_cana(sk, golpe, u, Vector3(-0.05, 0.12, 1.0))

	var huesos := PackedStringArray(HUESOS)
	lib.add_animation(LANCE, PosesHuesos.crear(ap, sk, [[0.0, espera], [0.42, atras], [0.6, carga],
			[SUELTA, paso], [0.86, golpe], [LARGO_LANCE, espera]], huesos, LARGO_LANCE, false))
	lib.add_animation(ESPERA, PosesHuesos.crear(ap, sk, [[0.0, espera], [1.3, respira], [2.6, espera]],
			huesos, 2.6, true))

	var cabecea := PosesHuesos.copiar(espera)
	_cana(sk, cabecea, u, Vector3(-0.06, 0.2, 0.98))
	lib.add_animation(PICADA, PosesHuesos.crear(ap, sk, [[0.0, espera], [0.12, cabecea], [0.3, espera]],
			huesos, 0.3, true))

	# Clava y recoge: caña alta, la izquierda gira el carrete junto a la derecha.
	var alto := _pose(sk, pose_base, Vector3(-0.3, -0.45, 0.85), Vector3(-0.05, 0.55, 0.85),
			Vector3(0.25, -0.7, 0.55), Vector3(-0.45, 0.35, 0.85))
	_cana(sk, alto, u, Vector3(-0.08, 0.88, 0.45))
	lib.add_animation(TIRON, PosesHuesos.crear(ap, sk, [[0.0, espera], [LARGO_TIRON, alto]],
			huesos, LARGO_TIRON, false))
	var giro: Array = []
	for i in 4:
		var a := TAU * i / 4.0
		var p := PosesHuesos.copiar(alto)
		_cana(sk, p, u, Vector3(-0.08, 0.72, 0.68))
		PosesHuesos.brazo(sk, p, "Left", Vector3(0.22, -0.7, 0.55) + Vector3(0.0, sin(a), cos(a)) * 0.12,
				Vector3(-0.5, 0.25, 0.85) + Vector3(0.0, sin(a), cos(a)) * 0.35)
		giro.append([i * 0.14, p])
	giro.append([0.56, giro[0][1]])
	lib.add_animation(RECOGER, PosesHuesos.crear(ap, sk, giro, huesos, 0.56, true))
	lib.add_animation(GUARDAR, PosesHuesos.crear(ap, sk, [[0.0, giro[0][1]], [LARGO_GUARDAR, pose_base]],
			huesos, LARGO_GUARDAR, false))


## Pone la caña en la mano derecha. Devuelve [nodo de la caña, punta].
## Llamar después de crear(): usa la dirección calibrada del agarre.
static func montar_cana(sk: Skeleton3D) -> Array:
	var adj := BoneAttachment3D.new()
	adj.name = "ManoCana"
	adj.bone_name = "RightHand"
	sk.add_child(adj)
	var u: Vector3 = sk.get_meta(&"pesca_dir_mano", Vector3.UP)
	# El esqueleto de Meshy trabaja en centímetros: se compensa la escala.
	var escala := 1.0 / sk.global_transform.basis.get_scale().x if sk.is_inside_tree() else 1.0
	var cana := Aparejo.hacer_cana()
	var base := Basis(Quaternion(Vector3.UP, u))
	cana.transform = Transform3D(base.scaled(Vector3.ONE * escala),
			u * (LARGO_CANA * 0.5 - AGARRE) * escala)
	adj.add_child(cana)
	var punta := Marker3D.new()
	punta.name = "Punta"
	cana.add_child(punta)
	punta.position = Vector3(0, LARGO_CANA * 0.5, 0)
	adj.visible = false
	return [adj, punta]


static func _pose(sk: Skeleton3D, base: Dictionary, der_brazo: Vector3, der_ante: Vector3,
		izq_brazo: Vector3, izq_ante: Vector3) -> Dictionary:
	var p := PosesHuesos.copiar(base)
	PosesHuesos.brazo(sk, p, "Right", der_brazo, der_ante)
	PosesHuesos.brazo(sk, p, "Left", izq_brazo, izq_ante)
	return p


## Gira la mano derecha para que la caña (dirección `u` en la mano) apunte a `dir`.
static func _cana(sk: Skeleton3D, pose: Dictionary, u: Vector3, dir: Vector3) -> void:
	var i := sk.find_bone("RightHand")
	var g := _global(sk, pose, i)
	var actual := (g.basis * u).normalized()
	var nueva := Basis(Quaternion(actual, dir.normalized())) * g.basis
	var padre := _global(sk, pose, sk.get_bone_parent(i)).basis
	pose[i][1] = (padre.inverse() * nueva).get_rotation_quaternion()


static func _global(sk: Skeleton3D, pose: Dictionary, i: int) -> Transform3D:
	var t := Transform3D(Basis(pose[i][1] as Quaternion), pose[i][0] as Vector3)
	var p := sk.get_bone_parent(i)
	return t if p < 0 else _global(sk, pose, p) * t


## Posición de la punta con la pose de este fotograma (el BoneAttachment3D
## se actualiza al final del fotograma y va uno por detrás).
static func punta_global(sk: Skeleton3D, punta: Marker3D) -> Vector3:
	var cana := punta.get_parent() as Node3D
	var adj := cana.get_parent() as BoneAttachment3D
	var mano := sk.global_transform * sk.get_bone_global_pose(adj.get_bone_idx())
	return mano * (cana.transform * punta.position)
