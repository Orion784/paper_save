extends Node2D

class_name Stage
signal state_change(GameState)

var dialogo_pendiente : bool = false
signal dialogo_terminado
signal reproducir_dialogo

const DURACION_STAGE_TEMPORAL_ARREGLAR : int = 30
#Elementos
@export var player : Player
@export var entity_manager : EntityManager
@export var particles : Particles
@export var stage_canvas : StageCanvas

@export var data : DataProfile
@export var ufo_profile : UfoProfile

var goal1 : bool = false
var goal2 : bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	stage_canvas.update_time_label($Timer.time_left)
	hover_on_experience()
	pass

func init():
	intro_stage()
func dispose():
	$Background.visible = false
	visible = false
	stage_canvas.dispose()
	entity_manager.paused = true
	particles.paused = true
	entity_manager.clear_ufos()
	entity_manager.clear_death_count()
	particles.clear_particles()
	particles.clear_death_count()
	reset_goals()
	$Timer.stop()
	$"../CanvasLayer/Sprite2D".visible = true #esto es el mouse???
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	pass


################## flujo principal
func intro_stage() -> void:
	visible = true
	$Background.visible = true
	$Timer.paused = false
	player.paused = false      #cascada para preparar todo
	player.visible = true
	player.can_shoot = false
	player.reset_ammo()
	entity_manager.paused = false
	particles.paused = false
	stage_canvas.init(data.niveles[data.nivel_actual])
	
	if dialogo_pendiente:
		reproducir_dialogo.emit()
		await dialogo_terminado

	$StageCanvas/Control/StageStartAnim.play()
	entity_manager.initial_spawn()
	$"../CanvasLayer/Sprite2D".visible = false #mouse otra vez
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	
func start_stage() -> void:
	$Timer.start(DURACION_STAGE_TEMPORAL_ARREGLAR)
	player.can_shoot = true

func _on_timer_timeout() -> void:
	
	outro_stage()
	
	$"../CanvasLayer/Sprite2D".visible = !$"../CanvasLayer/Sprite2D".visible
	if Input.mouse_mode != Input.MOUSE_MODE_HIDDEN: #mouse otra vez
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	pass # Replace with function body.

func outro_stage() -> void:
	stage_canvas.time_out(
		entity_manager.ufo_death_count,
		particles.particle_death_count,
		data,
		ufo_profile)
	player.paused = true
	player.visible = false
	particles.paused = true
	pass

func _on_pause() -> void:
	entity_manager.paused = !entity_manager.paused
	$Timer.paused = !$Timer.paused
	player.paused = !player.paused
	particles.paused = !particles.paused
	$"../CanvasLayer/Sprite2D".visible = !$"../CanvasLayer/Sprite2D".visible
	if Input.mouse_mode != Input.MOUSE_MODE_HIDDEN: #mouse
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	pass # Replace with function body.

func milestone_reached() -> void:
	entity_manager.milestone_spawn()
	pass
################### arma UI

func shoot_fired(center:Vector2, radius : float, damage: float, ammo:int) -> void:
	entity_manager.apply_shoot(center,radius,damage)
	stage_canvas.hide_ammo()
	#le decimos a stagecanvas que disminuya el [chamber]
	pass

func ammo_reset() -> void:
	stage_canvas.reset_ammo()
	pass # Replace with function body.

################### UI
func on_button_retry() -> void:
	state_change.emit(Enums.GameState.STAGE)
	pass # Replace with function body.
func on_button_shop() -> void:
	state_change.emit(Enums.GameState.SHOP)
func experience_gained(amount: int) -> void:
	stage_canvas.fill_progress_bar(amount)
	if stage_canvas.get_progress_bar_value() > (data.niveles[data.nivel_actual] / 3.0) and goal1 == false:
		goal1 = true
		print("MILESTONE UNOO")
		milestone_reached()
	if stage_canvas.get_progress_bar_value() > (data.niveles[data.nivel_actual]/3.0*2) and goal2 == false:
		goal2 = true
		print("milestone doooosww")
		milestone_reached()
	pass # Replace with function body.
func hover_on_experience() -> void :
	particles.check_particles(
		get_global_mouse_position(),
		player.stats.radius)
	pass

func set_money(value : int) -> void:
	data.money = value
	pass

func reset_goals() -> void:
	goal1 = false
	goal2 = false
	pass
