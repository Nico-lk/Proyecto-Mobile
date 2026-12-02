extends StaticBody2D

var ancho: float = 150.0
var grosor: float = 16.0
var vida: float = 30.0
var _edad: float = 0.0


func _ready() -> void:
	collision_layer = 1      
	collision_mask = 0
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(ancho, grosor)
	forma.shape = rect
	forma.one_way_collision = true     # se puede saltar desde abajo
	add_child(forma)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_edad += delta
	var resto := vida - _edad
	if resto <= 0.0:
		queue_free()
	elif resto < 2.0:
		modulate.a = 0.4 + 0.6 * absf(sin(_edad * 12.0))   # parpadea antes de irse


func _draw() -> void:
	var r := Rect2(-ancho * 0.5, -grosor * 0.5, ancho, grosor)
	draw_rect(r, Color(0.2, 0.45, 0.15))
	draw_rect(Rect2(r.position, Vector2(ancho, 4.0)), Color(0.55, 1.0, 0.35))
