extends ColorRect

var ya_toco = false

func _ready():
	if Progreso.tutorial_visto:
		queue_free()

func _input(event):
	if not ya_toco and (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		ya_toco = true
		Progreso.tutorial_visto = true
		Progreso.guardar()
		
		var tween = create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.3)
		tween.tween_callback(queue_free)
