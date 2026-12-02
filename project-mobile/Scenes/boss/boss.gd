extends CharacterBody2D

signal boss_muerto

const EscenaVomito := preload("res://scenes/boss/vomito.tscn")
const EscenaGota := preload("res://scenes/boss/gota.tscn")
const EscenaBicho := preload("res://scenes/enemy/enemy.tscn")
const EscenaBola := preload("res://scenes/boss/bola_gigante.tscn")
const EscenaCharco := preload("res://scenes/boss/charco.tscn")                
const PlataformaCharco := preload("res://scenes/boss/plataforma_charco.gd")     


const ATAQUES_POR_DESCANSO: int = 10
const DURACION_DESCANSO: float = 2.0
const PLATAFORMAS := [Vector2(-270, 80), Vector2(-90, 140), Vector2(90, 80), Vector2(270, 140)]

@export var velocidad: float = 120.0
@export var vida_maxima: int = 1000
@export var dano_vomito: int = 15
@export var vomitos_rafaga: int = 5
@export var pausa_rafaga: float = 0.2
@export var prob_rafaga: float = 0.3
@export_range(0.0, 90.0) var abanico_grados: float = 50.0   
@export_range(0.0, 20.0) var ruido_grados: float = 6.0 
@export var umbral_fase2: float = 0.66
@export var umbral_fase3: float = 0.33
@export var multiplicador_fase2: float = 1.3
@export var multiplicador_fase3: float = 1.8
@export var prob_rafaga_fase2: float = 0.5
@export var prob_rafaga_fase3: float = 0.7
@export var vomitos_rafaga_fase3: int = 7
@export var umbral_inundacion: float = 0.30
@export var centro_x_arena: float = 390.0
@export var ancho_arena: float = 780.0
@export var duracion_inundacion: float = 30.0


var vida_actual: int
var jugador: Node2D = null
var atacando: bool = false
var brillando: bool = false
var _muriendo: bool = false
var _descansando: bool = false
var _ataques: int = 0
var _tween_descanso: Tween = null
var _espera_base: float
var _fase: int = 1
var _cambiando_fase: bool = false
var _velocidad_base: float
var _inundo: bool = false
var _inundando: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var punto_vomito: Marker2D = $PuntoVomito
@onready var timer_ataque: Timer = $TimerAtaque
@onready var sonido_grito: AudioStreamPlayer2D = $SonidoGrito
@onready var sonido_escupitajo: AudioStreamPlayer2D = $SonidoEscupitajo
@onready var sonido_aleteo: AudioStreamPlayer2D = $SonidoAleteo
@onready var sonido_explosion: AudioStreamPlayer2D = $SonidoExplosion

func _ready() -> void:
	vida_actual = vida_maxima
	_velocidad_base = velocidad
	add_to_group("enemigos")

	var jugadores = get_tree().get_nodes_in_group("player")
	if not jugadores.is_empty():
		jugador = jugadores[0]

	timer_ataque.timeout.connect(_on_timer_ataque_timeout)
	_espera_base = timer_ataque.wait_time

	_aleteo(true)
	_brillar_aparicion()

# sonidos
func _sonar(reproductor: AudioStreamPlayer2D) -> void:
	if reproductor and reproductor.stream:
		reproductor.play()

func _aleteo(encender: bool) -> void:
	if sonido_aleteo == null or sonido_aleteo.stream == null:
		return
	if encender:
		if not sonido_aleteo.playing:
			sonido_aleteo.play()
	elif sonido_aleteo.playing:
		sonido_aleteo.stop()

# suena aunque esta parte desaparezca
func _sonar_aparte(reproductor: AudioStreamPlayer2D) -> void:
	if reproductor == null or reproductor.stream == null:
		return
	reproductor.reparent(get_tree().current_scene, true)
	reproductor.play()
	reproductor.finished.connect(reproductor.queue_free)

func _brillar_aparicion() -> void:
	brillando = true
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(5, 5, 5, 1), 0.2)
	tween.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.3)
	tween.tween_callback(_gritar)

# grito de inicio de pelea
func _gritar() -> void:
	sprite.speed_scale = 1.0
	_cambiar_animacion(&"ataque")
	_sonar(sonido_grito)
	await get_tree().create_timer(2.0).timeout
	if _muriendo or not is_inside_tree():
		return
	sprite.speed_scale = 1.0
	_cambiar_animacion(&"vuelo")
	_ataques = 0
	brillando = false

func _physics_process(delta: float) -> void:
	if not jugador or not is_instance_valid(jugador):
		return
		
	# movimiento suave flotando hacia el jugador en x
	var target_x = jugador.global_position.x
	global_position.x = move_toward(global_position.x, target_x, velocidad * delta)
	
	# mirar hacia el jugador
	if jugador.global_position.x < global_position.x:
		sprite.flip_h = true
		punto_vomito.position.x = -abs(punto_vomito.position.x)
	else:
		sprite.flip_h = false
		punto_vomito.position.x = abs(punto_vomito.position.x)

func _on_timer_ataque_timeout() -> void:
	if atacando or brillando or _muriendo or _descansando or _cambiando_fase or _inundando:
		return
	if _ataques >= ATAQUES_POR_DESCANSO:
		_descansar()
		return

	var prob := prob_rafaga
	if _fase == 2: prob = prob_rafaga_fase2
	elif _fase == 3: prob = prob_rafaga_fase3
	
	if _fase == 3 and randf() < 0.25:
		_atacar_bola()
		return

	if randf() < prob:
		_atacar_rafaga()
	else:
		_atacar()

func _atacar() -> void:
	atacando = true
	_ataques += 1

	if _fase == 2 and _ataques % 4 == 0:
		_invocar_bichos()

	sprite.speed_scale = 2.5
	_cambiar_animacion(&"ataque")

	await get_tree().create_timer(0.45).timeout
	if _muriendo or not is_inside_tree():
		return
	_lanzar_vomito()

	await get_tree().create_timer(0.55).timeout
	if _muriendo or not is_inside_tree():
		return
	sprite.speed_scale = 1.0
	_cambiar_animacion(&"vuelo")
	atacando = false
	
func _lanzar_vomito(desvio: float = 0.0, seguir: bool = true) -> void:
	if not jugador or not is_instance_valid(jugador):
		return
	var vomito = EscenaVomito.instantiate()
	vomito.dano = dano_vomito
	var dir := (jugador.global_position - punto_vomito.global_position).normalized()
	vomito.direccion = dir.rotated(desvio)
	if not seguir:
		vomito.tiempo_seguimiento = 0.0
	get_tree().current_scene.add_child(vomito)
	vomito.global_position = punto_vomito.global_position
	_sonar(sonido_escupitajo)

func _atacar_rafaga() -> void:
	atacando = true
	_ataques += 1
	sprite.speed_scale = 2.5
	_cambiar_animacion(&"ataque")

	await get_tree().create_timer(0.45).timeout

	var abanico := deg_to_rad(abanico_grados)
	var ruido := deg_to_rad(ruido_grados)
	var cantidad := vomitos_rafaga_fase3 if _fase == 3 else vomitos_rafaga
	for i in cantidad:
		if _muriendo or not is_inside_tree():
			return
		var t := 0.5 if cantidad == 1 else float(i) / (cantidad - 1)
		var desvio := lerpf(-abanico * 0.5, abanico * 0.5, t) + randf_range(-ruido, ruido)
		_lanzar_vomito(desvio, false)
		await get_tree().create_timer(pausa_rafaga).timeout

	if _muriendo or not is_inside_tree():
		return
	sprite.speed_scale = 1.0
	_cambiar_animacion(&"vuelo")
	atacando = false
	
func _atacar_bola() -> void:
	atacando = true
	_ataques += 1
	sprite.speed_scale = 2.5
	_cambiar_animacion(&"ataque")

	await get_tree().create_timer(0.45).timeout
	if _muriendo or not is_inside_tree():
		return

	if jugador and is_instance_valid(jugador):
		var b = EscenaBola.instantiate()
		get_tree().current_scene.add_child(b)
		b.global_position = punto_vomito.global_position
		b.lanzar(jugador.global_position.x)
		_sonar(sonido_escupitajo)

	await get_tree().create_timer(0.55).timeout
	if _muriendo or not is_inside_tree():
		return
	sprite.speed_scale = 1.0
	_cambiar_animacion(&"vuelo")
	atacando = false
	
func _invocar_bichos() -> void:
	for i in 2:
		var b = EscenaBicho.instantiate()
		get_tree().current_scene.add_child(b)
		b.global_position = global_position + Vector2(randf_range(-200, 200), randf_range(-80, 80))

func _cambiar_fase(nueva: int) -> void:
	_fase = nueva
	_cambiando_fase = true
	var mult := multiplicador_fase2 if nueva == 2 else multiplicador_fase3
	timer_ataque.wait_time = _espera_base / mult
	velocidad = _velocidad_base * (1.0 + 0.25 * (nueva - 1))

	if _tween_descanso and _tween_descanso.is_valid():
		_tween_descanso.kill()
	_descansando = false

	sprite.speed_scale = 1.0
	_cambiar_animacion(&"ataque")
	_sonar(sonido_grito)

	var t := create_tween()
	t.tween_property(sprite, "modulate", Color(0.0, 0.687, 0.0, 1.0), 0.15)
	t.tween_property(sprite, "modulate", Color(0.009, 0.585, 0.329, 1.0), 0.3)

	await get_tree().create_timer(1.5).timeout
	if _muriendo or not is_inside_tree():
		return
	_cambiar_animacion(&"vuelo")
	_cambiando_fase = false


# descanso cada cierta cantidad de ataques, se pone rojo y no ataca
func _descansar() -> void:
	_descansando = true
	_ataques = 0
	sprite.speed_scale = 1.0
	_cambiar_animacion(&"vuelo")

	#_tween_descanso = create_tween().set_loops()
	#_tween_descanso.tween_property(sprite, "modulate", Color(1, 0.12, 0.12, 1), 0.3)
	#_tween_descanso.tween_property(sprite, "modulate", Color(1, 0.45, 0.4, 1), 0.3)

	await get_tree().create_timer(DURACION_DESCANSO).timeout
	if _muriendo:
		return
	if _tween_descanso and _tween_descanso.is_valid():
		_tween_descanso.kill()
	sprite.modulate = Color(1, 1, 1, 1)
	_descansando = false

# cambia de animacion con un fundido
func _cambiar_animacion(anim: StringName) -> void:
	if not sprite.sprite_frames.has_animation(anim):
		return
	_aleteo(anim == &"vuelo")
	var t := create_tween()
	t.tween_property(sprite, "modulate:a", 0.5, 0.07)
	t.tween_callback(func() -> void: sprite.play(anim))
	t.tween_property(sprite, "modulate:a", 1.0, 0.13)

func recibir_daño(cant: int) -> void:
	if _muriendo:
		return
	vida_actual -= cant
	if vida_actual <= 0:
		_morir()
		return
	var ratio := float(vida_actual) / vida_maxima
	if _fase == 1 and ratio <= umbral_fase2:
		_cambiar_fase(2)
	elif _fase == 2 and ratio <= umbral_fase3:
		_cambiar_fase(3)
	if not _inundo and ratio <= umbral_inundacion:
		_inundar()
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1, 0.2, 0.2), 0.1)
	tween.tween_property(sprite, "modulate", Color(1, 1, 1), 0.1)


func _morir() -> void:
	if _muriendo:
		return
	_muriendo = true
	get_tree().call_group("inundacion", "queue_free")
	timer_ataque.stop()
	set_physics_process(false)
	_aleteo(false)
	$CollisionShape2D.set_deferred("disabled", true)
	call_deferred("remove_from_group", "enemigos")
	if _tween_descanso and _tween_descanso.is_valid():
		_tween_descanso.kill()
	_sonar_aparte(sonido_explosion)
	Progreso.agregar_parte("nucleo", 3)
	Progreso.guardar()
	AvisoDrops.mostrar("+3 Núcleos", Color(1.0, 0.85, 0.2))

	var escena := get_tree().current_scene

	# explosion de gotas que salen despedidas desde todo el cuerpo
	for i in 30:
		var gota := EscenaGota.instantiate()
		var dir := Vector2.from_angle(randf_range(0.0, TAU))
		gota.duracion = randf_range(0.7, 1.4)
		gota.escala_inicial = randf_range(0.06, 0.22)
		gota.velocidad = dir * randf_range(180.0, 620.0)
		gota.gravedad = 600.0
		escena.add_child(gota)
		gota.global_position = global_position + dir * randf_range(30.0, 220.0)

	# gotas gigantes en el centro de la explosion
	for i in 3:
		var gota := EscenaGota.instantiate()
		gota.duracion = randf_range(0.5, 0.9)
		gota.escala_inicial = randf_range(0.35, 0.6)
		gota.velocidad = Vector2.ZERO
		gota.gravedad = 0.0
		escena.add_child(gota)
		gota.global_position = global_position \
				+ Vector2(randf_range(-60.0, 60.0), randf_range(-60.0, 60.0))

	# flash del cuerpo
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color(2.5, 3.0, 1.6, 1.0), 0.12)
	t.parallel().tween_property(sprite, "scale", sprite.scale * 1.12, 0.12)
	t.tween_property(sprite, "modulate:a", 0.0, 0.9)
	t.parallel().tween_property(sprite, "scale", sprite.scale * 1.45, 0.9)

	await get_tree().create_timer(2.0).timeout
	boss_muerto.emit()
	queue_free()

func _y_suelo() -> float:
	var q := PhysicsRayQueryParameters2D.create(
		Vector2(centro_x_arena, global_position.y),
		Vector2(centro_x_arena, global_position.y + 2500.0))
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	if r:
		return r.position.y
	return jugador.global_position.y + 60.0   # plan B


func _inundar() -> void:
	_inundo = true
	_inundando = true

	# espera a que termine el ataque en curso
	while atacando:
		if _muriendo:
			return
		await get_tree().process_frame
	atacando = true

	if _tween_descanso and _tween_descanso.is_valid():
		_tween_descanso.kill()
	_descansando = false
	sprite.speed_scale = 1.0
	_cambiar_animacion(&"ataque")
	_sonar(sonido_grito)

	# el jugador tiene 1 segundo para prepararse
	await get_tree().create_timer(1.0).timeout
	if _muriendo or not is_inside_tree():
		return

	var escena := get_tree().current_scene
	var y_suelo := _y_suelo()

	# charco que cubre todo el piso y crece desde el centro
	var c = EscenaCharco.instantiate()
	c.ancho = ancho_arena
	c.duracion = duracion_inundacion
	c.tiempo_expansion = 1.5
	c.add_to_group("inundacion")
	escena.add_child(c)
	c.global_position = Vector2(centro_x_arena, y_suelo + 4.0)

	# plataformas que emergen del charco
	for datos in PLATAFORMAS:
		var p = PlataformaCharco.new()
		p.vida = duracion_inundacion
		p.add_to_group("inundacion")
		escena.add_child(p)
		p.modulate.a = 0.0
		p.global_position = Vector2(centro_x_arena + datos.x, y_suelo + 10.0)
		var t := p.create_tween()
		t.tween_property(p, "global_position:y", y_suelo - datos.y, 0.8) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(p, "modulate:a", 1.0, 0.4)

	# baba escupida por el boss (decorativo)
	_sonar(sonido_escupitajo)
	for i in 24:
		if _muriendo or not is_inside_tree():
			return
		var g := preload("res://scenes/boss/gota.tscn").instantiate()
		g.duracion = randf_range(0.6, 1.0)
		g.escala_inicial = randf_range(0.06, 0.16)
		g.velocidad = Vector2(randf_range(-250.0, 250.0), randf_range(100.0, 500.0))
		g.gravedad = 600.0
		escena.add_child(g)
		g.global_position = punto_vomito.global_position
		await get_tree().create_timer(0.04).timeout

	await get_tree().create_timer(0.5).timeout
	if _muriendo or not is_inside_tree():
		return
	_cambiar_animacion(&"vuelo")
	atacando = false
	_inundando = false
