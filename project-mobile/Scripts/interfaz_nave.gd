extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	MusicaDeInterfaz.reproducir()

func _on_panel_niveles_pressed() -> void:
	$Lienzo/Panel_Niveles/AudioStreamPlayer.play()
	await get_tree().create_timer(0.5).timeout
	get_tree().change_scene_to_file("res://scenes/menu/seleccionar_nivel.tscn")


func _on_impresora_pressed() -> void:
	$Lienzo/Impresora/AudioStreamPlayer.play()
	await get_tree().create_timer(0.5).timeout
	get_tree().change_scene_to_file("res://scenes/menu/seleccionar_mejoras.tscn")


func _on_salir_al_menu_pressed() -> void:
	$Lienzo/Salir_Al_Menu/AudioStreamPlayer.play()
	await get_tree().create_timer(0.5).timeout
	MusicaDeInterfaz.detener()
	get_tree().change_scene_to_file("res://scenes/menu/menu.tscn")


func _on_compras_pressed() -> void:
	$Lienzo/Compras/AudioStreamPlayer.play()
