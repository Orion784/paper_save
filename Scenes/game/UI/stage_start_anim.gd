extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	$Label.text = str(int($Timer.time_left) + 1)
	pass

func play()-> void:
	self.visible = true
	$Timer.start(3.3)
	self.set_process(true)
	pass

func _on_timer_timeout() -> void:
	self.visible = false
	self.set_process(false)
