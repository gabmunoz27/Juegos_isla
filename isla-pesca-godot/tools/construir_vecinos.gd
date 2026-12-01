extends SceneTree
## Construye scenes/pueblo/vecinos.tscn: vecinos, banca, postes nuevos,
## pelota y los marcadores de rutas y perchas, apoyados sobre la geometría
## real del pueblo (cada marcador se proyecta hacia abajo con un rayo).
##
## Uso (desde la carpeta del proyecto, después de construir_pueblo.gd):
##   Godot --headless --path . --script res://tools/construir_vecinos.gd
## Vuelve a escribir scenes/pueblo/vecinos.tscn.

const OUT := "res://scenes/pueblo/vecinos.tscn"
const V := "res://models/vecinos/"
const PLAZA_Y := 0.8

## Altura de la cadera del abuelo sentado (Chair_Sit_Idle_M, modelo a escala 1).
const CADERA_SENTADO := 0.445
const ESCALA_ABUELO := 0.9
## Grosor aproximado entre la cadera y el asiento.
const GROSOR_ASIENTO := 0.075

## Rutas: [nombre, x, z, giro en grados (0 = mira a +Z, hacia el mar)].
const RUTAS := {
	"Abuelo": [
		["Puerta", -3.6, -0.7, 0.0], ["Plaza", -3.6, 0.85, 0.0], ["Borde", -7.2, 0.25, 0.0],
		["Giro", -9.25, -0.25, 0.0], ["Aproximacion", -9.45, -1.35, 0.0],
		["Pelvis", -9.45, -1.86, 0.0], ["Mar", -9.0, 6.0, 0.0],
	],
	"Frutera": [
		["Mostrador", 8.0, -3.6, 0.0], ["Cajas", 9.95, -3.35, -90.0], ["Centro", 8.7, -3.65, 10.0],
		["Plaza", 4.0, 0.5, 0.0],
		# Saludo fuera del puesto, junto a su esquina delantera izquierda: de cara
		# a la cámara jugable, por encima del jugador en pantalla cuando éste está
		# en SellSpot, y sin tapar la fruta del mostrador.
		["SalidaIzq", 6.2, -3.6, -90.0], ["Saludo", 6.2, -2.45, 65.0],
	],
	"Nino": [
		["Mesita", 4.75, -0.55, 0.0], ["Pelota", 4.4, -0.2, 0.0], ["Despejado", 4.6, 0.6, 0.0],
		["Juego", 4.6, 1.1, 215.0], ["Lanzamiento", 3.4, -0.6, 0.0],
	],
	"Perro": [
		["Reposo", -10.85, -0.9, 30.0], ["Paso1", -8.9, 0.35, 0.0], ["Paso2", -6.0, 0.55, 0.0],
		["Paso3", -3.0, 1.05, 0.0],
	],
	"Pescador": [
		["Lancha", 8.0, 3.0, 0.0], ["LanchaMira", 8.2, 5.6, 0.0], ["Paseo", 11.6, 1.2, 0.0],
		["Cajas", 14.05, -0.55, 180.0], ["Embarcadero", 16.2, -0.1, 0.0],
		["Puesto", 18.65, 2.0, 49.6], ["Agua", 20.6, 6.4, 0.0],
	],
}

## Perchas de gaviota: [nombre, x, z, giro]. Las dos últimas son postes nuevos.
const PERCHAS := [
	["PosteMalecon", 5.6, 3.1, 160.0], ["PosteMercado", 9.6, 2.2, 200.0],
	["PosteRampa", 13.0, 0.4, 210.0], ["PostePaseo", -5.6, 2.6, 170.0],
	["PosteFarol", -9.4, 1.4, 150.0], ["PosteMuelle", 2.3, 15.65, 200.0],
	["PosteEmbarcadero", 16.24, 0.87, 230.0],
]
const POSTES_NUEVOS := ["PosteMuelle", "PosteEmbarcadero"]

var _root: Node3D
var _space: PhysicsDirectSpaceState3D


func _initialize() -> void:
	_build.call_deferred()


func _own(n: Node, parent: Node) -> Node:
	parent.add_child(n)
	n.owner = _root
	return n


func _suelo(x: float, z: float, por_defecto: float = PLAZA_Y) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 12.0, z), Vector3(x, -4.0, z))
	var h := _space.intersect_ray(q)
	return (h.position as Vector3).y if h else por_defecto


func _build() -> void:
	var pueblo: Node3D = load("res://scenes/pueblo.tscn").instantiate()
	var viejo := pueblo.get_node_or_null("Vecinos")
	if viejo:
		pueblo.remove_child(viejo)
		viejo.free()
	root.add_child(pueblo)
	for i in 3:
		await physics_frame
	_space = pueblo.get_world_3d().direct_space_state

	_root = Node3D.new()
	_root.name = "Vecinos"
	_root.set_script(load("res://scripts/vecinos/rutinas.gd"))

	# --- Mobiliario: banca, postes nuevos y cajas del embarcadero ---
	var mob := _own(Node3D.new(), _root) as Node3D
	mob.name = "Mobiliario"
	var banca := _crear_banca(mob)
	var poste: PackedScene = load("res://scenes/pueblo/props/poste_amarre.tscn")
	for p in PERCHAS:
		if p[0] in POSTES_NUEVOS:
			var n: Node3D = poste.instantiate()
			n.name = p[0]
			n.position = Vector3(p[1], _suelo(p[1], p[2]) + 0.01, p[2])
			_own(n, mob)
	var cajas: Node3D = load("res://scenes/pueblo/props/cajas.tscn").instantiate()
	cajas.name = "CajasEmbarcadero"
	cajas.position = Vector3(14.1, _suelo(14.1, -1.45), -1.45)
	cajas.rotation_degrees.y = 15.0
	_own(cajas, mob)

	# --- Marcadores de rutas (sobre el suelo real) ---
	var rutas := _own(Node3D.new(), _root) as Node3D
	rutas.name = "Rutas"
	for quien in RUTAS:
		var g := _own(Node3D.new(), rutas) as Node3D
		g.name = quien
		for m in RUTAS[quien]:
			var mk := Marker3D.new()
			mk.name = m[0]
			mk.gizmo_extents = 0.35
			var y := _suelo(m[1], m[2])
			if m[0] in ["Mar", "LanchaMira", "Agua"]:
				y = 0.0
			elif quien == "Frutera":
				y = PLAZA_Y  # dentro del puesto (el rayo daría en el toldo)
			mk.position = Vector3(m[1], y, m[2])
			mk.rotation_degrees.y = m[3]
			_own(mk, g)
	# La pelvis del abuelo va sobre el asiento de la banca.
	var pelvis := rutas.get_node("Abuelo/Pelvis") as Marker3D
	pelvis.position.y = banca.get_meta("asiento") + GROSOR_ASIENTO
	(rutas.get_node("Frutera/Plaza") as Marker3D).position.y = PLAZA_Y + 1.3

	# --- Perchas: Marker3D en la cara superior de cada poste ---
	var perchas := _own(Node3D.new(), _root) as Node3D
	perchas.name = "Perchas"
	for p in PERCHAS:
		var mk := Marker3D.new()
		mk.name = p[0]
		mk.gizmo_extents = 0.25
		var y := _suelo(p[1], p[2])
		if p[0] in POSTES_NUEVOS:
			y = _suelo(p[1], p[2]) + 0.01 + 0.6
		mk.position = Vector3(p[1], y, p[2])
		mk.rotation_degrees.y = p[3]
		_own(mk, perchas)

	# --- Vecinos ---
	_humano("Abuelo", "abuelo", "res://scripts/vecinos/abuelo.gd", "Abuelo/Puerta", ESCALA_ABUELO, 0.6, null)
	_humano("Frutera", "frutera", "res://scripts/vecinos/frutera.gd", "Frutera/Mostrador", 0.95, 0.85, null)
	_humano("Nino", "nino", "res://scripts/vecinos/nino.gd", "Nino/Mesita", 0.87, 1.0, load(V + "nino_correr.glb"))
	_humano("Pescador", "pescador_npc", "res://scripts/vecinos/pescador_vecino.gd", "Pescador/Lancha", 0.89, 1.0, null)
	var perro := _animal("Perro", "perro", "res://scripts/vecinos/perro.gd", rutas.get_node("Perro/Reposo").position, 30.0, 0.63, 0.4758)
	perro.rotation_degrees.y = 30.0
	var g1 := _animal("GaviotaA", "gaviota", "res://scripts/vecinos/gaviota.gd", Vector3.ZERO, -14.0, 0.9, 0.258)
	g1.set("percha_inicial", "PosteMalecon")
	g1.set("ruta", PackedStringArray(["PosteMalecon", "PosteEmbarcadero", "PosteRampa", "PosteMalecon", "PosteMuelle"]))
	g1.set("arco_lateral", 5.0)
	g1.position = (perchas.get_node("PosteMalecon") as Node3D).position
	var g2 := _animal("GaviotaB", "gaviota", "res://scripts/vecinos/gaviota.gd", Vector3.ZERO, -14.0, 0.9, 0.258)
	g2.set("percha_inicial", "PosteMuelle")
	g2.set("ruta", PackedStringArray(["PosteMuelle", "PostePaseo", "PosteFarol", "PosteMuelle", "PosteMercado"]))
	g2.set("retraso_inicial", 9.0)
	g2.set("arco_lateral", 1.5)
	g2.position = (perchas.get_node("PosteMuelle") as Node3D).position

	# --- Pelota (una sola) ---
	var pelota := Node3D.new()
	pelota.name = "Pelota"
	pelota.set_script(load("res://scripts/vecinos/pelota.gd"))
	var pv: Node3D = load(V + "pelota.glb").instantiate()
	pv.name = "Visual"
	pv.scale = Vector3.ONE * 0.27
	_own(pelota, _root)
	pelota.position = (rutas.get_node("Nino/Pelota") as Node3D).position + Vector3.UP * 0.13
	_own(pv, pelota)

	var packed := PackedScene.new()
	var err := packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("vecinos guardados: ", OUT, " (", err, ")  asiento=", banca.get_meta("asiento"))
	quit()


func _humano(nombre: String, archivo: String, script: String, inicio: String, escala: float, vel: float, carrera: PackedScene) -> void:
	var body := AnimatableBody3D.new()
	body.name = nombre
	body.set_script(load(script))
	var mk: Node3D = _root.get_node("Rutas/" + inicio)
	body.position = mk.position
	body.rotation.y = mk.rotation.y
	_own(body, _root)
	body.set("acciones", load(V + archivo + "_acciones.glb"))
	body.set("escala_modelo", escala)
	body.set("velocidad", vel)
	if carrera:
		body.set("carrera", carrera)
	var vis: Node3D = load(V + archivo + "_caminar.glb").instantiate()
	vis.name = "Visual"
	vis.scale = Vector3.ONE * escala
	_own(vis, body)


func _animal(nombre: String, archivo: String, script: String, pos: Vector3, giro_glb: float, escala: float, pies: float) -> Node3D:
	var body := AnimatableBody3D.new()
	body.name = nombre
	body.set_script(load(script))
	body.position = pos
	_own(body, _root)
	var vis: Node3D = load(V + archivo + ".glb").instantiate()
	vis.name = "Visual"
	vis.scale = Vector3.ONE * escala
	vis.rotation_degrees.y = giro_glb
	vis.position.y = pies * escala
	_own(vis, body)
	return body


## Banca contra la fachada de la casa ocre, mirando al mar. Se escala en
## altura para que el asiento quede donde se apoya el abuelo sentado.
func _crear_banca(parent: Node3D) -> StaticBody3D:
	var glb: PackedScene = load(V + "banca.glb")
	var probe: Node3D = glb.instantiate()
	var mi: MeshInstance3D = probe.find_children("*", "MeshInstance3D", true, false)[0]
	var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var min_y := 1e9
	var asiento := -1e9
	var min_z := 1e9
	var max_z := -1e9
	for p in verts:
		min_y = minf(min_y, p.y)
		min_z = minf(min_z, p.z)
		max_z = maxf(max_z, p.z)
	for p in verts:
		if p.z > (min_z + max_z) * 0.5 + 0.03 and absf(p.x) < 0.3:
			asiento = maxf(asiento, p.y)
	probe.free()
	var alto_asiento := CADERA_SENTADO * ESCALA_ABUELO - GROSOR_ASIENTO
	var sy := alto_asiento / (asiento - min_y)
	var sx := 1.3
	var sz := 1.15
	var suelo := _suelo(-9.45, -1.95)
	var banca := StaticBody3D.new()
	banca.name = "Banca"
	# El respaldo queda contra la fachada (z = -2,23).
	var fondo := (max_z - min_z) * sz
	banca.position = Vector3(-9.45, suelo, -2.2 + fondo * 0.5)
	_own(banca, parent)
	var vis: Node3D = glb.instantiate()
	vis.name = "Visual"
	vis.scale = Vector3(sx, sy, sz)
	vis.position.y = -min_y * sy
	_own(vis, banca)
	var cs := CollisionShape3D.new()
	cs.name = "Collision"
	var caja := BoxShape3D.new()
	var alto_total := 0.75 * sy
	caja.size = Vector3(1.0 * sx * 0.95, alto_total, fondo * 0.9)
	cs.shape = caja
	cs.position.y = alto_total * 0.5
	_own(cs, banca)
	banca.set_meta("asiento", suelo + alto_asiento)
	return banca
