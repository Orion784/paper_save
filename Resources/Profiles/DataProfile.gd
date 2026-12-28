extends Profile

class_name DataProfile

@export var money : int
@export var niveles : Dictionary[int,int] = {
	1 : 100,
	2 : 200,
	3 : 300
}
@export var nivel_actual : int = 1
#niveles tendria que ser un Enum
