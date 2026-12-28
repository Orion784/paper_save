extends Node2D

class_name Player

@export var stats : PlayerProfile
#@export var recharge_speed : float
@export var ammo : int = 6

var can_shoot : bool = false
var paused : bool = true
@onready var cadence: float = stats.shot_timer

signal shoot_fired(center: Vector2, radius: float, damage:float, ammo: int)
signal ammo_reset
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if !paused:
		position = get_global_mouse_position()
		$Sprite2D.rotation += _delta * 3
		if $Sprite2D.rotation > 360:
			$Sprite2D.rotation = 0
		#update_damage(_delta)

func damage_output() -> int:
	if randf() <= stats.crit_chance:
		return int(stats.base_damage*stats.crit_damage)
	else:
		return stats.base_damage #se envia el rango, el daño, el multiplicador

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("shoot") and !paused and !is_charging() and can_shoot:
		shoot_fired.emit(global_position, stats.radius, damage_output(), ammo)
		decrease_ammo()
		Sfx.play()
		recharge(stats.shot_timer)
		if is_ammo_empty():
			recharge(stats.shot_timer*2)
			reset_ammo()

func reset_ammo() -> void:
	ammo = 6
	ammo_reset.emit()
func is_ammo_empty() -> bool:
	return ammo == 0 
func decrease_ammo() -> void:
	ammo -= 1
func increase_ammo() -> void:
	ammo += 1


func is_charging() -> bool:
	return $RechargeTimer.time_left > 0
func recharge(time: float) -> void:
	$RechargeTimer.start(time)
	update_recharge_bar(time)
	print("current time: ", time)

func update_recharge_bar(time : float) -> void:
	$PlayerProgressBar.modulate = Color.ORANGE
	var tween = create_tween()
	$PlayerProgressBar.value = 0
	tween.tween_property($PlayerProgressBar, "value", 50, time)
	tween.parallel().tween_property($PlayerProgressBar, "modulate", Color.ORANGE_RED, time)
	pass
