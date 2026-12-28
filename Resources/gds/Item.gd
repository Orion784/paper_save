extends Resource

class_name Item

@export var name : String
@export var description: String
@export var icon : Texture2D
@export var current_level : int = 0
@export var prices: Array[int]
@export var player_profile : PlayerProfile
@export var data_profile : Profile
@export var ufo_profile : UfoProfile

func use() -> void:
	if take_money():
		match current_level:
			0:
				use_lv_1()
			1:
				use_lv_2()
			2:
				use_lv_3()
		update_level()

func update_level() -> void:
	if current_level < 3:
		current_level +=1

func take_money() -> bool:
	if current_level < 3:
		if data_profile.money > prices[current_level]:
			print("antes: ", data_profile.money," vs ", prices[current_level])
			data_profile.money = data_profile.money - prices[current_level]
			print("despues: ", data_profile.money," vs ", prices[current_level])
			return true
	print("soy coso y funcione mal")
	return false

func use_lv_1() -> void:
	pass

func use_lv_2() -> void:
	pass

func use_lv_3() -> void:
	pass
