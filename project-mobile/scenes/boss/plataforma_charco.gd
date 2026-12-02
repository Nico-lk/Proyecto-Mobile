extends StaticBody2D

const ATLAS: Texture2D = preload("res://assets/environment/Tileset/plataformas2.png")

const REGION := Rect2(2, 515, 218, 56)
const ESCALA := 0.6   # 1.0 = tamaño original, 0.5 = la mitad

var vida: float = 30.0
var _tiempo: float = 0.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0

	var sprite := Sprite2D.new()
	sprite.texture = ATLAS
	sprite.region_enabled = true
	sprite.region_rect = REGION
	sprite.scale = Vector2.ONE * ESCALA
	add_child(sprite)

	var tam := REGION.size * ESCALA
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(tam.x, 12.0 * ESCALA)
	forma.shape = rect
	forma.position.y = -tam.y * 0.5 + rect.size.y * 0.5   # pegada al borde superior
	forma.one_way_collision = true
	add_child(forma)


func _physics_process(delta: float) -> void:
	_tiempo += delta
	var resto := vida - _tiempo
	if resto <= 0.0:
		queue_free()
	elif resto < 2.0:
		modulate.a = 0.4 + 0.6 * absf(sin(_tiempo * 12.0))
