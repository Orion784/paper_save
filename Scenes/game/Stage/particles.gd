extends Node2D
class_name Particles

signal experience_gained(value : int)

var particle_death_count: Dictionary = {
	"particle1" = 0,
	"particle2" = 0,
	"particle3" = 0
}
func clear_death_count() -> void:
	for value in particle_death_count:
		particle_death_count[value] = 0
# Partículas de experiencia: salen disparadas desde donde murió el enemigo,
# rebotan en los bordes de la pantalla visible, se frenan y quedan quietas.
# Si varias del mismo nivel quedan muy cerca, se fusionan en una sola.
# Hay 3 niveles: normal -> fusionada (dorada) -> doble fusión (blanca).
# Cuando la mira pasa por encima, suena el sonido y vuelan (acelerando) hacia
# un punto fijo de la pantalla (arriba en el centro) y al llegar se recolectan,
# emitiendo experience_gained con la experiencia según su nivel.
# Uso: death_particles.burst_at(posicion_donde_murio, experiencia)
#      death_particles.check_particles(posicion_mira, radio_mira)
#      death_particles.paused = true       (bloquea la recolección)
#      death_particles.clear_particles()   (elimina todas)
#      death_particles.particle_death_count  (cuántas se recolectaron de cada nivel)
#      death_particles.experience_gained.connect(funcion)  (recibe la experiencia)

@export var data: DataProfile
@export var texture: Texture2D   # opcional: si está vacío se dibujan cuadraditos
@export var color: Color = Color(0.65, 0.3, 0.95)
@export var size_min: float = 24.0
@export var size_max: float = 24.0
@export var merged_color: Color = Color(1.0, 0.8, 0.2)
@export var merged_size: float = 36.0
@export var merged_texture: Texture2D   # opcional: textura propia para las fusionadas
@export var white_color: Color = Color.WHITE
@export var white_size: float = 48.0
@export var white_texture: Texture2D   # opcional: textura propia para las blancas
@export var screen_target: Vector2 = Vector2(640, 32)   # destino en píxeles de PANTALLA (arriba, centro)
@export var max_particles: int = 1024

@export_range(2, 100) var merge_count: int = 4      # cuántas normales cercanas hacen falta para fusionarse
@export_range(2, 100) var white_merge_count: int = 3   # cuántas doradas cercanas hacen falta para la blanca
@export var merge_distance: float = 40.0            # qué tan cerca deben estar (píxeles)

# Niveles de partícula
const LEVEL_NORMAL: int = 0
const LEVEL_MERGED: int = 1
const LEVEL_WHITE: int = 2   # nivel máximo: ya no se fusiona más

# Clave del contador para cada nivel (el índice es el nivel)
const DEATH_KEYS: Array[String] = ["particle1", "particle2", "particle3"]

# Experiencia que da cada nivel (el índice es el nivel)
const EXPERIENCE_VALUES: Array[int] = [1, 4, 12]

# Área visible dentro de la cual deben quedarse las partículas
const BOUNDS: Rect2 = Rect2(0, 0, 1280, 625)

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

var positions: PackedVector2Array
var velocities: PackedVector2Array
var sizes: PackedFloat32Array
var fly_speeds: PackedFloat32Array
var collected: PackedByteArray      # 0 = en el suelo, 1 = volando al destino
var levels: PackedByteArray         # 0 = normal, 1 = dorada, 2 = blanca
var active_count: int = 0
var paused: bool = true           # true = no se pueden recolectar partículas


func _ready() -> void:
	positions.resize(max_particles)
	velocities.resize(max_particles)
	sizes.resize(max_particles)
	fly_speeds.resize(max_particles)
	collected.resize(max_particles)
	levels.resize(max_particles)


# at: dónde spawnean. experience: cuántas partículas spawnean.
func burst_at(at: Vector2, experience: int) -> void:
	for k in experience:
		if active_count >= max_particles:
			break
		var i: int = active_count
		positions[i] = _clamp_to_bounds(at, size_max * 0.5)
		velocities[i] = Vector2.from_angle(randf() * TAU) * randf_range(SPEED_MIN, SPEED_MAX)
		sizes[i] = randf_range(size_min, size_max)
		fly_speeds[i] = FLY_START_SPEED
		collected[i] = 0
		levels[i] = LEVEL_NORMAL
		active_count += 1
	set_process(true)


# Revisa si la mira toca alguna partícula. Las tocadas suenan y empiezan
# a volar al destino.
# center: centro de la mira. radius: radio de la mira.
func check_particles(center: Vector2, radius: float) -> void:
	if paused:
		return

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
	var any_stopped: bool = false
	var arrived: Array[int] = []   # experiencia de las que llegaron en este frame

	# Recorrido inverso porque remove_particle hace swap con la última
	for i in range(active_count - 1, -1, -1):
		# --- Partícula recolectada: vuela al destino acelerando ---
		if collected[i] == 1:
			fly_speeds[i] += FLY_ACCEL * delta
			positions[i] = positions[i].move_toward(target, fly_speeds[i] * delta)
			if positions[i].distance_squared_to(target) <= ARRIVE_DISTANCE * ARRIVE_DISTANCE:
				# Guardar el nivel ANTES de eliminarla (el swap cambia el índice i)
				var level: int = levels[i]
				particle_death_count[DEATH_KEYS[level]] += 1
				arrived.append(EXPERIENCE_VALUES[level])
				remove_particle(i)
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
			any_stopped = true
		else:
			any_active = true

		positions[i] = pos
		velocities[i] = vel

	# Solo vale la pena buscar grupos cuando alguna partícula se acaba de frenar.
	# Se repite mientras haya fusiones, para que las doradas recién creadas
	# puedan pasar a blancas en el mismo momento.
	if any_stopped:
		while _merge_particles():
			pass

	queue_redraw()
	# Cuando todas están quietas y ninguna vuela, no hace falta seguir procesando
	if not any_active:
		set_process(false)

	# Se emite al final, con el recorrido ya terminado: así quien reciba la señal
	# puede llamar a burst_at() o clear_particles() sin romper nada
	for value in arrived:
		experience_gained.emit(value)


# Junta las partículas quietas del mismo nivel que están muy cerca entre sí.
# Usa una grilla para no comparar todas contra todas.
# Devuelve true si hubo al menos una fusión.
func _merge_particles() -> bool:
	var cell_size: float = maxf(merge_distance, 1.0)
	var grid: Dictionary = {}   # celda -> índices de partículas quietas

	for i in active_count:
		if collected[i] == 1 or velocities[i] != Vector2.ZERO:
			continue
		var cell := Vector2i((positions[i] / cell_size).floor())
		if not grid.has(cell):
			grid[cell] = []
		grid[cell].append(i)

	var used := PackedByteArray()
	used.resize(active_count)
	var absorbed: Array[int] = []

	for i in active_count:
		if used[i] == 1 or collected[i] == 1 or velocities[i] != Vector2.ZERO:
			continue
		# Las blancas ya están en el nivel máximo
		var level: int = levels[i]
		if level == LEVEL_WHITE:
			continue

		# Buscar vecinas del MISMO nivel en las 9 celdas de alrededor
		var group: Array[int] = [i]
		var cell := Vector2i((positions[i] / cell_size).floor())
		for x in range(-1, 2):
			for y in range(-1, 2):
				for j: int in grid.get(cell + Vector2i(x, y), []):
					if j == i or used[j] == 1 or levels[j] != level:
						continue
					if positions[i].distance_squared_to(positions[j]) <= merge_distance * merge_distance:
						group.append(j)

		var needed: int = merge_count if level == LEVEL_NORMAL else white_merge_count
		if group.size() < needed:
			continue

		var center := Vector2.ZERO
		for j in group:
			center += positions[j]
			used[j] = 1
			if j != i:
				absorbed.append(j)

		var new_level: int = level + 1
		var new_size: float = merged_size if new_level == LEVEL_MERGED else white_size
		levels[i] = new_level
		sizes[i] = new_size
		positions[i] = _clamp_to_bounds(center / group.size(), new_size * 0.5)

	# Borrar de mayor a menor índice para que el swap no rompa nada
	absorbed.sort()
	absorbed.reverse()
	for j in absorbed:
		remove_particle(j)

	return not absorbed.is_empty()


func _draw() -> void:
	for i in active_count:
		var s: float = sizes[i]
		var rect := Rect2(positions[i] - Vector2(s, s) * 0.5, Vector2(s, s))

		match levels[i]:
			LEVEL_WHITE:
				# Teñir de blanco no cambia una textura de color, por eso
				# sin textura propia se dibuja un cuadrado blanco
				if white_texture:
					draw_texture_rect(white_texture, rect, false)
				else:
					draw_rect(rect, white_color)
			LEVEL_MERGED:
				if merged_texture:
					draw_texture_rect(merged_texture, rect, false)
				elif texture:
					# Misma textura, escalada y teñida
					draw_texture_rect(texture, rect, false, merged_color)
				else:
					draw_rect(rect, merged_color)
			_:
				if texture:
					draw_texture_rect(texture, rect, false)
				else:
					draw_rect(rect, color)


func remove_particle(i: int) -> void:
	var last: int = active_count - 1
	positions[i] = positions[last]
	velocities[i] = velocities[last]
	sizes[i] = sizes[last]
	fly_speeds[i] = fly_speeds[last]
	collected[i] = collected[last]
	levels[i] = levels[last]
	active_count -= 1
	queue_redraw()


# Elimina todas las partículas sin contarlas
func clear_particles() -> void:
	active_count = 0
	set_process(false)
	queue_redraw()


func _clamp_to_bounds(p: Vector2, margin: float) -> Vector2:
	return p.clamp(BOUNDS.position + Vector2(margin, margin), BOUNDS.end - Vector2(margin, margin))


# Convierte el punto de pantalla a las coordenadas de este nodo
# (así sigue funcionando aunque haya una Camera2D)
func get_target() -> Vector2:
	return to_local(get_canvas_transform().affine_inverse() * screen_target)
