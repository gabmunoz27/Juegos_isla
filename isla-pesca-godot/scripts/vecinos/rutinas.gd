class_name Rutinas
extends Node3D
## Coordina a los vecinos del puerto: juego del niño y el perro, perchas de
## las gaviotas, reacciones a la venta y a los vuelos, y los marcadores de
## las rutas (nodo hijo `Rutas`).
##
## Todo el estado vive en este nodo: al recargar la escena no quedan
## pelotas duplicadas ni perchas reservadas.

signal venta(cantidad: int)

@export var main_path: NodePath = ^".."
## Pausa mínima entre dos huidas de gaviota provocadas por el perro.
@export var pausa_reaccion_gaviota: float = 25.0
## Para pruebas: el perro no alcanza la próxima pelota.
@export var forzar_fallo_perro: bool = false

var main: Node
var jugador: Node3D
var pelota: Pelota
var nino: Node3D
var perro: Node3D
var abuelo: Node3D

# Juego de pelota (estado compartido, una sola pelota).
var nino_listo: bool = false
var invitado: bool = false
var lanzada: bool = false
var devuelta: bool = false
var destino_lanzamiento: Vector3 = Vector3.ZERO
var punto_entrega: Vector3 = Vector3.ZERO
var perro_fallo: bool = false

# Perchas: Marker3D -> gaviota que la ocupa o la tiene reservada.
var reservas: Dictionary = {}
var _ultima_huida: float = -1e9
var gaviotas_en_vuelo: Array[Node3D] = []


func _ready() -> void:
	main = get_node_or_null(main_path)
	if main:
		jugador = main.get_node_or_null("Player")
		if main.has_signal("sold"):
			main.sold.connect(func(n: int) -> void: venta.emit(n))
	pelota = get_node_or_null("Pelota")
	nino = get_node_or_null("Nino")
	perro = get_node_or_null("Perro")
	abuelo = get_node_or_null("Abuelo")
	_poner_oyente.call_deferred()
	for h in get_children():
		if h is Habitante:
			h.rutinas = self
			if h is Vecino:
				h.jugador = jugador


func punto(ruta: String) -> Marker3D:
	return get_node("Rutas/" + ruta) as Marker3D


func puntos(ruta: String, nombres: PackedStringArray) -> Array:
	var out: Array = []
	for n in nombres:
		out.append(punto(ruta + "/" + n))
	return out


## ¿El jugador está pescando? (no se ladra encima de la señal de picada)
func pesca_en_curso() -> bool:
	return main != null and "state" in main and int(main.state) != 0


# --- Juego de pelota ---------------------------------------------------------

func empezar_ronda() -> void:
	invitado = false
	lanzada = false
	devuelta = false
	perro_fallo = false


func terminar_juego() -> void:
	nino_listo = false
	invitado = false
	lanzada = false


# --- Perchas de las gaviotas --------------------------------------------------

func perchas() -> Array:
	return get_node("Perchas").get_children()


func libre(percha: Node) -> bool:
	return not reservas.has(percha)


func reservar(percha: Node, gaviota: Node) -> bool:
	if reservas.has(percha) and reservas[percha] != gaviota:
		return false
	reservas[percha] = gaviota
	return true


func liberar(percha: Node, gaviota: Node) -> void:
	if reservas.get(percha) == gaviota:
		reservas.erase(percha)


func puede_huir() -> bool:
	return Time.get_ticks_msec() / 1000.0 - _ultima_huida > pausa_reaccion_gaviota


func marcar_huida() -> void:
	_ultima_huida = Time.get_ticks_msec() / 1000.0


## La cámara ortográfica está a 60 m del puerto: el sonido 3D (ladridos) se
## escucha desde un oyente cercano al foco, con la misma orientación.
func _poner_oyente() -> void:
	if main == null:
		return
	var cam := main.get_node_or_null("Camera3D") as Camera3D
	if cam == null:
		return
	var oyente := AudioListener3D.new()
	oyente.name = "Oyente"
	add_child(oyente)
	var foco: Vector3 = main.get("camera_focus") if main.get("camera_focus") != null else Vector3.ZERO
	oyente.global_transform = Transform3D(cam.global_basis, foco + cam.global_basis.z * 12.0)
	oyente.make_current()
