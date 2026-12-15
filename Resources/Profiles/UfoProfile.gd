extends Profile

class_name UfoProfile

@export var MAX_UFOS: int 
@export var MAX_INITIAL_UFOS: int

@export var SPAWN_RATE: float
@export var SPAWN_TIMER: float
@export var SPAWN_PACK: int

@export var UFO_SPEED: float   # píxeles por segundo
@export var UFO_HEALTH: int 
@export var UFO_RADIUS: float 
@export var UFO_EXPERIENCE: float 

@export var normal: Dictionary ={
	"size": 1, #multiplicador de tamaño
	"radius": 24, #24 en un dibujo de 64x64
	"movement" : "normal", #patron de movimiento
	"hp" : 1, #dañoq ue aguanta
	"experience" : 5, #particulas que suelta
	"value" : 500, #valor individual de la nave
	"velocity" : 122, #velocidad
	"color" : "blue", #color 
	"prob" : 1.0, #probabilidad de aparecer
	"initial_position" : "normal", #patron de aparicion 
	"type": "normal" #nombre del tipo
}

var small_one: Dictionary = {
	"size": 0.5,
	"radius" : 12,
	"movement" : "side_to_side",
	"hp" : 1,
	"experience" : 1,
	"velocity" : 244,
	"color" : "red",
	"prob" : 1.0,
	"initial_position" : "",
	"type": "normal"
}

var big_one: Dictionary = {
	"size": 2,
	"radius": 48,
	"movement" : "normal",
	"hp" : 3,
	"experience" : 1,
	"velocity" : 88,
	"color" : "yellow",
	"prob" : 1.0,
	"initial_position" : "",
	"type": "normal"
}
