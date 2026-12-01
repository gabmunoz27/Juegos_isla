class_name Hud
extends CanvasLayer
## Interfaz: peces, monedas, acción disponible, avisos y fin de jornada.

const CREAM := Color(0.99, 0.95, 0.88)
const INK := Color(0.16, 0.08, 0.1)
const PEACH := Color(0.96, 0.66, 0.55)

var _counts: Label
var _action: Label
var _message: Label
var _banner: PanelContainer
var _message_tween: Tween
var _action_tween: Tween


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Arriba a la izquierda: peces y monedas.
	var counts_panel := _panel(Color(0.1, 0.18, 0.22, 0.72))
	counts_panel.position = Vector2(24, 20)
	root.add_child(counts_panel)
	_counts = _label(26)
	counts_panel.add_child(_counts)

	# Abajo al centro: la acción disponible.
	var action_box := CenterContainer.new()
	action_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	action_box.offset_top = -110
	action_box.offset_bottom = -40
	action_box.offset_left = -400
	action_box.offset_right = 400
	root.add_child(action_box)
	var action_panel := _panel(Color(0.1, 0.18, 0.22, 0.8))
	action_box.add_child(action_panel)
	_action = _label(24)
	action_panel.add_child(_action)

	# Aviso breve encima de la acción.
	_message = _label(22)
	_message.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_message.offset_top = -160
	_message.offset_bottom = -120
	_message.offset_left = -400
	_message.offset_right = 400
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_color_override("font_color", PEACH)
	_message.modulate.a = 0.0
	root.add_child(_message)

	# Cartel de fin de jornada.
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	_banner = _panel(Color(0.97, 0.9, 0.8, 0.96), 36)
	_banner.visible = false
	center.add_child(_banner)
	var banner_box := VBoxContainer.new()
	banner_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner.add_child(banner_box)
	var title := _label(52)
	title.text = "Jornada completada"
	title.add_theme_color_override("font_color", Color(0.6, 0.25, 0.18))
	title.add_theme_color_override("font_outline_color", CREAM)
	banner_box.add_child(title)
	var subtitle := _label(22)
	subtitle.text = "Puedes seguir pescando."
	subtitle.add_theme_color_override("font_color", INK)
	subtitle.add_theme_constant_override("outline_size", 0)
	banner_box.add_child(subtitle)


func set_counts(fish: int, coins: int, goal: int) -> void:
	_counts.text = "Peces: %d     Monedas: %d / %d" % [fish, coins, goal]


func set_action(text: String) -> void:
	_action.text = text


func show_message(text: String) -> void:
	_message.text = text
	if _message_tween:
		_message_tween.kill()
	_message.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(1.8)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.5)


## Pulso en la acción cuando pica un pez.
func flash_action() -> void:
	if _action_tween:
		_action_tween.kill()
	_action.scale = Vector2.ONE
	_action.pivot_offset = _action.size / 2.0
	_action_tween = create_tween()
	_action_tween.tween_property(_action, "scale", Vector2(1.25, 1.25), 0.1)
	_action_tween.tween_property(_action, "scale", Vector2.ONE, 0.25)


func show_day_complete() -> void:
	_banner.visible = true
	_banner.modulate.a = 0.0
	_banner.scale = Vector2(0.8, 0.8)
	_banner.pivot_offset = _banner.size / 2.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_banner, "modulate:a", 1.0, 0.4)
	tween.tween_property(_banner, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", CREAM)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _panel(color: Color, padding: int = 14) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(14)
	box.content_margin_left = padding + 6
	box.content_margin_right = padding + 6
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel
