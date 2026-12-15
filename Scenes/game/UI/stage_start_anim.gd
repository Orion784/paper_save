extends Control

var tween: Tween

func _ready() -> void:
	$Label.text = "5"

func play() -> void:
	visible = true
	$Timer.start(3.3)

	if tween:
		tween.kill() # evita que se solapen si llamas a play() otra vez

	tween = create_tween()
	tween.tween_method(_actualizar_label, 6.3, 0.0, 3.3)

func _actualizar_label(valor: float) -> void:
	$Label.text = str(maxi(ceili(valor), 1))

func _on_timer_timeout() -> void:
	visible = false
