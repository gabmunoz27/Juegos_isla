class_name Piezas
## Separa una malla rígida de Meshy en piezas con pivote propio.
## Se usa con el perro y la gaviota, que no tienen esqueleto: cada pieza
## (pata, cabeza, mandíbula, cola, ala…) cuelga de un Node3D que se anima
## con un AnimationPlayer normal.


## Devuelve {pieza: {"mesh": ArrayMesh, "min": Vector3, "max": Vector3}}.
## `giro` endereza el modelo para que mire a +Z; `clasificar(p)` recibe el
## centro de cada triángulo (ya enderezado, sin escalar) y devuelve el nombre
## de la pieza.
static func separar(origen: MeshInstance3D, giro: Basis, escala: float, clasificar: Callable) -> Dictionary:
	var arrays: Array = origen.mesh.surface_get_arrays(0)
	var material: Material = origen.get_active_material(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var tri_count := indices.size() / 3 if indices.size() > 0 else verts.size() / 3
	var tools := {}
	for t in tri_count:
		var ids: Array[int] = []
		for k in 3:
			ids.append(indices[t * 3 + k] if indices.size() > 0 else t * 3 + k)
		var centro := (giro * verts[ids[0]] + giro * verts[ids[1]] + giro * verts[ids[2]]) / 3.0
		var pieza: String = clasificar.call(centro)
		if not tools.has(pieza):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[pieza] = {"st": st, "min": Vector3.ONE * 1e9, "max": -Vector3.ONE * 1e9}
		var entry: Dictionary = tools[pieza]
		var st2: SurfaceTool = entry.st
		for id in ids:
			var p := giro * verts[id] * escala
			st2.set_normal(giro * normals[id])
			if uvs.size() > 0:
				st2.set_uv(uvs[id])
			st2.add_vertex(p)
			entry.min = (entry.min as Vector3).min(p)
			entry.max = (entry.max as Vector3).max(p)
	var result := {}
	for pieza in tools:
		var entry: Dictionary = tools[pieza]
		var mesh: ArrayMesh = (entry.st as SurfaceTool).commit()
		mesh.surface_set_material(0, material)
		result[pieza] = {"mesh": mesh, "min": entry.min, "max": entry.max}
	return result


## Crea la jerarquía de pivotes bajo `holder`.
## `pivotes[pieza]` es un Vector3 (en metros, modelo enderezado) o "arriba"
## para usar el centro superior de la pieza. `padres[pieza]` es el nombre de
## otra pieza o "" para colgar de `holder`. Devuelve {pieza: Node3D pivote}.
static func montar(holder: Node3D, partes: Dictionary, pivotes: Dictionary, padres: Dictionary) -> Dictionary:
	var abs_pivot := {}
	for pieza in partes:
		var piv: Variant = pivotes.get(pieza, Vector3.ZERO)
		if piv is String:
			var mn: Vector3 = partes[pieza].min
			var mx: Vector3 = partes[pieza].max
			piv = Vector3((mn.x + mx.x) * 0.5, mx.y, (mn.z + mx.z) * 0.5)
		abs_pivot[pieza] = piv
	var nodes := {}
	var pending: Array = partes.keys()
	var guard := 0
	while not pending.is_empty() and guard < 50:
		guard += 1
		for pieza in pending.duplicate():
			var padre: String = padres.get(pieza, "")
			if padre != "" and not nodes.has(padre):
				continue
			var pivot := Node3D.new()
			pivot.name = String(pieza).to_pascal_case()
			var parent_node: Node3D = holder if padre == "" else nodes[padre]
			var parent_abs: Vector3 = Vector3.ZERO if padre == "" else abs_pivot[padre]
			parent_node.add_child(pivot)
			pivot.position = abs_pivot[pieza] - parent_abs
			var mi := MeshInstance3D.new()
			mi.name = "Malla"
			mi.mesh = partes[pieza].mesh
			mi.position = -abs_pivot[pieza]
			pivot.add_child(mi)
			nodes[pieza] = pivot
			pending.erase(pieza)
	return nodes


## Añade a `anim` una pista de rotación (en grados, XYZ) para `node_path`.
static func pista_giro(anim: Animation, node_path: NodePath, claves: Array) -> void:
	var track := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(track, node_path)
	anim.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
	for k in claves:
		var grados: Vector3 = k[1]
		var q := Quaternion.from_euler(Vector3(deg_to_rad(grados.x), deg_to_rad(grados.y), deg_to_rad(grados.z)))
		anim.rotation_track_insert_key(track, k[0], q)


## Añade a `anim` una pista de posición para `node_path` (desplazamientos absolutos).
static func pista_pos(anim: Animation, node_path: NodePath, claves: Array) -> void:
	var track := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(track, node_path)
	anim.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
	for k in claves:
		anim.position_track_insert_key(track, k[0], k[1])
