class_name Musica
extends Node
## Banda sonora del puerto: los temas de res://audio/musica rotan al azar sin
## repetir el anterior, con un silencio de 40–90 s entre uno y otro (como en
## Loch Morag). Entran y salen con fundido y bajan mientras el jugador espera
## la picada, para que el aviso se oiga claro.

const TEMAS := [
	preload("res://audio/musica/marea_de_la_manana.mp3"),
	preload("res://audio/musica/ultima_brasa.mp3"),
	preload("res://audio/musica/donde_descansa_la_luna.mp3"),
]

@export var volumen_db: float = -14.0
## Cuánto baja (dB) mientras se espera la picada o se tiene encima.
@export var bajada_pesca_db: float = 9.0
@export var pausa_min: float = 40.0
@export var pausa_max: float = 90.0
## Espera antes del primer tema (s).
@export var espera_inicial: float = 4.0
@export var fundido: float = 3.0

var reproductor: AudioStreamPlayer
var tema_actual: int = -1
var _bajada: float = 0.0  # 0 = normal, 1 = bajada del todo
var _bajar: bool = false
var _entrada: float = 0.0  # fundido de entrada/salida del tema (0..1)


func _ready() -> void:
	reproductor = AudioStreamPlayer.new()
	reproductor.name = "Reproductor"
	add_child(reproductor)
	reproductor.finished.connect(_al_terminar)
	var main := get_parent()
	if main and main.has_signal("fishing_changed"):
		main.fishing_changed.connect(_al_cambiar_pesca)
	_aplicar_volumen()
	_siguiente_tras(espera_inicial)


func _process(delta: float) -> void:
	_bajada = move_toward(_bajada, 1.0 if _bajar else 0.0, delta / 0.6)
	if reproductor.playing:
		var largo := reproductor.stream.get_length()
		var pos := reproductor.get_playback_position()
		# Fundido de entrada al empezar y de salida en los últimos segundos.
		_entrada = minf(pos / fundido, 1.0) * minf((largo - pos) / fundido, 1.0)
	_aplicar_volumen()


func _aplicar_volumen() -> void:
	var lineal := db_to_linear(volumen_db - bajada_pesca_db * _bajada) * clampf(_entrada, 0.0, 1.0)
	reproductor.volume_db = linear_to_db(maxf(lineal, 0.0001))


func _al_cambiar_pesca(estado: int) -> void:
	var main := get_parent()
	_bajar = estado == int(main.Fishing.WAITING) or estado == int(main.Fishing.BITE)


func _al_terminar() -> void:
	_entrada = 0.0
	_siguiente_tras(randf_range(pausa_min, pausa_max))


func _siguiente_tras(segundos: float) -> void:
	await get_tree().create_timer(segundos, false).timeout
	if not is_inside_tree():
		return
	var i := randi() % TEMAS.size()
	if i == tema_actual:
		i = (i + 1 + randi() % (TEMAS.size() - 1)) % TEMAS.size()
	tema_actual = i
	reproductor.stream = TEMAS[i]
	_entrada = 0.0
	_aplicar_volumen()
	reproductor.play()
