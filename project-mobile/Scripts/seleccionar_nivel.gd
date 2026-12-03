extends Control

func _ready() -> void:
	MusicaDeInterfaz.reproducir()


func _on_volver_pressed() -> void:
	$Lienzo/Volver/AudioStreamPlayer.play()
	await get_tree().create_timer(0.5).timeout
	get_tree().change_scene_to_file("res://scenes/menu/interfaz_nave.tscn")


func _on_uram_nivel_1_pressed() -> void:
	$Lienzo/UramLevel1/AudioStreamPlayer.play()
	await get_tree().create_timer(0.5).timeout
	MusicaDeInterfaz.detener()
	get_tree().change_scene_to_file("res://scenes/levels/level_1.tscn")

func _on_uram_level_boss_pressed() -> void:
	$Lienzo/UramLevel1/AudioStreamPlayer.play()
	await get_tree().create_timer(0.5).timeout
	Progreso.modo_boss = true
	MusicaDeInterfaz.detener()
	get_tree().change_scene_to_file("res://scenes/levels/level_1.tscn")
