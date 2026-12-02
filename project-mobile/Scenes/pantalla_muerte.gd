extends CanvasLayer

signal revivir

@export var ad_scene: PackedScene
@onready var victoria: TextureRect = $Victoria
@onready var derrota: TextureRect = $Derrota
@onready var boton_revivir:Button = $CenterContainer/VBoxContainer/ButtonRevivir
@onready var boton_reintentar: Button = $CenterContainer/VBoxContainer/BotonReintentar
@onready var boton_salir: Button = $CenterContainer/VBoxContainer/BotonSalir
@onready var boton_volver: Button = $CenterContainer/VBoxContainer/ButtonVolver
@onready var contenedor: CenterContainer = $CenterContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	boton_reintentar.pressed.connect(_on_reintentar)
	boton_salir.pressed.connect(_on_salir)

func mostrar() -> void:
	show()
	get_tree().paused = true

func mostrar_derrota():
	derrota.visible = true
	victoria.visible = false
	boton_revivir.visible = true
	boton_reintentar.visible = true
	boton_salir.visible = true
	boton_volver.visible = false
	mostrar()

func mostrar_victoria():
	victoria.visible = true
	derrota.visible = false
	boton_revivir.visible = false
	boton_reintentar.visible = false
	boton_salir.visible = false
	boton_volver.visible = true   
	mostrar()

func _on_reintentar() -> void:
	$CenterContainer/VBoxContainer/ButtonRevivir/AudioStreamPlayer.play()
	await get_tree().create_timer(0.3).timeout
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_salir() -> void:
	$CenterContainer/VBoxContainer/BotonSalir/AudioStreamPlayer.play()
	await get_tree().create_timer(0.3).timeout
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu/menu.tscn")


func _on_button_revivir_pressed() -> void:
	$CenterContainer/VBoxContainer/ButtonRevivir/AudioStreamPlayer.play()
	await get_tree().create_timer(0.3).timeout
	if ad_scene == null:
		return

	contenedor.hide()

	var ad = ad_scene.instantiate()
	ad.ad_finished.connect(_on_ad_finished)
	add_child(ad)

func _on_ad_finished(completado: bool) -> void:
	contenedor.show()
	if completado:
		hide()
		get_tree().paused = false
		revivir.emit()


func _on_button_volver_pressed() -> void:
	$CenterContainer/VBoxContainer/ButtonVolver/AudioStreamPlayer.play()
	await get_tree().create_timer(0.3).timeout
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu/interfaz_nave.tscn")
