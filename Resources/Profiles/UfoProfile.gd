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

@export var UFOS: Array[Dictionary] = [
	{	"type": "normal",
		"size": 1.0,
		"radius": 24,
		"movement": "normal",
		"hp": 3,
		"experience": 10,
		"value": 500,
		"velocity": 122,
		"color": Color.WHITE,
		"prob": 1.0,
		"initial_position": "default",
	},
	{	"type": "small_one",
		"size": 0.8,
		"radius": 16,
		"movement": "sides",
		"hp": 1,
		"experience": 1,
		"velocity": 244,
		"value": 1000,
		"color": Color.ORANGE_RED,
		"prob": 0.3,
		"initial_position": "sides",
	},
	{	"type": "big_one",
		"size": 2,
		"radius": 48,
		"movement" : "normal",
		"hp" : 6,
		"experience" : 15,
		"value" : 750, #valor individual de la nave 
		"velocity" : 88,
		"color" : Color.LAWN_GREEN,
		"prob" : 0.15,
		"initial_position" : "default"
	}
]
