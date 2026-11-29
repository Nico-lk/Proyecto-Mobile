extends Area2D

const EscenaGota := preload("res://scenes/boss/gota.tscn")
const EscenaCharco := preload("res://scenes/boss/charco.tscn")

@export var gravedad: float = 900.0
@export var tiempo_vuelo: float = 1.1
@export var dano_impacto: int = 20          # si te pega en el aire
@export var tiempo_mecha: float = 1.2       # segundos pegada antes de explotar
@export var radio_explosion: float = 180.0
@export var dano_explosion: int = 30
@export var offset_charco: float = 40.0     # distancia del centro de la bola al suelo

var velocidad: Vector2 = Vector2.ZERO
var _estado: int = 0          # 0 = volando, 1 = pegada, 2 = explotada
var _golpeo_jugador: bool = false
var _vida: float = 8.0        # seguridad: si nunca toca nada, desaparece

@onready var sprite: Sprite2D = $Sprite2D
@onready var sonido_impacto: AudioStreamPlayer2D = get_node_or_null("SonidoImpacto")


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if sprite.material:
		sprite.material = sprite.material.duplicate()


# Se llama desde el boss después de ponerla en posición
func lanzar(hacia_x: float) -> void:
	var dx := hacia_x - global_position.x
	velocidad.x = clampf(dx / tiempo_vuelo, -500.0, 500.0)
	velocidad.y = -350.0


func _physics_process(delta: float) -> void:
	if _estado != 0:
		return
	velocidad.y += gravedad * delta
	global_position += velocidad * delta
	sprite.rotation += delta * 3.0
	_vida -= delta
	if _vida <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _estado != 0:
		return
	if body.is_in_group("player"):
		if not _golpeo_jugador and body.has_method("recibir_daño"):
			_golpeo_jugador = true
			body.recibir_daño(dano_impacto)
		return                       # el jugador no la frena
	if body.is_in_group("enemigos"):
		return
	_pegarse()                       # cualquier otra cosa = suelo o pared


func _pegarse() -> void:
	_estado = 1
	velocidad = Vector2.ZERO
	sprite.rotation = 0.0
	queue_redraw()                   # dibuja el radio de la explosión

	# se aplasta contra el suelo
	var base := sprite.scale
	var squash := create_tween()
	squash.tween_property(sprite, "scale", base * Vector2(1.3, 0.75), 0.15)

	# parpadea como aviso
	var pulsos := int(tiempo_mecha / 0.2)
	var aviso := create_tween().set_loops(pulsos)
	aviso.tween_property(sprite, "modulate", Color(2.0, 2.0, 1.2), 0.1)
	aviso.tween_property(sprite, "modulate", Color.WHITE, 0.1)

	await get_tree().create_timer(tiempo_mecha).timeout
	if not is_inside_tree():
		return
	_explotar()


func _draw() -> void:
	if _estado == 1:
		draw_circle(Vector2.ZERO, radio_explosion, Color(1.0, 0.2, 0.2, 0.15))


func _explotar() -> void:
	_estado = 2
	queue_free()
	var pos := global_position
	var escena := get_tree().current_scene

	# daño en área
	var jugador := get_tree().get_first_node_in_group("player")
	if jugador and jugador.has_method("recibir_daño"):
		if jugador.global_position.distance_to(pos) <= radio_explosion:
			jugador.recibir_daño(dano_explosion)

	# sonido que sigue sonando aunque la bola desaparezca
	if sonido_impacto and sonido_impacto.stream:
		sonido_impacto.reparent(escena, true)
		sonido_impacto.play()
		sonido_impacto.finished.connect(sonido_impacto.queue_free)

	# salpicadura
	for i in 24:
		var gota := EscenaGota.instantiate()
		var dir := Vector2.from_angle(randf_range(0.0, TAU))
		gota.duracion = randf_range(0.4, 0.8)
		gota.escala_inicial = randf_range(0.06, 0.16)
		gota.velocidad = dir * randf_range(150.0, 450.0) + Vector2(0.0, -150.0)
		gota.gravedad = 900.0
		escena.add_child(gota)
		gota.global_position = pos + dir * randf_range(0.0, 30.0)

	# charco en el suelo
	var charco := EscenaCharco.instantiate()
	escena.add_child(charco)
	charco.global_position = _punto_suelo(pos)
	
func _punto_suelo(desde: Vector2) -> Vector2:
	var espacio := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(
		desde + Vector2(0.0, -20.0),
		desde + Vector2(0.0, 400.0))
	q.collision_mask = 1                 # capa del suelo/plataformas: ajustala
	q.exclude = [get_rid()]
	var r := espacio.intersect_ray(q)
	if r:
		return r.position + Vector2(0.0, 6.0)
	return desde + Vector2(0.0, offset_charco)   # si no encuentra, usa el valor viejo
