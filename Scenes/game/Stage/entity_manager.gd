extends Node

class_name EntityManager

#buscar inconsistencias

var paused: bool = true

#Aca hay que poner todos los tipos de ufo, sino, salta error
var ufo_death_count : Dictionary = {
	"normal" = 0,
	"small_one" = 0,
	"big_one" =0
}
func clear_death_count() -> void:
	for value in ufo_death_count:
		ufo_death_count[value] = 0
#@onready var play_area : Rect2 = get_viewport().get_visible_rect() #MAl, ajustarlo
@onready var play_area : Rect2 = Rect2(0, 0, 1280, 625)
@onready var multimesh: MultiMesh = $MultiMeshInstance2D.multimesh
@onready var damage_label: DamageNumbers = $DamageLabel
@onready var timer: float = stats.SPAWN_TIMER
@export var stats : UfoProfile
#Datos importantes

#Datos de animación
const PENDULUM_AMPLITUDE: float = 0.45   # radianes, unos 26° hacia cada lado
const PENDULUM_SPEED: float = 2.5        # radianes de fase por segundo
const PENDULUM_HIT_BOOST: float = 2.0    # extra máximo: 3.0 = 4x la velocidad base
const PENDULUM_BOOST_TIME: float = 0.8   # segundos que tarda en volver a la normalidad
const VIBRATION_AMPLITUDE: float = 1.00
const HIT_FLASH_TIME: float = 0.50
const DEATH_TIME: float = 0.5
const BIRTH_TIME: float = 0.5            # mismo valor que DEATH_TIME para que sea espejo

# Rebote al recibir daño
const BOUNCE_TIME: float = 0.35          # duración total del rebote (segundos)
const BOUNCE_SHRINK: float = 0.9         # escala mínima (se encoge un poco)
const BOUNCE_GROW: float = 1.1           # escala máxima (se agranda más de lo normal)
const BOUNCE_SHRINK_END: float = 0.25    # fracción del tiempo en que termina de encogerse
const BOUNCE_GROW_END: float = 0.60      # fracción del tiempo en que alcanza el tamaño máximo

# Dispersión máxima respecto a la dirección "hacia adentro"
const SPAWN_SPREAD: float = deg_to_rad(75.0)

#Declaracion de los arreglos | Packed es un tipo especial que ahorra espacio
#Datos importantes
var positions: PackedVector2Array
var velocities: PackedVector2Array
var health: PackedInt32Array
var max_health: PackedInt32Array         # vida total, para calcular el color
var experience: PackedFloat32Array
var size: PackedFloat32Array             # multiplicador visual (1.0, 1.5, 0.5...)
var radius: PackedFloat32Array           # radio en píxeles para las distancias
var movements: Array
var colors: PackedColorArray             # color fijo de los que no son "normal"
var types: Array[String]
#Datos de animación
var phases: PackedFloat32Array
var pendulum_boosts: PackedFloat32Array  # velocidad extra del péndulo tras un golpe
var stun_timers: PackedFloat32Array
var flash_timers: PackedFloat32Array
var death_timers: PackedFloat32Array
var birth_timers: PackedFloat32Array
var bounce_timers: PackedFloat32Array    # tiempo restante del rebote

#Ufos activados
var active_count: int = 0

func _ready() -> void:
	init_pool()
	setup_multimesh()

func spawn_ufo(ufo:Dictionary) -> bool:
	#Si los ufos actuales son mayores a la cantidad maxima,
	#entonces no se hace nada
	if active_count >= stats.MAX_UFOS:
		return false

	var i: int = active_count # i = instancia en el ultimo espacio disponible

	positions[i] = get_initial_position(ufo["initial_position"])
	# la dirección depende del lado por el que nace (get_angle)
	velocities[i] = Vector2.from_angle(get_angle(ufo["initial_position"], positions[i])) * ufo["velocity"] * Enums.rand_float(1.0, 1.5)
	# phases es solo la fase del péndulo (animación), independiente de la dirección
	phases[i] = randf() * TAU
	pendulum_boosts[i] = 0.0
	health[i] = ufo["hp"]
	max_health[i] = ufo["hp"]
	flash_timers[i] = 0.0
	death_timers[i] = DEATH_TIME
	birth_timers[i] = BIRTH_TIME
	bounce_timers[i] = 0.0
	stun_timers[i] = BIRTH_TIME   # quieto y vibrando mientras nace
	size[i] = ufo["size"]         # escala de la imagen
	radius[i] = ufo["radius"]     # bordes y disparos
	experience[i] = ufo["experience"] #particulas que suelta
	movements[i] = ufo["movement"] #para update movement
	colors[i] = ufo["color"]
	types[i] = ufo["type"]
	#Una vez inicializado, entonces aumentamos el conteo a uno
	active_count += 1
	return true

func _process(delta: float) -> void:
	if !paused :
		update_movement(delta)
		update_pendulum(delta)
		update_pendulum_boost(delta)
		update_flash(delta)
		update_bounce(delta)
		update_birth(delta)
		update_death(delta)
		update_spawns(delta)
	sync_multimesh()

func get_initial_position(choice : String) -> Vector2:
	if choice == "default":
		var n: int = randi_range(1, 3)
		match n:
			1: return Vector2(randf_range(-240, -40), randf_range(-240,625))
			2: return Vector2(randf_range(1280+40, 1280 + 240 ), randf_range(-240,625))
			_: return Vector2(randf_range(0,1280), randf_range(-240,-40))
	if choice == "sides":
		return Vector2([-240, 1280+40].pick_random(), randf_range(-240,625))
	return Vector2(0,0)

# Devuelve el ángulo (radianes) de la dirección inicial.
# Deduce el lado de nacimiento por la posición y apunta hacia el interior
# de la pantalla con una dispersión de ±SPAWN_SPREAD.
func get_angle(choice: String, posicion: Vector2) -> float:
	if choice == "default":
		var base: float
		if posicion.x < 0.0:
			base = 0.0          # izquierda -> apunta a la derecha
		elif posicion.x > play_area.end.x:
			base = PI           # derecha -> apunta a la izquierda
		else:
			base = PI / 2.0     # arriba -> apunta hacia abajo
		return base + randf_range(-SPAWN_SPREAD, SPAWN_SPREAD)

	if choice == "sides":
		var base: float = 0.0 if posicion.x < 0.0 else PI
		return base + randf_range(-PI / 4.0, PI / 4.0)

	return 0.0
func init_pool() -> bool:
	#Le damos tamaño a los arreglos
	positions.resize(stats.MAX_UFOS)
	velocities.resize(stats.MAX_UFOS)
	phases.resize(stats.MAX_UFOS)
	pendulum_boosts.resize(stats.MAX_UFOS)
	health.resize(stats.MAX_UFOS)
	max_health.resize(stats.MAX_UFOS)
	experience.resize(stats.MAX_UFOS)
	size.resize(stats.MAX_UFOS)
	radius.resize(stats.MAX_UFOS)
	movements.resize(stats.MAX_UFOS)
	colors.resize(stats.MAX_UFOS)
	types.resize(stats.MAX_UFOS)
	stun_timers.resize(stats.MAX_UFOS)
	flash_timers.resize(stats.MAX_UFOS)
	death_timers.resize(stats.MAX_UFOS)
	birth_timers.resize(stats.MAX_UFOS)
	bounce_timers.resize(stats.MAX_UFOS)
	active_count = 0
	return true

func setup_multimesh() -> void:
	# El color plano necesita datos personalizados para el shader
	multimesh.instance_count = 0          # necesario antes de cambiar el formato
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.instance_count = stats.MAX_UFOS
	multimesh.visible_instance_count = 0


func initial_spawn() -> void: #este esta muy bien
	for i in stats.MAX_INITIAL_UFOS:
		spawn_ufo(stats.UFOS[Enums.Ufos.NORMAL])

func milestone_spawn() -> void: #este esta muy bien
	for i in stats.MAX_INITIAL_UFOS/3:
		spawn_ufo(stats.UFOS[Enums.Ufos.NORMAL])

func update_movement(delta: float) -> void:
	for i in range(active_count - 1, -1, -1):
		if stun_timers[i] > 0.0:
			stun_timers[i] -= delta
			continue

		#Los limites dependen del radio de cada UFO
		var r: float = radius[i]
		var min_x: float = play_area.position.x + r
		var max_x: float = play_area.end.x - r
		var min_y: float = play_area.position.y + r
		var max_y: float = play_area.end.y - r
		var despawn_x: float = r * 2.0

		var pos: Vector2 = positions[i] + velocities[i] * delta
		var vel: Vector2 = velocities[i]

		# Solo se invierte la velocidad cuando el UFO está fuera del borde
		# Y se está alejando de la zona de juego.
		match movements[i]:
			"sides":
				# X libre, solo rebota arriba y abajo
				if pos.y < min_y and vel.y < 0.0:
					vel.y = -vel.y
				elif pos.y > max_y and vel.y > 0.0:
					vel.y = -vel.y
			"normal":
				# rebote en los 4 bordes, sin teletransportar la posición
				if pos.x < min_x and vel.x < 0.0:
					vel.x = -vel.x
				elif pos.x > max_x and vel.x > 0.0:
					vel.x = -vel.x
				if pos.y < min_y and vel.y < 0.0:
					vel.y = -vel.y
				elif pos.y > max_y and vel.y > 0.0:
					vel.y = -vel.y
		var escaped: bool = movements[i] == "side_to_side" and (
			(vel.x > 0.0 and pos.x > play_area.end.x + despawn_x) or
			(vel.x < 0.0 and pos.x < play_area.position.x - despawn_x)
		)
		if escaped:
			remove_ufo(i)
		else:
			positions[i] = pos
			velocities[i] = vel

func update_pendulum(delta: float) -> void:
	for i in active_count:
		if stun_timers[i] > 0.0:
			continue
		# la velocidad base se multiplica por (1 + impulso)
		phases[i] = wrapf(phases[i] + PENDULUM_SPEED * (1.0 + pendulum_boosts[i]) * delta, 0.0, TAU)

# el impulso baja linealmente hasta 0
func update_pendulum_boost(delta: float) -> void:
	var decay: float = PENDULUM_HIT_BOOST / PENDULUM_BOOST_TIME * delta
	for i in active_count:
		if pendulum_boosts[i] > 0.0:
			pendulum_boosts[i] = maxf(pendulum_boosts[i] - decay, 0.0)

func update_spawns(_delta) -> void:
	timer -= _delta
	if timer < 0 :
		for ufo in stats.UFOS:
			if randf_range(0.0,1.0) <= ufo["prob"]:
				spawn_ufo(ufo)
		timer = stats.SPAWN_TIMER

func update_flash(delta: float) -> void:
	for i in active_count:
		if flash_timers[i] > 0.0:
			flash_timers[i] = maxf(flash_timers[i] - delta, 0.0)

# el timer de rebote baja hasta 0
func update_bounce(delta: float) -> void:
	for i in active_count:
		if bounce_timers[i] > 0.0:
			bounce_timers[i] = maxf(bounce_timers[i] - delta, 0.0)

# el timer de nacimiento baja hasta 0
func update_birth(delta: float) -> void:
	for i in active_count:
		if birth_timers[i] > 0.0:
			birth_timers[i] = maxf(birth_timers[i] - delta, 0.0)

# Recorrido inverso porque remove_ufo hace swap con el último
func update_death(delta: float) -> void:
	for i in range(active_count - 1, -1, -1):
		if health[i] > 0:
			continue
		death_timers[i] -= delta
		if death_timers[i] <= 0.0:
			ufo_death_count[types[i]] += 1
			print("se murieron en total: " + str(ufo_death_count[types[i]]))
			$Particles.burst_at(positions[i], experience[i])
			remove_ufo(i)

# Devuelve el multiplicador de escala del rebote (1.0 = sin efecto)
# Tres tramos: 1.0 -> SHRINK -> GROW -> 1.0
func bounce_scale(time_left: float) -> float:
	if time_left <= 0.0:
		return 1.0
	var p: float = 1.0 - time_left / BOUNCE_TIME   # 0 = recién golpeado, 1 = terminó
	if p < BOUNCE_SHRINK_END:
		var t: float = p / BOUNCE_SHRINK_END
		return lerpf(1.0, BOUNCE_SHRINK, smoothstep(0.0, 1.0, t))
	elif p < BOUNCE_GROW_END:
		var t: float = (p - BOUNCE_SHRINK_END) / (BOUNCE_GROW_END - BOUNCE_SHRINK_END)
		return lerpf(BOUNCE_SHRINK, BOUNCE_GROW, smoothstep(0.0, 1.0, t))
	else:
		var t: float = (p - BOUNCE_GROW_END) / (1.0 - BOUNCE_GROW_END)
		return lerpf(BOUNCE_GROW, 1.0, smoothstep(0.0, 1.0, t))

func sync_multimesh() -> void:
	for i in active_count:
		#Para cada instancia activa
		#1. Tomamos sus valores
		var angle: float = PENDULUM_AMPLITUDE * sin(phases[i])
		var draw_pos: Vector2 = positions[i]
		#Efecto visual de vibracion
		if stun_timers[i] > 0.0:
			draw_pos += Vector2(
				randf_range(-VIBRATION_AMPLITUDE, VIBRATION_AMPLITUDE),
				randf_range(-VIBRATION_AMPLITUDE, VIBRATION_AMPLITUDE))

		#Efecto visual de nacimiento (espejo de la muerte)
		var birth_progress: float = clampf(birth_timers[i] / BIRTH_TIME, 0.0, 1.0)   # 1 = recién nacido, 0 = listo

		#Efecto visual de muerte
		var death_progress: float = 0.0   # 0 = visible, 1 = desaparecido
		var flash_progress: float = flash_timers[i] / HIT_FLASH_TIME
		if health[i] <= 0:
			death_progress = 1.0 - clampf(death_timers[i] / DEATH_TIME, 0.0, 1.0)
			flash_progress = 1.0   # los que mueren se quedan blancos

		# Nacer y morir comparten escala, transparencia y blanco
		var fade_progress: float = maxf(death_progress, birth_progress)
		flash_progress = maxf(flash_progress, birth_progress)

		var diminish: float = 1.0 - fade_progress   # se encoge al morir, crece al nacer
		diminish *= bounce_scale(bounce_timers[i])
		diminish *= size[i]                         # escala propia del UFO

		#envia datos para el dibujo 
		var xform := Transform2D(angle, Vector2(1, -1) * diminish, 0.0, draw_pos)
		multimesh.set_instance_transform_2d(i, xform)

		#envia datos para el shader: daño (0 = vida llena, 1 = sin vida), destello, desvanecido y color fijo
		var damage_ratio: float = 1.0 - clampf(float(health[i]) / maxf(max_health[i], 1.0), 0.0, 1.0)
		var color_fijo: bool = types[i] != "normal"
		# los "normal" mandan blanco: su color lo calcula el shader según el daño
		multimesh.set_instance_color(i, colors[i] if color_fijo else Color.WHITE)
		multimesh.set_instance_custom_data(i, Color(damage_ratio, flash_progress, fade_progress, 1.0 if color_fijo else 0.0))

	multimesh.visible_instance_count = active_count

#Funciones de juego

func apply_shoot(center : Vector2, shot_radius : float, damage: int) -> void:
	for i in range(active_count - 1, -1, -1):
		if health[i] <= 0 or birth_timers[i] > 0.0:
			continue   # muriendo o naciendo, no se golpea
		if distance(center, positions[i]) <= intersection(shot_radius, radius[i]):
			health[i] -= damage
			flash_timers[i] = HIT_FLASH_TIME
			pendulum_boosts[i] = PENDULUM_HIT_BOOST   # el péndulo se acelera de golpe
			damage_label.spawn(positions[i] + Vector2(0, -shot_radius), damage)
			if health[i] <= 0:
				death_timers[i] = DEATH_TIME
				stun_timers[i] = DEATH_TIME   # quieto (y vibrando) mientras muere
			else:
				#stun_timers[i] = 0.50 probando sin esto
				bounce_timers[i] = BOUNCE_TIME   # solo rebota si sobrevive al golpe

func remove_ufo(i: int) -> void:
	if i < 0 or i >= active_count:
		return
	var last: int = active_count - 1
	positions[i] = positions[last]
	velocities[i] = velocities[last]
	phases[i] = phases[last]
	pendulum_boosts[i] = pendulum_boosts[last]
	health[i] = health[last]
	max_health[i] = max_health[last]
	experience[i] = experience[last]
	size[i] = size[last]
	radius[i] = radius[last]
	movements[i] = movements[last]
	colors[i] = colors[last]
	types[i] = types[last]
	stun_timers[i] = stun_timers[last]
	flash_timers[i] = flash_timers[last]
	death_timers[i] = death_timers[last]
	birth_timers[i] = birth_timers[last]
	bounce_timers[i] = bounce_timers[last]
	active_count -= 1

func clear_ufos() -> void:
	active_count = 0
	multimesh.visible_instance_count = 0

#Funciones simples
func distance(p1 : Vector2, p2 : Vector2) -> float:
	var n : float
	n = (p1.x - p2.x)**2 + (p1.y - p2.y)**2
	return n
func intersection(shot_radius: float, ufo_radius: float) -> float:
	return (shot_radius + ufo_radius)**2
#Trucazo de pitagoras para no calcular la raiz cuadrada
# sqr(a^2 + b^2) = c  Es lo mismo que (a^2 + b^2) = c^2
#la distancia y la interseccion estan elevadas al cuadrado
