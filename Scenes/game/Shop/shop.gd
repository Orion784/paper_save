extends Node2D

class_name Shop
signal state_change(GameState)

@export var data : DataProfile

var dialogo_pendiente : bool = true
signal dialogo_terminado
signal reproducir_dialogo


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	dispose()
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass


func init():
	$ShopCanvas.visible = true
	refresh_money()
	if dialogo_pendiente:
		reproducir_dialogo.emit()
		await dialogo_terminado
	pass
	
func dispose():
	$ShopCanvas.visible = false
	pass


func _on_button_ready() -> void:
	state_change.emit(Enums.GameState.STAGE)
	pass # Replace with function body.


func refresh_money() -> void:
	$ShopCanvas/Label.text = str(data.money).pad_zeros(3)
	pass # Replace with function body.


func _on_button_back() -> void:
	state_change.emit(Enums.GameState.MAIN)
	pass # Replace with function body.
