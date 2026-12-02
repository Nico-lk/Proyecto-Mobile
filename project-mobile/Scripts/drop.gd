extends Area2D

const TAMANO := 56.0
const TEX_ALA := preload("res://assets/sprites/Drops/alas.png")
const TEX_COLMILLO := preload("res://assets/sprites/Drops/colmillo.png")
const TEX_NUCLEO := preload("res://assets/sprites/Drops/nucleo.png")

var tipo: String = "ala"
var cantidad: int = 1
var velocidad: Vector2 = Vector2.ZERO

@export var gravedad: float = 700.0
@export var radio_iman: float = 440.0
@export var vel_iman: float = 420.0
@export var vida: float = 12.0

var _jugador: Node2D = null
var _iman: bool = false
var _tiempo: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var piso: RayCast2D = $Piso

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_jugador = get_tree().get_first_node_in_group("player")
	velocidad = Vector2(randf_range(-120.0, 120.0), randf_range(-260.0, -140.0))
	_poner_textura()

func _poner_textura() -> void:
	var textura: Texture2D = TEX_ALA
	match tipo:
		"colmillo":
			textura = TEX_COLMILLO
		"nucleo":
			textura = TEX_NUCLEO

	sprite.texture = textura
	var lado := maxf(textura.get_width(), textura.get_height())
	if lado > 0.0:
		sprite.scale = Vector2.ONE * (TAMANO / lado)

func _physics_process(delta: float) -> void:
	vida -= delta
	if vida <= 0.0:
		queue_free()
		return

	_tiempo += delta
	sprite.position.y = sin(_tiempo * 4.0) * 3.0

	if _jugador and is_instance_valid(_jugador):
		if global_position.distance_to(_jugador.global_position) < radio_iman:
			_iman = true

	if _iman and _jugador and is_instance_valid(_jugador):
		var dir := (_jugador.global_position - global_position).normalized()
		global_position += dir * vel_iman * delta
		return

	if not piso.is_colliding():
		velocidad.y += gravedad * delta
	velocidad.x = move_toward(velocidad.x, 0.0, 200.0 * delta)
	global_position += velocidad * delta

	piso.force_raycast_update()
	if piso.is_colliding():
		velocidad = Vector2.ZERO

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		Progreso.agregar_parte(tipo, cantidad)
		AvisoDrops.mostrar("+%d %s" % [cantidad, Progreso.NOMBRES_PARTES[tipo]])
		queue_free()
