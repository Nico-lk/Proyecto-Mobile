extends CanvasLayer

var _label: Label
var _tween: Tween
var _visible: bool = false

func _ready() -> void:
	layer = 11
	_label = Label.new()
	_label.text = "◄ ¡SACUDÍ! ►"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 40)
	_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	_label.modulate.a = 0.0
	add_child(_label)

	get_viewport().size_changed.connect(_reubicar)
	_reubicar()

func _reubicar() -> void:
	var pantalla := get_viewport().get_visible_rect().size
	_label.size = Vector2(pantalla.x, 60.0)
	_label.position = Vector2(0.0, pantalla.y * 0.2)

func mostrar() -> void:
	if _visible:
		return
	_visible = true
	if _tween and _tween.is_valid():
		_tween.kill()
	_label.modulate.a = 1.0
	_tween = create_tween().set_loops()
	_tween.tween_property(_label, "scale", Vector2(1.15, 1.15), 0.2)
	_tween.tween_property(_label, "scale", Vector2.ONE, 0.2)
	_label.pivot_offset = _label.size * 0.5

func ocultar() -> void:
	if not _visible:
		return
	_visible = false
	if _tween and _tween.is_valid():
		_tween.kill()
	_label.scale = Vector2.ONE
	var t := create_tween()
	t.tween_property(_label, "modulate:a", 0.0, 0.2)
