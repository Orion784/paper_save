extends Node2D

class_name Stage
signal state_change(GameState)

@export var data : DataProfile

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	$StageCanvas.update_time_label($Timer.time_left)
	hover_on_experience()
	pass

func init():
	intro_stage()
func dispose():
	$Background.visible = false
	visible = false
	$StageCanvas.dispose()
	$EntityManager.paused = true
	$EntityManager/Particles.paused = true
	$EntityManager.clear_ufos()
	$EntityManager/Particles.clear_particles()
	$Timer.stop()
	#mandar el dinero del stage a la data
	$"../CanvasLayer/Sprite2D".visible = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	
	pass

func intro_stage() -> void:
	$Player.can_shoot = false
	$StageCanvas/Control/StageStartAnim.play()
	$EntityManager.initial_spawn()
	visible = true
	$Background.visible = true
	$StageCanvas.init()
	$Player.paused = false
	$Player.visible = true
	$Timer.paused = false
	$EntityManager.paused = false
	$EntityManager/Particles.paused = false
	$Player.reset_ammo()
	$"../CanvasLayer/Sprite2D".visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN

func start_stage() -> void:
	$Timer.start(5)
	$Player.can_shoot = true


func _on_timer_timeout() -> void:
	$StageCanvas.time_out($EntityManager.ufo_death_count,$EntityManager/Particles.particle_count , data.money)
	$Player.paused = true
	$Player.visible = false
	$EntityManager/Particles.paused = true
	$"../CanvasLayer/Sprite2D".visible = !$"../CanvasLayer/Sprite2D".visible
	if Input.mouse_mode != Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	pass # Replace with function body.

func outro_stage() -> void:
	
	pass

func _on_pause() -> void:
	$EntityManager.paused = !$EntityManager.paused
	$Timer.paused = !$Timer.paused
	$Player.paused = !$Player.paused
	$EntityManager/Particles.paused = !$EntityManager/Particles.paused
	$"../CanvasLayer/Sprite2D".visible = !$"../CanvasLayer/Sprite2D".visible
	if Input.mouse_mode != Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	pass # Replace with function body.

####

func shoot_fired(center:Vector2, radius : float, damage: float, ammo:int) -> void:
	$EntityManager.apply_shoot(center,radius,damage)
	$StageCanvas.hide_ammo()
	#le decimos a stagecanvas que disminuya el [chamber]
	pass

func ammo_reset() -> void:
	$StageCanvas.reset_ammo()
	pass # Replace with function body.

####
func on_button_retry() -> void:
	state_change.emit(Enums.GameState.STAGE)
	pass # Replace with function body.
func on_button_shop() -> void:
	state_change.emit(Enums.GameState.SHOP)
func experience_gained(amount: float) -> void:
	$StageCanvas.fill_progress_bar(amount)
	pass # Replace with function body.
func hover_on_experience() -> void :
	$EntityManager/Particles.check_particles(get_global_mouse_position(), $Player.stats.radius)
	pass
	pass
