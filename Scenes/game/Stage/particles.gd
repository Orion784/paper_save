extends Node2D
class_name DeathParticles

# Partículas de experiencia: salen disparadas desde donde murió el enemigo,
# rebotan en los bordes de la pantalla visible, se frenan y quedan quietas.
# Cuando la mira pasa por encima, suena el sonido y vuelan (acelerando) hacia
# un punto fijo de la pantalla (arriba en el centro) y al llegar se cobran.
# Uso: death_particles.burst_at(posicion_donde_murio, experiencia)
#      death_particles.check_particles(posicion_mira, radio_mira)

@export var data: DataProfile
@export var texture: Texture2D   # opcional: si está vacío se dibujan cuadraditos
@export var color: Color = Color(0.65, 0.3, 0.95)
@export var screen_target: Vector2 = Vector2(640, 32)   # destino en píxeles de PANTALLA (arriba, centro)
@export var max_particles: int = 1024

# Área visible dentro de la cual deben quedarse las partículas
const BOUNDS: Rect2 = Rect2(0, 0, 1280, 625)

# Tamaño
const SIZE_MIN: float = 24.0
const SIZE_MAX: float = 24.0

# Dispersión
const SPEED_MIN: float = 300.0
const SPEED_MAX: float = 700.0
const DRAG: float = 2.0            # qué tan rápido se frenan (independiente de FPS)
const BOUNCE_DAMPING: float = 0.7  # 1.0 = rebote perfecto, menos = pierde energía
const STOP_SPEED: float = 80.0     # debajo de esta velocidad la partícula se detiene

# Vuelo al destino (después de ser tocada por la mira)
const FLY_START_SPEED: float = 400.0
const FLY_ACCEL: float = 1800.0
const ARRIVE_DISTANCE: float = 6.0
const MONEY_PER_PARTICLE: int = 40

var positions: PackedVector2Array
var velocities: PackedVector2Array
var sizes: PackedFloat32Array
var fly_speeds: PackedFloat32Array
var collected: PackedByteArray      # 0 = en el suelo, 1 = volando al destino
var active_count: int = 0


func _ready() -> void:
	positions.resize(max_particles)
	velocities.resize(max_particles)
	sizes.resize(max_particles)
	fly_speeds.resize(max_particles)
	collected.resize(max_particles)


# at: dónde spawnean. experience: cuántas partículas spawnean.
func burst_at(at: Vector2, experience: int) -> void:
	for k in experience:
		if active_count >= max_particles:
			return
		var i: int = active_count
		positions[i] = _clamp_to_bounds(at, SIZE_MAX)
		velocities[i] = Vector2.from_angle(randf() * TAU) * randf_range(SPEED_MIN, SPEED_MAX)
		sizes[i] = randf_range(SIZE_MIN, SIZE_MAX)
		fly_speeds[i] = FLY_START_SPEED
		collected[i] = 0
		active_count += 1
	set_process(true)


# Revisa si la mira toca alguna partícula. Las tocadas suenan y empiezan
# a volar al destino.
# center: centro de la mira. radius: radio de la mira.
func check_particles(center: Vector2, radius: float) -> void:
	var any_new: bool = false
	for i in active_count:
		if collected[i] == 1:
			continue
		# Solo se pueden recolectar cuando ya se frenaron por completo
		if velocities[i] != Vector2.ZERO:
			continue
		var touch_dist: float = radius + sizes[i] * 0.5
		if positions[i].distance_squared_to(center) <= touch_dist * touch_dist:
			collected[i] = 1
			fly_speeds[i] = FLY_START_SPEED
			any_new = true
	if any_new:
		# Una sola vez por pasada, aunque se toquen varias partículas a la vez
		$AudioManager.play()
		set_process(true)


func _process(delta: float) -> void:
	var drag: float = exp(-DRAG * delta)
	var target: Vector2 = get_target()
	var any_active: bool = false

	# Recorrido inverso porque remove_particle hace swap con la última
	for i in range(active_count - 1, -1, -1):
		# --- Partícula recolectada: vuela al destino acelerando ---
		if collected[i] == 1:
			fly_speeds[i] += FLY_ACCEL * delta
			positions[i] = positions[i].move_toward(target, fly_speeds[i] * delta)
			if positions[i].distance_squared_to(target) <= ARRIVE_DISTANCE * ARRIVE_DISTANCE:
				remove_particle(i)
				data.money += MONEY_PER_PARTICLE
			else:
				any_active = true
			continue

		# --- Partícula en el suelo: ya quieta, no hace nada ---
		if velocities[i] == Vector2.ZERO:
			continue

		# --- Partícula en dispersión: se mueve, rebota y se frena ---
		var half: float = sizes[i] * 0.5
		var min_pos: Vector2 = BOUNDS.position + Vector2(half, half)
		var max_pos: Vector2 = BOUNDS.end - Vector2(half, half)

		var pos: Vector2 = positions[i] + velocities[i] * delta
		var vel: Vector2 = velocities[i] * drag

		if pos.x < min_pos.x:
			pos.x = min_pos.x
			vel.x = absf(vel.x) * BOUNCE_DAMPING
		elif pos.x > max_pos.x:
			pos.x = max_pos.x
			vel.x = -absf(vel.x) * BOUNCE_DAMPING
		if pos.y < min_pos.y:
			pos.y = min_pos.y
			vel.y = absf(vel.y) * BOUNCE_DAMPING
		elif pos.y > max_pos.y:
			pos.y = max_pos.y
			vel.y = -absf(vel.y) * BOUNCE_DAMPING

		if vel.length_squared() < STOP_SPEED * STOP_SPEED:
			vel = Vector2.ZERO
		else:
			any_active = true

		positions[i] = pos
		velocities[i] = vel

	queue_redraw()
	# Cuando todas están quietas y ninguna vuela, no hace falta seguir procesando
	if not any_active:
		set_process(false)


func _draw() -> void:
	for i in active_count:
		if texture:
			draw_texture(texture, positions[i] - texture.get_size() * 0.5)
		else:
			var s: float = sizes[i]
			draw_rect(Rect2(positions[i] - Vector2(s, s) * 0.5, Vector2(s, s)), color)


func remove_particle(i: int) -> void:
	var last: int = active_count - 1
	positions[i] = positions[last]
	velocities[i] = velocities[last]
	sizes[i] = sizes[last]
	fly_speeds[i] = fly_speeds[last]
	collected[i] = collected[last]
	active_count -= 1
	queue_redraw()


func _clamp_to_bounds(p: Vector2, margin: float) -> Vector2:
	return p.clamp(BOUNDS.position + Vector2(margin, margin), BOUNDS.end - Vector2(margin, margin))


# Convierte el punto de pantalla a las coordenadas de este nodo
# (así sigue funcionando aunque haya una Camera2D)
func get_target() -> Vector2:
	return to_local(get_canvas_transform().affine_inverse() * screen_target)
