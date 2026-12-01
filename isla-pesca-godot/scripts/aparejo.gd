class_name Aparejo
## Caña, sedal y boya. Los usa el protagonista (main.gd) y el pescador del
## puerto, cada uno con su propia instancia.


## Boya roja y blanca.
static func hacer_boya() -> Node3D:
	var root := Node3D.new()
	root.name = "Bobber"
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.9, 0.25, 0.22)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.98, 0.95, 0.9)
	var bottom := MeshInstance3D.new()
	var bottom_mesh := SphereMesh.new()
	bottom_mesh.radius = 0.14
	bottom_mesh.height = 0.28
	bottom_mesh.radial_segments = 8
	bottom_mesh.rings = 4
	bottom_mesh.material = red
	bottom.mesh = bottom_mesh
	root.add_child(bottom)
	var top := MeshInstance3D.new()
	var top_mesh := SphereMesh.new()
	top_mesh.radius = 0.14
	top_mesh.height = 0.14
	top_mesh.is_hemisphere = true
	top_mesh.radial_segments = 8
	top_mesh.rings = 2
	top_mesh.material = white
	top.mesh = top_mesh
	top.position.y = 0.02
	root.add_child(top)
	return root


## Caña (la llevan el protagonista y el pescador del puerto, en la mano).
static func hacer_cana() -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	# Caña de bambú clara: se distingue del muelle rojizo y del agua desde la cámara alta.
	mat.albedo_color = Color(0.93, 0.8, 0.5)
	var mesh := CylinderMesh.new()
	mesh.material = mat
	mesh.top_radius = 0.016
	mesh.bottom_radius = 0.032
	mesh.height = 1.4
	mesh.radial_segments = 5
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.name = "Cana"
	mi.mesh = mesh
	return mi


## Nodo de sedal con su ImmediateMesh (se redibuja con dibujar_sedal).
static func hacer_sedal() -> MeshInstance3D:
	var line := MeshInstance3D.new()
	line.name = "Sedal"
	line.mesh = ImmediateMesh.new()
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.98, 0.95, 0.88)
	line.material_override = mat
	return line


static func dibujar_sedal(line: MeshInstance3D, a: Vector3, b: Vector3, visible: bool = true) -> void:
	var mesh: ImmediateMesh = line.mesh
	mesh.clear_surfaces()
	if not visible:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 9:
		var t := i / 8.0
		var p := a.lerp(b, t)
		p.y -= sin(t * PI) * 0.35
		mesh.surface_add_vertex(line.to_local(p))
	mesh.surface_end()


## Pez pequeño colgado del anzuelo (formas simples, cabeza arriba).
static func hacer_pez() -> Node3D:
	var root := Node3D.new()
	root.name = "Pez"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.72, 0.3)  # dorado: se lee sobre el agua azul
	var cuerpo := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.07
	esfera.height = 0.14
	esfera.radial_segments = 8
	esfera.rings = 4
	esfera.material = mat
	cuerpo.mesh = esfera
	cuerpo.scale = Vector3(0.55, 2.2, 1.0)
	cuerpo.position.y = -0.15
	root.add_child(cuerpo)
	var cola := MeshInstance3D.new()
	var prisma := PrismMesh.new()
	prisma.size = Vector3(0.14, 0.1, 0.02)
	prisma.material = mat
	cola.mesh = prisma
	cola.position.y = -0.33
	root.add_child(cola)
	return root
