extends SceneTree
## Captura a la frutera saludando desde la cámara jugable.
var main: Node
var fr: Node3D
var cam: Camera3D

func _initialize() -> void:
	_run.call_deferred()

func _ojo(p: Vector3, excl: Array) -> String:
	var space := cam.get_world_3d().direct_space_state
	var desde := p + cam.global_basis.z * 50.0
	var q := PhysicsRayQueryParameters3D.create(desde, p)
	q.exclude = excl
	var r := space.intersect_ray(q)
	if r.is_empty():
		return "visible"
	return "tapado por " + str(r.collider.name)

func _run() -> void:
	var tag := OS.get_environment("TAG")
	main = load("res://scenes/pueblo.tscn").instantiate()
	root.add_child(main)
	await process_frame
	cam = main.get_node("Camera3D")
	fr = main.find_child("Frutera", true, false)
	var pl: Node3D = main.get_node("Player")
	pl.global_position = Vector3(2.0, pl.global_position.y, 3.0)
	for i in 120: await physics_frame
	var ss: Node3D = main.get_node("Markers/SellSpot")
	pl.global_position = ss.global_position + Vector3(0, 0.1, 0.6)
	var n := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 9000:
		await process_frame
		if fr.accion_actual == &"Wave_One_Hand" and n < 8:
			for k in 18: await process_frame
			var img := root.get_texture().get_image()
			img.save_png("res://_tmp/frutera_%s_%d.png" % [tag, n])
			var cuerpo: Array = [fr.get_rid(), pl.get_rid()]
			for b in ["RightHand", "LeftHand", "Head", "Hips"]:
				var p: Vector3 = fr.hueso_global(b)
				print("%s %d %s pantalla=%s %s" % [tag, n, b, cam.unproject_position(p), _ojo(p, cuerpo)])
			n += 1
	print("pos frutera ", fr.global_position, " rot ", fr.rotation_degrees.y)
	quit()
