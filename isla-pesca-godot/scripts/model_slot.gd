@tool
extends Node3D
## Hueco para el modelo visual de una pieza.
##
## Los hijos de este nodo son las formas primitivas provisionales.
## Arrastra tu .glb de Meshy a "Model" en el Inspector: las formas se ocultan
## y aparece tu modelo, también en el editor. La colisión es un nodo hermano
## (no hijo), así que el juego sigue funcionando igual.

const PREVIEW_META := &"meshy_model_instance"

## Tu archivo .glb (Godot lo importa como escena).
@export var model: PackedScene:
	set(value):
		model = value
		_apply()
## Escala del modelo (los .glb de Meshy suelen venir a otro tamaño).
@export var model_scale: float = 1.0:
	set(value):
		model_scale = value
		_apply()
## Desplazamiento del modelo respecto a este nodo.
@export var model_offset: Vector3 = Vector3.ZERO:
	set(value):
		model_offset = value
		_apply()
## Giro del modelo en grados.
@export var model_rotation_degrees: Vector3 = Vector3.ZERO:
	set(value):
		model_rotation_degrees = value
		_apply()

## Suaviza la textura del modelo para que se vea con colores más planos (estilo ilustración).
@export var soften_texture: bool = true:
	set(value):
		soften_texture = value
		_apply()
## Tamaño al que se reduce la textura: más chico = más suave y plano.
## Súbelo en modelos con detalles finos (ojos, letreros).
@export_range(16, 2048) var soften_size: int = 96:
	set(value):
		soften_size = value
		_apply()

var _instance: Node3D

static var _soft_materials := {}


func _ready() -> void:
	_apply()


func _apply() -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(_instance):
		_instance.queue_free()
		_instance = null
	for child in get_children():
		if child is Node3D and not child.has_meta(PREVIEW_META):
			child.visible = model == null
	if model == null:
		return
	var node := model.instantiate()
	if not node is Node3D:
		push_warning("%s: el modelo no es una escena 3D." % name)
		node.queue_free()
		return
	_instance = node
	_instance.set_meta(PREVIEW_META, true)
	_instance.name = "ModeloMeshy"
	add_child(_instance)  # sin owner: no se guarda dentro de la escena
	_instance.position = model_offset
	_instance.rotation_degrees = model_rotation_degrees
	_instance.scale = Vector3.ONE * model_scale
	if soften_texture:
		_soften(_instance)


## Reemplaza los materiales del modelo por copias mate con la textura reducida.
func _soften(root: Node) -> void:
	for mesh_instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(i)
			if not material is BaseMaterial3D:
				continue
			var key := "%d:%d" % [material.get_instance_id(), soften_size]
			var soft: BaseMaterial3D = _soft_materials.get(key)
			if soft == null:
				soft = material.duplicate()
				soft.roughness = 1.0
				soft.metallic = 0.0
				soft.metallic_specular = 0.15
				if soft.albedo_texture:
					soft.albedo_texture = _soft_texture(soft.albedo_texture)
				_soft_materials[key] = soft
			mesh_instance.set_surface_override_material(i, soft)


func _soft_texture(texture: Texture2D) -> Texture2D:
	var image := texture.get_image()
	if image == null:
		return texture
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	var size := mini(soften_size, image.get_width())
	image.resize(size, size, Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
