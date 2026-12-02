extends Area2D

@export var ancho: float = 320.0
@export var alto: float = 10
@export var duracion: float = 6.0
@export var dano_tick: int = 5
@export var intervalo: float = 0.5
@export var tiempo_expansion: float = 0.3   

var _dentro: Array[Node2D] = []
var _tiempo_tick: float = 0.0
var _edad: float = 0.0
var _ruido: PackedFloat32Array = []


func _ready() -> void:
	collision_layer = 0
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(ancho, alto)
	forma.shape = rect
	forma.position = Vector2(0.0, -12.0)
	rect.size = Vector2(ancho, 24.0)
	add_child(forma)

	# se expande al aparecer
	scale = Vector2(0.2, 1.0)
	create_tween().tween_property(self, "scale", Vector2.ONE, tiempo_expansion)
	
	


func _physics_process(delta: float) -> void:
	_edad += delta
	if _edad >= duracion:
		queue_free()
		return

	# se desvanece el último segundo
	modulate.a = clampf(duracion - _edad, 0.0, 1.0)

	_dentro = _dentro.filter(func(b): return is_instance_valid(b))
	if _dentro.is_empty():
		return

	_tiempo_tick += delta
	if _tiempo_tick >= intervalo:
		_tiempo_tick = 0.0
		for b in _dentro:
			if b.has_method("recibir_daño"):
				b.recibir_daño(dano_tick)

	if randf() < 0.04:
		var g := preload("res://scenes/boss/gota.tscn").instantiate()
		g.duracion = randf_range(0.4, 0.7)
		g.escala_inicial = randf_range(0.02, 0.05)
		g.velocidad = Vector2(randf_range(-10.0, 10.0), randf_range(-50.0, -20.0))
		g.gravedad = 0.0
		get_tree().current_scene.add_child(g)
		g.global_position = global_position + Vector2(randf_range(-ancho * 0.4, ancho * 0.4), -alto * 0.3)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body not in _dentro:
		_dentro.append(body)
		_tiempo_tick = intervalo      # primer tick inmediato


func _on_body_exited(body: Node2D) -> void:
	_dentro.erase(body)
	

func _ready_forma() -> void:
	_ruido.resize(28)
	for i in 28:
		_ruido[i] = randf_range(0.85, 1.15)


func _draw() -> void:
	if _ruido.is_empty():
		_ruido.resize(24)
		for i in 24:
			_ruido[i] = randf_range(0.7, 1.15)

	# mancha principal: tira muy baja, apoyada en y = 0
	var cuerpo := PackedVector2Array()
	for i in 25:
		var a := PI * i / 24.0
		var h := pow(sin(a), 0.5) * alto * _ruido[mini(i, 23)]
		cuerpo.append(Vector2(-cos(a) * ancho * 0.5, -h))
	# vuelve por el suelo en línea recta
	cuerpo.append(Vector2(ancho * 0.5, 0.0))
	cuerpo.append(Vector2(-ancho * 0.5, 0.0))
	draw_colored_polygon(cuerpo, Color(0.25, 0.7, 0.12, 0.95))

	# franja más clara arriba, finita
	var brillo := PackedVector2Array()
	for i in 25:
		var a := PI * i / 24.0
		var h := pow(sin(a), 0.5) * alto * 0.55
		brillo.append(Vector2(-cos(a) * ancho * 0.38, -h - alto * 0.15))
	for i in range(24, -1, -1):
		var a := PI * i / 24.0
		var h := pow(sin(a), 0.5) * alto * 0.2
		brillo.append(Vector2(-cos(a) * ancho * 0.38, -h))
	draw_colored_polygon(brillo, Color(0.5, 0.95, 0.3, 0.8))
