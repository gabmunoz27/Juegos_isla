extends SceneTree
## Generador del pueblo costero.
##
## Crea las escenas de piezas (scenes/pueblo/props), la máscara de la costa
## (textures/pueblo_mascara.png) y la escena jugable scenes/pueblo.tscn.
##
## Uso (desde la carpeta del proyecto):
##   Godot --headless --path . --script res://tools/construir_pueblo.gd
## ATENCIÓN: vuelve a escribir scenes/pueblo.tscn. Si ya la editaste a mano en
## Godot, guarda una copia antes de volver a ejecutarlo.

const PLAZA_Y := 0.8
const TERRACE_Y := 2.24
const WATER_Y := 0.0
const MASK_ORIGIN := Vector2(-55, -60)
const MASK_SIZE := Vector2(120, 120)
const MASK_RES := 512

# --- Contornos (x, z). El agua está hacia +z; la tierra sigue hacia -z y +x. ---

## Plaza baja: la costa (malecón) va de izquierda a derecha y cierra por detrás en z = -6.
const COAST := [
	Vector2(-14.5, -3.0), Vector2(-12.0, 0.5), Vector2(-8.5, 2.3), Vector2(-4.5, 3.4),
	Vector2(-0.5, 3.9), Vector2(3.5, 3.9), Vector2(7.5, 3.4), Vector2(11.0, 2.3),
	Vector2(14.0, 0.4), Vector2(17.4, -1.6), Vector2(19.6, -6.0),
]
## Ladera superior con los dos salientes rocosos.
const TERRACE := [
	Vector2(-34, -48), Vector2(-34, -3), Vector2(-30, 0.5), Vector2(-26, 3.5),
	Vector2(-21.5, 4.5), Vector2(-17.5, 2.5), Vector2(-15.8, -0.8), Vector2(-14.5, -3.0),
	Vector2(-13.0, -6.0), Vector2(21.5, -6.0), Vector2(22.5, -2.5),
	Vector2(24.5, 1.2), Vector2(28.0, 3.2), Vector2(32.0, 2.0), Vector2(34.5, -2.0),
	Vector2(38.0, -5.0), Vector2(52, -7), Vector2(52, -48),
]
## Colina del fondo (solo decorado, no transitable).
const HILL := [
	Vector2(-34, -24), Vector2(-20, -23), Vector2(-6, -25), Vector2(8, -24),
	Vector2(22, -23), Vector2(36, -22), Vector2(52, -23), Vector2(52, -48), Vector2(-34, -48),
]
## Terraza intermedia de bordes pétreos (decorado, detrás de la fila alta).
const MID_TERRACE_Y := 3.3
const MID := [
	Vector2(-34, -15.0), Vector2(-12, -14.6), Vector2(-2, -15.2), Vector2(9, -16.0),
	Vector2(20, -15.0), Vector2(34, -14.2), Vector2(52, -15.0), Vector2(52, -30), Vector2(-34, -30),
]
## Paseo delante de la fila alta de casas.
const FRONT_WALK := [
	Vector2(-12.8, -6.0), Vector2(1.4, -6.0), Vector2(1.3, -7.3), Vector2(-12.8, -7.6),
]
## Calle empedrada: descanso de la escalera → entrada de la capilla.
const STREET := [
	Vector2(1.3, -6.0), Vector2(4.7, -6.0), Vector2(4.9, -7.6), Vector2(8.6, -9.2),
	Vector2(8.6, -11.1), Vector2(1.6, -11.1), Vector2(1.3, -9.0),
]
## Sendas sobre la ladera (cinta de puntos x, z, y).
const TRAILS := [
	[Vector3(8.6, 3.31, -16.2), Vector3(11.5, 3.31, -19.5), Vector3(6.0, 3.31, -22.5), Vector3(7.5, 4.41, -25.5), Vector3(14.0, 4.41, -29.0), Vector3(6.0, 4.41, -34.0)],
	[Vector3(-10.5, 3.31, -15.2), Vector3(-13.0, 3.31, -19.0), Vector3(-7.0, 3.31, -22.0), Vector3(-9.0, 4.41, -26.0), Vector3(-18.0, 4.41, -30.0)],
]

# --- Piezas de Meshy: escena, modelo, escala, colisión, color provisional ---
# collision: ["box", tamaño relativo xz] | ["cyl", radio, alto] | ["none"]
const PROPS := {
	"casa_pescador": {"scale": 5.4, "collision": ["box", 0.9], "color": Color(0.93, 0.7, 0.42), "soften": 256},
	"casa_estrecha": {"scale": 7.2, "collision": ["box", 0.9], "color": Color(0.88, 0.5, 0.44), "soften": 256},
	"casa_plaza": {"scale": 6.9, "collision": ["box", 0.9], "color": Color(0.95, 0.72, 0.55), "soften": 256},
	"capilla": {"scale": 8.8, "collision": ["box", 0.85], "color": Color(0.97, 0.85, 0.6), "soften": 256},
	"roca_orilla": {"scale": 2.6, "collision": ["box", 0.8], "color": Color(0.75, 0.45, 0.5), "soften": 128},
	"penasco": {"scale": 7.0, "collision": ["box", 0.75], "color": Color(0.7, 0.45, 0.52), "soften": 128},
	"cipres": {"scale": 6.0, "collision": ["cyl", 0.35, 2.0], "color": Color(0.27, 0.48, 0.3), "soften": 128},
	"pino": {"scale": 6.5, "collision": ["cyl", 0.35, 2.5], "color": Color(0.7, 0.75, 0.3), "soften": 128},
	"puesto_mercado": {"scale": 3.4, "collision": ["box", 0.85], "color": Color(0.8, 0.38, 0.3), "soften": 256},
	"mesita_sombrilla": {"scale": 2.3, "collision": ["box", 0.45], "color": Color(0.95, 0.55, 0.2), "soften": 128},
	"arbusto_redondo": {"scale": 1.5, "collision": ["cyl", 0.55, 1.0], "color": Color(0.6, 0.62, 0.25), "soften": 128},
	"buganvilla": {"scale": 1.7, "collision": ["none"], "color": Color(0.6, 0.65, 0.3), "soften": 192},
	"macetero_planta": {"scale": 0.95, "collision": ["cyl", 0.3, 0.9], "color": Color(0.8, 0.42, 0.3), "soften": 128},
	"cajas": {"scale": 1.15, "collision": ["box", 0.9], "color": Color(0.7, 0.35, 0.25), "soften": 128},
	"bandera": {"scale": 2.7, "collision": ["cyl", 0.1, 2.7], "color": Color(0.9, 0.7, 0.75), "soften": 256},
	"poste_amarre": {"scale": 0.6, "collision": ["cyl", 0.27, 0.6], "color": Color(0.75, 0.38, 0.27), "soften": 128},
}

var _root: Node3D
var _props := {}
var _rock_spots: Array = []  # [Vector2 centro, radio] para la máscara


var _mask_img: Image


func _initialize() -> void:
	_build_prop_scenes()
	_build_mask()
	_build_scene()
	quit()


# =============================================================================
# Escenas de piezas
# =============================================================================

func _aabb(node: Node) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = _global_xform(mi) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _global_xform(node: Node3D) -> Transform3D:
	var t := node.transform
	var p := node.get_parent()
	while p is Node3D:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


func _build_prop_scenes() -> void:
	var slot_script: Script = load("res://scripts/model_slot.gd")
	for prop_name in PROPS:
		var cfg: Dictionary = PROPS[prop_name]
		var glb: PackedScene = load("res://models/pueblo/%s.glb" % prop_name)
		var probe: Node3D = glb.instantiate()
		var box := _aabb(probe)
		probe.free()
		var s: float = cfg.scale
		var size := box.size * s
		var center := box.get_center() * s

		var root := StaticBody3D.new()
		root.name = prop_name.to_pascal_case()
		var col: Array = cfg.collision
		if col[0] != "none":
			var shape_node := CollisionShape3D.new()
			shape_node.name = "Collision"
			if col[0] == "box":
				var shape := BoxShape3D.new()
				shape.size = Vector3(size.x * col[1], size.y, size.z * col[1])
				shape_node.shape = shape
				shape_node.position = Vector3(center.x, size.y * 0.5, center.z)
			else:
				var shape := CylinderShape3D.new()
				shape.radius = col[1]
				shape.height = col[2]
				shape_node.shape = shape
				shape_node.position = Vector3(0, col[2] * 0.5, 0)
			root.add_child(shape_node)
			shape_node.owner = root

		var visual := Node3D.new()
		visual.name = "Visual"
		visual.set_script(slot_script)
		root.add_child(visual)
		visual.owner = root
		visual.set("model", glb)
		visual.set("model_scale", s)
		visual.set("model_offset", Vector3(0, -box.position.y * s, 0))
		visual.set("soften_size", cfg.soften)

		# Forma provisional (se ve si se quita el modelo de Meshy).
		var placeholder := MeshInstance3D.new()
		placeholder.name = "Provisional"
		var mesh := BoxMesh.new()
		mesh.size = size
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cfg.color
		mat.roughness = 1.0
		mesh.material = mat
		placeholder.mesh = mesh
		placeholder.position = Vector3(center.x, size.y * 0.5, center.z)
		visual.add_child(placeholder)
		placeholder.owner = root

		_save(root, "res://scenes/pueblo/props/%s.tscn" % prop_name)
		_props[prop_name] = load("res://scenes/pueblo/props/%s.tscn" % prop_name)
		print("pieza %s: %.2f x %.2f x %.2f m" % [prop_name, size.x, size.y, size.z])


func _save(node: Node, path: String) -> void:
	var packed := PackedScene.new()
	var err := packed.pack(node)
	if err != OK:
		push_error("No se pudo empaquetar %s" % path)
	ResourceSaver.save(packed, path)
	node.free()


# =============================================================================
# Máscara de la costa (R bajos, G espuma, B rocas sumergidas)
# =============================================================================

## Siluetas pintadas en B, solo en aguas algo más hondas. Junto al saliente
## izquierdo y los embarcaderos hay piedras reales (SUBMERGED_STONES) en su lugar.
const SUNKEN_ROCKS := [
	[Vector2(12.6, 4.8), 1.2], [Vector2(19.5, 2.2), 1.0], [Vector2(26.0, 6.0), 1.5],
	[Vector2(-24.0, 7.0), 1.2], [Vector2(31.0, 5.2), 1.0], [Vector2(6.0, 6.0), 0.7],
]
## Piedras reales bajo el agua: [x, z, escala, giro, hundimiento de la base].
const SUBMERGED_STONES := [
	[-17.2, 6.4, 0.75, 20.0, -0.75], [-16.0, 7.6, 0.45, 140.0, -0.6], [-18.8, 7.4, 0.55, 260.0, -0.7],
	[-21.6, 6.6, 0.6, 80.0, -0.7], [-10.6, 4.6, 0.6, 200.0, -0.7], [-9.4, 3.4, 0.4, 310.0, -0.55],
	[-11.8, 5.8, 0.45, 50.0, -0.65], [-6.2, 5.2, 0.4, 170.0, -0.6], [-3.4, 4.9, 0.35, 95.0, -0.55],
	[2.4, 5.2, 0.35, 15.0, -0.55], [-1.9, 6.2, 0.3, 230.0, -0.6],
	[17.6, 3.2, 0.5, 110.0, -0.65], [18.6, 4.6, 0.35, 300.0, -0.6], [14.6, 3.0, 0.4, 60.0, -0.55],
]
## Rocas de la orilla y peñascos: [posición x, z, radio en la máscara, escena, escala, giro].
const SHORE_ROCKS := [
	[-15.6, 1.2, 1.2, "roca_orilla", 1.0, 20.0], [-13.6, 3.4, 0.9, "roca_orilla", 0.7, 120.0],
	[-19.5, 5.6, 1.1, "roca_orilla", 0.9, 200.0], [-28.5, 3.8, 1.3, "roca_orilla", 1.2, 75.0],
	[15.6, 2.4, 0.9, "roca_orilla", 0.7, 300.0], [23.0, 3.4, 1.2, "roca_orilla", 1.0, 160.0],
	[29.8, 4.6, 1.1, "roca_orilla", 0.9, 40.0], [34.5, 1.0, 1.2, "roca_orilla", 1.1, 250.0],
	[-23.5, 3.6, 2.6, "penasco", 1.0, 30.0], [-31.0, 1.0, 2.6, "penasco", 1.1, 210.0],
	[26.2, 1.6, 2.6, "penasco", 1.0, 140.0], [36.5, -3.0, 2.8, "penasco", 1.2, 300.0],
	[20.8, -4.8, 1.4, "penasco", 0.5, 80.0], [-19.4, 2.0, 2.0, "penasco", 0.75, 250.0],
	[-15.3, -0.7, 1.0, "roca_orilla", 0.9, 60.0], [-17.0, 3.6, 0.8, "roca_orilla", 0.6, 330.0],
	[-16.3, -2.6, 1.2, "penasco", 0.55, 40.0], [-17.2, 0.6, 1.0, "roca_orilla", 1.1, 150.0],
]


func _build_mask() -> void:
	var polys := [PackedVector2Array(_plaza_polygon()), PackedVector2Array(TERRACE)]
	var wall_edges := _edges(COAST)
	var other_edges: Array = []
	for i in TERRACE.size():
		other_edges.append([TERRACE[i], TERRACE[(i + 1) % TERRACE.size()]])
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.07
	var dash := FastNoiseLite.new()
	dash.seed = 21
	dash.frequency = 0.35
	var sunken: Array = []
	for r in SUNKEN_ROCKS:
		sunken.append(_rock_polygon(r[0], r[1], hash(r[0]) % 1000))
	var img := Image.create(MASK_RES, MASK_RES, false, Image.FORMAT_RGB8)
	for j in MASK_RES:
		for i in MASK_RES:
			var p := MASK_ORIGIN + Vector2((i + 0.5) / MASK_RES * MASK_SIZE.x, (j + 0.5) / MASK_RES * MASK_SIZE.y)
			var on_land := false
			for poly in polys:
				if Geometry2D.is_point_in_polygon(p, poly):
					on_land = true
					break
			if on_land:
				img.set_pixel(i, j, Color(1, 0, 0))
				continue
			var d_wall := _dist_edges(p, wall_edges)
			var d_rock := 1e9
			for r in SHORE_ROCKS:
				d_rock = minf(d_rock, p.distance_to(Vector2(r[0], r[1])) - r[2])
			var d_shore := minf(_dist_edges(p, other_edges), d_rock)
			var d := minf(d_wall, d_shore)
			var n := noise.get_noise_2dv(p)
			# Bajos anchos en las ensenadas, estrechos al pie del muro.
			var width := 2.8 + n * 2.4
			if d_wall < d_shore:
				width = 0.9 + n * 0.5  # banda estrecha delante del malecón
			elif d_rock <= d_shore + 0.01:
				width *= 1.35  # bajos más anchos alrededor de las rocas
			width += _cove_bonus(p) * (0.4 if d_wall < d_shore else 1.0)
			width = maxf(width, 0.6)
			var shallow := 1.0 - smoothstep(width * 0.5, width, d)
			# Espuma: zona de contacto en degradado (1 junto a la roca o el muro,
			# 0 a ~1,1 m). El shader dibuja el borde de la espuma a una altura de
			# ese degradado que sube y baja, así avanza y retrocede sin mover la costa.
			# Los tramos discontinuos salen de un ruido que apaga partes de la orilla.
			var near := d_rock if d_rock < d_wall else d_wall
			var gate := dash.get_noise_2dv(p) + (0.0 if d_rock < d_wall else -0.25)
			if p.x > 14.0:
				gate -= 0.15  # menos espuma en las rocas del lado derecho
			var foam := smoothstep(0.02, 0.22, gate) * (1.0 - smoothstep(0.0, 1.1, near))
			var sunk := 0.0
			for poly in sunken:
				if Geometry2D.is_point_in_polygon(p, poly):
					sunk = 1.0
					break
			img.set_pixel(i, j, Color(shallow, foam, sunk * clampf(shallow + 0.4, 0.0, 1.0)))
	img.save_png("res://textures/pueblo_mascara.png")
	_mask_img = img
	print("máscara guardada")


func _cove_bonus(p: Vector2) -> float:
	var bonus := 0.0
	for c in [[Vector2(-13.5, 4.0), 7.0, 3.0], [Vector2(19.5, 0.5), 6.0, 2.5], [Vector2(9.0, 6.0), 6.0, 1.2]]:
		bonus += c[2] * (1.0 - smoothstep(0.0, c[1], p.distance_to(c[0])))
	return bonus


func _rock_polygon(center: Vector2, radius: float, seed_value: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pts := PackedVector2Array()
	var count := rng.randi_range(5, 7)
	for k in count:
		var a := TAU * k / count + rng.randf_range(-0.3, 0.3)
		pts.append(center + Vector2(cos(a), sin(a)) * radius * rng.randf_range(0.6, 1.1))
	return pts


func _edges(points: Array) -> Array:
	var result: Array = []
	for i in points.size() - 1:
		result.append([points[i], points[i + 1]])
	return result


func _dist_edges(p: Vector2, edges: Array) -> float:
	var best := 1e9
	for e in edges:
		var q := Geometry2D.get_closest_point_to_segment(p, e[0], e[1])
		best = minf(best, p.distance_to(q))
	return best


func _plaza_polygon() -> Array:
	var poly: Array = COAST.duplicate()
	poly.append(Vector2(-13.0, -6.0))
	return poly


# =============================================================================
# Escena del pueblo
# =============================================================================

func _own(node: Node, parent: Node) -> Node:
	parent.add_child(node)
	node.owner = _root
	return node


func _group(group_name: String, parent: Node = null) -> Node3D:
	var g := Node3D.new()
	g.name = group_name
	return _own(g, parent if parent else _root)


func _place(scene: PackedScene, parent: Node, node_name: String, pos: Vector3, yaw_deg: float = 0.0, scale_factor: float = 1.0) -> Node3D:
	var inst: Node3D = scene.instantiate()
	inst.name = node_name
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	if scale_factor != 1.0:
		inst.scale = Vector3.ONE * scale_factor
	parent.add_child(inst)
	inst.owner = _root
	return inst


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Polígono extruido: tapa superior y paredes laterales (low poly, sombreado plano).
func _extrude(points: Array, y0: float, y1: float, top: Variant, side: Variant, skip_sides := false) -> ArrayMesh:
	var poly := PackedVector2Array(points)
	var area := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		area += a.x * b.y - b.x * a.y
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(poly)
	for t in range(0, tris.size(), 3):
		var a := poly[tris[t]]
		var b := poly[tris[t + 1]]
		var c := poly[tris[t + 2]]
		var va := Vector3(a.x, y1, a.y)
		var vb := Vector3(b.x, y1, b.y)
		var vc := Vector3(c.x, y1, c.y)
		if (vb - va).cross(vc - va).y > 0.0:
			var tmp := vb
			vb = vc
			vc = tmp
		for v in [va, vb, vc]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	st.set_material(top if top is Material else _mat(top))
	st.commit(mesh)
	if skip_sides:
		return mesh
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var d := (b - a).normalized()
		var n := Vector3(d.y, 0, -d.x) * (1.0 if area > 0.0 else -1.0)
		var quad := [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]
		for idx in [0, 2, 1, 0, 3, 2]:
			st.set_normal(n)
			st.add_vertex(quad[idx])
	st.set_material(side if side is Material else _mat(side))
	st.commit(mesh)
	return mesh


func _terrain_piece(parent: Node, piece_name: String, mesh: ArrayMesh, collide: bool) -> void:
	var body := StaticBody3D.new()
	body.name = piece_name
	_own(body, parent)
	if collide:
		var shape := mesh.create_trimesh_shape()
		shape.backface_collision = true
		var col := CollisionShape3D.new()
		col.name = "Collision"
		col.shape = shape
		_own(col, body)
	var visual := MeshInstance3D.new()
	visual.name = "Visual"
	visual.mesh = mesh
	_own(visual, body)


func _build_scene() -> void:
	_root = Node3D.new()
	_root.name = "Pueblo"
	_root.set_script(load("res://scripts/main.gd"))
	_root.set("camera_focus", Vector3(-1.2, 1.2, -0.4))
	_root.set("camera_yaw_degrees", 45.0)
	_root.set("camera_pitch_degrees", 30.0)
	_root.set("camera_size", 28.0)
	_root.set("market_name", "mercado")

	# --- Luz y ambiente ---
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.31, 0.4)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.74, 0.67, 0.9)  # relleno lavanda frío
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 0.95
	env.adjustment_saturation = 1.0
	env.tonemap_exposure = 1.0
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	_own(we, _root)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	# Sol de tarde: 24° sobre el horizonte, entra desde el mar por la izquierda
	# y roza la plaza; las sombras caen hacia el fondo a la derecha.
	sun.rotation = Vector3(deg_to_rad(-24.0), deg_to_rad(-70.0), 0)
	sun.light_color = Color(1.0, 0.8, 0.62)  # albaricoque claro
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.65
	sun.shadow_blur = 2.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	_own(sun, _root)

	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 26.0
	cam.far = 200.0
	cam.current = true
	_own(cam, _root)

	# --- Agua ---
	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://shaders/water_pueblo.gdshader")
	if ResourceLoader.exists("res://textures/pueblo_mascara.png"):
		water_mat.set_shader_parameter("coast_mask", load("res://textures/pueblo_mascara.png"))
	water_mat.set_shader_parameter("mask_origin", MASK_ORIGIN)
	water_mat.set_shader_parameter("mask_size", MASK_SIZE)
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(220, 220)
	water_mesh.subdivide_width = 50
	water_mesh.subdivide_depth = 50
	water_mesh.material = water_mat
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = water_mesh
	water.position = Vector3(5, WATER_Y, 0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_mat.render_priority = -1  # antes que ondas y espuma transparentes
	_own(water, _root)
	_build_seabed()

	# --- Terreno: plaza baja, ladera alta, terraza intermedia y colina ---
	var terrain := _group("Terreno")
	var stone_side := Color(0.66, 0.47, 0.54)
	var rock_side := Color(0.72, 0.46, 0.5)
	var terrace_stone := Color(0.76, 0.6, 0.56)
	var plaza_floor := _floor_mat(Color(0.84, 0.58, 0.47), Color(0.78, 0.52, 0.46), 0.11, 0.75)
	var grass_floor := _floor_mat(Color(0.57, 0.6, 0.31), Color(0.45, 0.52, 0.27), 0.07, 0.9)
	var street_floor := _floor_mat(Color(0.8, 0.56, 0.48), Color(0.74, 0.51, 0.46), 0.3, 0.6)
	_terrain_piece(terrain, "Plaza", _extrude(_plaza_polygon(), -2.6, PLAZA_Y, plaza_floor, stone_side), true)
	_terrain_piece(terrain, "Ladera", _extrude(TERRACE, -2.6, TERRACE_Y, grass_floor, rock_side), true)
	_terrain_piece(terrain, "TerrazaMedia", _extrude(MID, TERRACE_Y - 0.1, MID_TERRACE_Y, grass_floor, terrace_stone), true)
	_terrain_piece(terrain, "Colina", _extrude(HILL, MID_TERRACE_Y - 0.1, 4.4, grass_floor, terrace_stone), true)
	_terrain_piece(terrain, "CalleCapilla", _extrude(STREET, TERRACE_Y, TERRACE_Y + 0.018, street_floor, street_floor, true), false)
	for i in TRAILS.size():
		_terrain_piece(terrain, "Senda%d" % (i + 1), _ribbon(TRAILS[i], 1.1, street_floor), false)
	_add_flagstones(terrain)
	_add_terrace_copings(terrain)

	# --- Malecón (tramos de 4 m) ---
	_build_quay()

	# --- Escalera entre la plaza y la ladera ---
	var stairs: PackedScene = load("res://scenes/pueblo/props/escalera.tscn")
	var stair_node := _place(stairs, _root, "Escalera", Vector3(3.0, PLAZA_Y, -6.0 + 2.88))
	stair_node.scale = Vector3(1.4, 1.0, 1.0)  # 3,36 m de ancho para que se lea desde la cámara
	# Murete bajo en el lado derecho del descanso superior.
	_low_wall(_root, "Murete", Vector2(5.1, -6.35), Vector2(8.6, -8.55), 0.55)
	# Cierra el paso detrás de las casas de la plaza (ahí el pescador quedaría oculto por los tejados).
	_low_wall(_root, "MureteIzquierdo", Vector2(1.15, -6.1), Vector2(1.15, -7.5), 0.55)

	# --- Muelle principal y embarcaderos ---
	_build_piers()

	# --- Casas: dos frentes alrededor de la escalera y una calle hasta la capilla ---
	var houses := _group("Casas")
	var p := _props
	var front_left := _group("FrentePlaza", houses)
	_place(p.casa_plaza, front_left, "CasaBuganvilla", Vector3(-3.6, PLAZA_Y, -3.7))
	_place(p.casa_pescador, front_left, "CasaOcre", Vector3(-9.5, PLAZA_Y, -4.3))
	var front_right := _group("FrenteMercado", houses)
	_place(p.casa_pescador, front_right, "CasaOcreMercado", Vector3(12.3, PLAZA_Y, -5.0))
	_place(p.casa_estrecha, front_right, "CasaCoral", Vector3(16.9, PLAZA_Y, -5.3), -4.0)
	_place(p.casa_estrecha, front_right, "CasaCoralAlta", Vector3(20.6, TERRACE_Y, -8.6), -4.0)
	var street := _group("CalleAlta", houses)
	_place(p.casa_estrecha, street, "CasaCalleIzquierda", Vector3(-0.6, TERRACE_Y, -8.9), 90.0)
	_place(p.casa_pescador, street, "CasaCalleDerecha", Vector3(11.2, TERRACE_Y, -9.8), -90.0)
	_place(p.casa_pescador, street, "CasaAlta1", Vector3(-5.0, TERRACE_Y, -9.9))
	_place(p.casa_estrecha, street, "CasaAlta2", Vector3(-9.0, TERRACE_Y, -9.4), -6.0)
	_place(p.casa_plaza, street, "CasaAlta3", Vector3(16.2, TERRACE_Y, -9.0), 0.0, 0.8)
	var back := _group("Fondo", houses)
	_place(p.casa_pescador, back, "CasaFondo1", Vector3(-6.5, MID_TERRACE_Y, -17.0), 5.0)
	_place(p.casa_estrecha, back, "CasaFondo2", Vector3(-1.6, MID_TERRACE_Y, -17.0))
	_place(p.casa_pescador, back, "CasaFondo3", Vector3(11.4, MID_TERRACE_Y, -18.2), -5.0)
	_place(p.casa_plaza, back, "CasaFondo4", Vector3(17.0, MID_TERRACE_Y, -17.4), 0.0, 0.8)
	_place(p.capilla, _root, "Capilla", Vector3(5.0, TERRACE_Y, -13.2))

	var market := _group("Mercado")
	_place(p.puesto_mercado, market, "Puesto", Vector3(8.2, PLAZA_Y, -3.7))
	_place(p.mesita_sombrilla, market, "Mesita", Vector3(5.6, PLAZA_Y, -1.5), 15.0)
	_place(p.cajas, market, "CajasPuesto", Vector3(10.0, PLAZA_Y, -0.9), 10.0, 0.8)

	# --- Vegetación ---
	var veg := _group("Vegetacion")
	for c in [[-11.6, -10.6, TERRACE_Y, 0.85], [-2.4, -12.2, TERRACE_Y, 1.0], [9.0, -12.8, TERRACE_Y, 1.1],
			[13.8, -12.4, TERRACE_Y, 0.95], [19.2, -11.8, TERRACE_Y, 1.0], [2.0, -16.2, MID_TERRACE_Y, 1.0],
			[8.4, -19.6, MID_TERRACE_Y, 1.1], [-10.6, -18.6, MID_TERRACE_Y, 0.9], [21.0, -18.0, MID_TERRACE_Y, 1.0]]:
		_place(p.cipres, veg, "Cipres", Vector3(c[0], c[2], c[1]), randf() * 360.0, c[3])
	# Pinos anchos solo en los bordes, enmarcando.
	for t in [[-22.0, -1.0, 1.0, 20.0], [-27.0, -9.0, 1.15, 120.0], [-19.0, -11.0, 0.9, 260.0],
			[-21.0, -4.5, 0.85, 160.0], [-28.0, -2.0, 0.9, 300.0],
			[27.0, -1.5, 1.0, 200.0], [31.0, -10.0, 1.2, 60.0], [25.0, -8.5, 0.85, 30.0],
			[-16.0, -27.0, 1.2, 90.0], [24.0, -27.0, 1.3, 10.0], [36.0, -26.0, 1.2, 150.0], [-26.0, -20.0, 1.1, 200.0]]:
		var y := TERRACE_Y if t[1] > -14.5 else (MID_TERRACE_Y if t[1] > -23.0 else 4.4)
		_place(p.pino, veg, "Pino", Vector3(t[0], y, t[1]), t[3], t[2])
	# Arbustos en desniveles y juntas de roca.
	for b in [[5.9, -6.5, TERRACE_Y], [7.6, -7.5, TERRACE_Y], [-13.6, -7.2, TERRACE_Y], [-16.6, -2.4, TERRACE_Y],
			[-17.6, 0.8, TERRACE_Y], [-20.5, 3.2, TERRACE_Y], [-25.0, -5.0, TERRACE_Y], [23.6, -4.0, TERRACE_Y],
			[29.0, -5.5, TERRACE_Y], [-9.0, -13.9, TERRACE_Y], [-3.2, -14.3, TERRACE_Y], [14.6, -14.0, TERRACE_Y],
			[20.6, -13.6, TERRACE_Y], [1.0, -19.0, MID_TERRACE_Y], [15.0, -21.0, MID_TERRACE_Y], [-14.0, -16.0, MID_TERRACE_Y]]:
		_place(p.arbusto_redondo, veg, "Arbusto", Vector3(b[0], b[2], b[1]), randf() * 360.0, randf_range(0.8, 1.2))
	for b in [[0.9, -5.5, PLAZA_Y, 0.0], [-13.0, -2.6, PLAZA_Y, 200.0], [-7.0, -1.6, PLAZA_Y, 300.0],
			[14.75, -6.0, PLAZA_Y, 90.0], [8.2, -8.9, TERRACE_Y, 30.0], [1.9, -10.6, TERRACE_Y, 140.0]]:
		_place(p.buganvilla, veg, "Buganvilla", Vector3(b[0], b[2], b[1]), b[3])
	for m in [[-5.3, 0.0, PLAZA_Y], [-1.9, 0.0, PLAZA_Y], [-10.7, -1.6, PLAZA_Y], [-8.2, -1.6, PLAZA_Y],
			[13.4, -2.65, PLAZA_Y], [11.1, -2.65, PLAZA_Y], [3.6, -10.6, TERRACE_Y], [6.4, -10.6, TERRACE_Y],
			[1.6, -9.9, TERRACE_Y], [1.6, -7.9, TERRACE_Y]]:
		_place(p.macetero_planta, veg, "Macetero", Vector3(m[0], m[2], m[1]), randf() * 360.0)

	# --- Rocas de la orilla y peñascos ---
	var rocks := _group("Rocas")
	for r in SHORE_ROCKS:
		var sink := -0.35 if r[3] == "roca_orilla" else -0.8
		_place(p[r[3]], rocks, r[3].to_pascal_case(), Vector3(r[0], sink, r[1]), r[5], r[4])
	var sunk := _group("PiedrasSumergidas")
	for r in SUBMERGED_STONES:
		var stone := _place(p.roca_orilla, sunk, "Piedra", Vector3(r[0], r[4] - 0.1, r[1]), r[3], r[2])
		stone.scale.y *= 0.7

	# --- Barcos (el balanceo va en su nodo Visual) ---
	var boats := _group("Barcos")
	var workboat := _place(load("res://scenes/props/workboat.tscn"), boats, "Lancha", Vector3(8.2, 0, 5.6), 0.0)
	workboat.set("target_path", NodePath("Visual"))
	var rowboat: PackedScene = load("res://scenes/props/rowboat.tscn")
	for b in [[-14.6, 6.0, 30.0], [-9.2, 6.4, -20.0], [-3.2, 9.0, 80.0], [4.2, 12.5, 100.0],
			[19.8, 3.4, 120.0], [13.6, 6.6, -30.0], [12.0, 9.5, -30.0]]:
		var boat := _place(rowboat, boats, "Bote", Vector3(b[0], 0, b[1]), b[2])
		boat.set("target_path", NodePath("Visual"))

	# --- Detalles del puerto ---
	var details := _group("Detalles")
	var lantern: PackedScene = load("res://scenes/props/lantern.tscn")
	_place(lantern, details, "FarolMuelle", Vector3(1.4, PLAZA_Y, 3.2), -90.0)
	# Apartado de la línea de vista entre la cámara y la banca del abuelo.
	_place(lantern, details, "FarolPlaza", Vector3(-6.6, PLAZA_Y, -0.7), 0.0)
	_place(p.cajas, details, "CajasMuelle", Vector3(-2.0, PLAZA_Y, 16.3), 20.0)
	_place(p.bandera, details, "BanderaMuelle", Vector3(2.15, PLAZA_Y, 16.9), -30.0)
	_place(p.bandera, details, "BanderaEmbarcadero", Vector3(-13.7, PLAZA_Y, 3.0), 10.0)
	_place(p.cajas, details, "CajasPlaza", Vector3(-6.4, PLAZA_Y, 1.4), -15.0, 0.8)
	for b in [[-9.4, 1.4], [-5.6, 2.6], [5.6, 3.1], [9.6, 2.2], [13.0, 0.4]]:
		_place(p.poste_amarre, details, "Poste", Vector3(b[0], PLAZA_Y + 0.01, b[1]), randf() * 90.0)

	# --- Luz cálida en la puerta en arco de la casa principal ---
	var door_light := OmniLight3D.new()
	door_light.name = "LuzPuerta"
	door_light.position = Vector3(-3.6, 2.2, -0.3)
	door_light.light_color = Color(1.0, 0.75, 0.4)
	door_light.light_energy = 0.9
	door_light.omni_range = 3.2
	_own(door_light, _root)

	# --- Jugador, marcadores e interfaz ---
	var player := _place(load("res://scenes/player.tscn"), _root, "Player", Vector3(2.0, PLAZA_Y + 0.1, 0.8), 0.0)
	player.name = "Player"
	var markers := _group("Markers")
	for m in [["FishingSpot", Vector3(0.0, PLAZA_Y, 16.5)], ["CastTarget", Vector3(0.8, 0.0, 20.2)],
			["SellSpot", Vector3(8.2, PLAZA_Y, -1.6)]]:
		var marker := Marker3D.new()
		marker.name = m[0]
		marker.position = m[1]
		_own(marker, markers)
	# Vecinos del puerto (escena aparte: tools/construir_vecinos.gd).
	if ResourceLoader.exists("res://scenes/pueblo/vecinos.tscn"):
		var vecinos: Node = load("res://scenes/pueblo/vecinos.tscn").instantiate()
		_root.add_child(vecinos)
		vecinos.owner = _root
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	hud.set_script(load("res://scripts/hud.gd"))
	_own(hud, _root)

	_save(_root, "res://scenes/pueblo.tscn")
	print("escena guardada: res://scenes/pueblo.tscn")


## Lecho de arena apagada bajo el agua: sube hacia la orilla siguiendo los bajos (R).
func _build_seabed() -> void:
	var cells := 120
	var step := MASK_SIZE.x / cells
	var heights := PackedFloat32Array()
	for j in cells + 1:
		for i in cells + 1:
			var px := clampi(int(float(i) / cells * MASK_RES), 0, MASK_RES - 1)
			var py := clampi(int(float(j) / cells * MASK_RES), 0, MASK_RES - 1)
			var r := _mask_img.get_pixel(px, py).r
			heights.append(lerpf(-3.2, -0.8, smoothstep(0.0, 1.0, r)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in cells + 1:
		for i in cells + 1:
			var h := heights[j * (cells + 1) + i]
			var hx := heights[j * (cells + 1) + mini(i + 1, cells)] - heights[j * (cells + 1) + maxi(i - 1, 0)]
			var hz := heights[mini(j + 1, cells) * (cells + 1) + i] - heights[maxi(j - 1, 0) * (cells + 1) + i]
			st.set_normal(Vector3(-hx / (2.0 * step), 1.0, -hz / (2.0 * step)).normalized())
			st.add_vertex(Vector3(MASK_ORIGIN.x + i * step, h, MASK_ORIGIN.y + j * step))
	for j in cells:
		for i in cells:
			var a := j * (cells + 1) + i
			var b := a + 1
			var c := a + cells + 1
			var d := c + 1
			for idx in [a, b, c, b, d, c]:
				st.add_index(idx)
	var mesh := st.commit()
	mesh.surface_set_material(0, _floor_mat(Color(0.74, 0.68, 0.54), Color(0.6, 0.57, 0.5), 0.25, 0.8))
	var bed := MeshInstance3D.new()
	bed.name = "LechoMarino"
	bed.mesh = mesh
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(bed, _root)


func _floor_mat(base: Color, variant: Color, noise_scale: float, strength: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/suelo.gdshader")
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("variant_color", variant)
	m.set_shader_parameter("scale", noise_scale)
	m.set_shader_parameter("strength", strength)
	return m


## Cinta plana que sigue puntos 3D (sendas).
func _ribbon(points: Array, width: float, material: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var side := Vector3(-d.z, 0, d.x) * width * 0.5
		var quad := [a - side, b - side, b + side, a + side]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(quad[idx])
	st.set_material(material)
	return st.commit()


## Caja alargada entre dos puntos del suelo (murete o remate de piedra).
func _bar_mesh(st: SurfaceTool, a: Vector2, b: Vector2, y0: float, y1: float, thick: float) -> void:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) * thick * 0.5
	var c := [a - n, b - n, b + n, a + n]
	var faces := [
		[Vector3(c[0].x, y1, c[0].y), Vector3(c[1].x, y1, c[1].y), Vector3(c[2].x, y1, c[2].y), Vector3(c[3].x, y1, c[3].y), Vector3.UP],
	]
	for k in 4:
		var p0: Vector2 = c[k]
		var p1: Vector2 = c[(k + 1) % 4]
		var mid := (p0 + p1) * 0.5 - (a + b) * 0.5
		var nn := Vector3(mid.x, 0, mid.y).normalized()
		faces.append([Vector3(p0.x, y0, p0.y), Vector3(p1.x, y0, p1.y), Vector3(p1.x, y1, p1.y), Vector3(p0.x, y1, p0.y), nn])
	for f in faces:
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(f[4])
			st.add_vertex(f[idx])


func _low_wall(parent: Node, wall_name: String, a: Vector2, b: Vector2, height: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bar_mesh(st, a, b, TERRACE_Y - 0.05, TERRACE_Y + height, 0.4)
	st.set_material(_mat(Color(0.82, 0.64, 0.56)))
	var mesh := st.commit()
	var body := StaticBody3D.new()
	body.name = wall_name
	_own(body, parent)
	var shape := BoxShape3D.new()
	shape.size = Vector3(a.distance_to(b), height, 0.4)
	var col := CollisionShape3D.new()
	col.name = "Collision"
	col.shape = shape
	var mid := (a + b) * 0.5
	col.position = Vector3(mid.x, TERRACE_Y + height * 0.5, mid.y)
	col.rotation.y = atan2(-(b - a).y, (b - a).x)
	_own(col, body)
	var visual := MeshInstance3D.new()
	visual.name = "Visual"
	visual.mesh = mesh
	_own(visual, body)


## Remate de piedra en el borde de cada terraza (solo visual).
func _add_terrace_copings(parent: Node) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Borde de la ladera sobre la plaza, dejando libre el hueco de la escalera.
	for seg in [[Vector2(-13.0, -6.0), Vector2(1.2, -6.0)], [Vector2(4.8, -6.0), Vector2(19.6, -6.0)]]:
		_bar_mesh(st, seg[0] + Vector2(0, -0.15), seg[1] + Vector2(0, -0.15), TERRACE_Y - 0.25, TERRACE_Y + 0.08, 0.35)
	# Borde de la terraza intermedia.
	for i in 7:
		_bar_mesh(st, MID[i] + Vector2(0, -0.15), MID[i + 1] + Vector2(0, -0.15), MID_TERRACE_Y - 0.25, MID_TERRACE_Y + 0.08, 0.35)
	st.set_material(_mat(Color(0.84, 0.68, 0.6)))
	var mi := MeshInstance3D.new()
	mi.name = "RematesTerrazas"
	mi.mesh = st.commit()
	_own(mi, parent)


## Losas pequeñas y desiguales: grupos ante los umbrales y a lo largo de los recorridos.
func _add_flagstones(parent: Node) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var stones: Array = []  # [centro, radio, ángulo, y]
	var hubs := [
		[Vector2(-3.6, -0.2), 1.7], [Vector2(3.0, -2.3), 1.4], [Vector2(8.2, -1.5), 1.6],
		[Vector2(0.0, 3.0), 1.4], [Vector2(-9.5, -1.5), 1.0], [Vector2(12.3, -2.6), 0.9],
	]
	var routes := [
		[Vector2(0.0, 3.0), Vector2(1.6, 0.6), Vector2(3.0, -2.3)],
		[Vector2(1.6, 0.6), Vector2(5.0, -0.2), Vector2(8.2, -1.5)],
		[Vector2(0.0, 3.0), Vector2(-1.8, 1.2), Vector2(-3.6, -0.2)],
		[Vector2(-3.6, -0.2), Vector2(-9.5, -1.5)],
		[Vector2(8.2, -1.5), Vector2(12.3, -2.6)],
	]
	for h in hubs:
		for k in int(h[1] * h[1] * 5.0):
			var a := rng.randf() * TAU
			var r: float = sqrt(rng.randf()) * h[1]
			_try_stone(stones, h[0] + Vector2(cos(a), sin(a)) * r, rng.randf_range(0.2, 0.34), rng.randf() * TAU, PLAZA_Y)
	for route in routes:
		for i in route.size() - 1:
			var a: Vector2 = route[i]
			var b: Vector2 = route[i + 1]
			var dir := (b - a).normalized()
			var steps := int(a.distance_to(b) / 0.5)
			for k in steps:
				var t := float(k) / steps
				var lateral := rng.randf_range(-0.7, 0.7)
				_try_stone(stones, a.lerp(b, t) + Vector2(-dir.y, dir.x) * lateral, rng.randf_range(0.18, 0.3), atan2(dir.y, dir.x), PLAZA_Y)
	# Calle alta: losas dispersas hasta la capilla.
	var street := PackedVector2Array(STREET)
	for k in 220:
		var q := Vector2(rng.randf_range(1.4, 8.6), rng.randf_range(-11.1, -6.0))
		if Geometry2D.is_point_in_polygon(q, street):
			_try_stone(stones, q, rng.randf_range(0.2, 0.34), rng.randf() * TAU, TERRACE_Y + 0.02)
	var tones := [Color(0.9, 0.68, 0.57), Color(0.93, 0.73, 0.62), Color(0.87, 0.64, 0.55)]
	var mesh := ArrayMesh.new()
	for tone_index in tones.size():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for idx in stones.size():
			if idx % tones.size() != tone_index:
				continue
			var stone: Array = stones[idx]
			var sides := 5 + idx % 3
			var center3 := Vector3(stone[0].x, stone[3] + 0.012, stone[0].y)
			var pts: Array = []
			for k in sides:
				var a: float = stone[2] + TAU * k / sides + rng.randf_range(-0.25, 0.25)
				var rr: float = stone[1] * rng.randf_range(0.75, 1.0)
				pts.append(center3 + Vector3(cos(a) * rr * 1.25, 0, sin(a) * rr * 0.85))
			for k in sides:
				for v in [center3, pts[k], pts[(k + 1) % sides]]:
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
		var stone_mat := _mat(tones[tone_index])
		stone_mat.metallic_specular = 0.1
		st.set_material(stone_mat)
		st.commit(mesh)
	var mi := MeshInstance3D.new()
	mi.name = "Losas"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mi, parent)


func _try_stone(stones: Array, pos: Vector2, radius: float, angle: float, y: float) -> void:
	for s in stones:
		if s[0].distance_to(pos) < (s[1] + radius) * 1.05:
			return
	stones.append([pos, radius, angle, y])


func _build_quay() -> void:
	var quay := _group("Malecon")
	var wall: PackedScene = load("res://scenes/pueblo/props/malecon.tscn")
	var corner_mesh := BoxMesh.new()
	corner_mesh.size = Vector3(0.9, 1.0, 0.9)
	corner_mesh.material = _mat(Color(0.86, 0.62, 0.5))
	var corner_shape := BoxShape3D.new()
	corner_shape.size = Vector3(0.9, 1.0, 0.9)
	var count := 0
	for i in COAST.size() - 1:
		var a: Vector2 = COAST[i]
		var b: Vector2 = COAST[i + 1]
		var length := a.distance_to(b)
		var pieces := maxi(1, roundi(length / 4.0))
		var piece_len := length / pieces
		var dir := (b - a) / length
		var yaw := atan2(-dir.y, dir.x)
		for k in pieces:
			var start := a + dir * piece_len * k
			count += 1
			var seg: Node3D = wall.instantiate()
			seg.name = "Tramo%d" % count
			seg.position = Vector3(start.x, -0.19, start.y)
			seg.rotation.y = yaw
			seg.scale = Vector3(piece_len / 4.0, 1.0, 1.0)
			quay.add_child(seg)
			seg.owner = _root
		# Pieza corta en la esquina para tapar la junta.
		if i > 0:
			var corner := StaticBody3D.new()
			corner.name = "Esquina%d" % i
			corner.position = Vector3(a.x, -0.19 + 0.5, a.y)
			corner.rotation.y = yaw
			_own(corner, quay)
			var cs := CollisionShape3D.new()
			cs.name = "Collision"
			cs.shape = corner_shape
			_own(cs, corner)
			var cm := MeshInstance3D.new()
			cm.name = "Visual"
			cm.mesh = corner_mesh
			_own(cm, corner)


func _build_piers() -> void:
	var pier_scene: PackedScene = load("res://scenes/props/pier_segment.tscn")
	var pier := _group("Muelle")
	var y := PLAZA_Y - 0.5  # el tablero de cada tramo queda 0,5 m sobre su origen
	var z := 4.6
	for i in 5:
		_place(pier_scene, pier, "Tramo%d" % (i + 1), Vector3(0, y, z), -90.0)
		z += 2.4
	_place(pier_scene, pier, "PuntaIzquierda", Vector3(-1.2, y, 16.25), 0.0)
	_place(pier_scene, pier, "PuntaDerecha", Vector3(1.2, y, 16.25), 0.0)
	# Embarcaderos pequeños en los extremos de la cala.
	var docks := _group("Embarcaderos")
	var left_dir := Vector2(-0.6, 1.0).normalized()
	var left_start := Vector2(-12.0, 0.5)
	for i in 2:
		var c := left_start + left_dir * (1.4 + i * 2.4)
		_place(pier_scene, docks, "Izquierdo%d" % (i + 1), Vector3(c.x, y, c.y), rad_to_deg(atan2(-left_dir.y, left_dir.x)))
	var right_dir := Vector2(1.0, 0.85).normalized()
	var right_start := Vector2(15.2, -1.0)
	for i in 2:
		var c := right_start + right_dir * (1.4 + i * 2.4)
		_place(pier_scene, docks, "Derecho%d" % (i + 1), Vector3(c.x, y, c.y), rad_to_deg(atan2(-right_dir.y, right_dir.x)))
