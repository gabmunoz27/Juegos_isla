extends SceneTree

var juego
var errores := 0
var sueltas := 0

func _initialize():
	call_deferred("probar")

func contar_suelta():
	sueltas += 1

func pulsar():
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	root.push_input(e, true)
	e.pressed = false
	root.push_input(e, true)

func estado():
	return juego.Fishing.find_key(juego.state)

func esperar(nombre: String):
	for i in 900:
		if estado() == nombre:
			return true
		await physics_frame
	return false

func verificar(ok: bool, caso: String):
	print(("OK " if ok else "FALLO ") + caso)
	if not ok:
		errores += 1

func probar():
	change_scene_to_file("res://scenes/pueblo.tscn")
	await scene_changed
	juego = current_scene
	juego.min_wait = 0.6
	juego.max_wait = 0.6
	juego.player.global_position = juego.fishing_spot.global_position + Vector3.UP * 0.25
	for i in 20: await physics_frame
	juego.player.line_released.connect(contar_suelta)
	Input.action_press("move_right")
	for i in 4: await physics_frame
	pulsar()
	pulsar()
	var punta_inicial: Vector3 = juego.player.rod_tip_position()
	for i in 12: await physics_frame
	Input.action_release("move_right")
	verificar(sueltas == 0, "el lance iniciado al caminar conserva la preparación")
	verificar(juego.player.rod_tip_position().distance_to(punta_inicial) > 0.1, "la punta acompaña el brazo")
	verificar(await esperar("WAITING"), "lance hasta el agua")
	verificar(sueltas == 1, "una única suelta tras preparar el lance")
	pulsar()
	verificar(await esperar("IDLE"), "recuperación al tirar temprano")
	verificar(juego.fish == 0, "tirón temprano sin premio")
	for i in 90: await physics_frame
	pulsar()
	verificar(await esperar("BITE"), "segundo lance con picada")
	verificar(await esperar("IDLE"), "expiración de la picada")
	verificar(juego.fish == 0, "sin premio tras expiración")
	for i in 90: await physics_frame
	pulsar()
	verificar(await esperar("BITE"), "tercera picada")
	pulsar()
	pulsar()
	verificar(await esperar("IDLE"), "recogida terminada")
	for i in 90: await physics_frame
	verificar(juego.fish == 1 and juego.player.can_move, "un solo pez y movimiento disponible")
	juego.player.global_position = juego.sell_spot.global_position + Vector3.UP * 0.25
	for i in 10: await physics_frame
	pulsar()
	verificar(juego.fish == 0 and juego.coins == juego.coins_per_fish, "venta del pez")
	quit(1 if errores else 0)
