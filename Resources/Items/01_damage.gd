extends Item

func use_lv_1() -> void:
	player_profile.base_damage += 1
	pass

func use_lv_2() -> void:
	use_lv_1()
	pass

func use_lv_3() -> void:
	use_lv_1()
	pass
