extends Control

func _ready() -> void:
	clear_and_hide()

#falta iterar sobre el dinero

func build_stage_end(ufo_count: Dictionary, particle_count, data: DataProfile, ufo_profile: UfoProfile) -> void:
	visible = true
	var total_money = 0
	total_money += build_particle_score($Score/ParticlesScore/Label, particle_count)
	total_money += build_score($Score/UfoScore1/Label,ufo_count["normal"],ufo_profile.UFOS[Enums.Ufos.NORMAL]["value"],1) #numeros magicos
	total_money += build_score($Score/UfoScore2/Label,ufo_count["small_one"],ufo_profile.UFOS[Enums.Ufos.SMALL_ONE]["value"],2) #numeros magicos
	total_money += build_score($Score/UfoScore3/Label,ufo_count["big_one"],ufo_profile.UFOS[Enums.Ufos.BIG_ONE]["value"],3) #numeros magicos
	data.money += total_money
	$Money/Money.text = str(data.money)  #como puedo sacar el puntaje de aqui? idk
	pass

func build_score(coso : Label, cantidad:int, puntaje:int, fila: int) -> int:
	if cantidad > 0:
		match fila:
			1: 
				$Score/UfoScore1.visible = true
			2:
				$Score/UfoScore2.visible = true
			3:
				$Score/UfoScore3.visible = true
		coso.text = str(cantidad)+"x"+str(puntaje)
	return cantidad*puntaje

func build_particle_score(coso: Label, particle_death_count: Dictionary) -> int:
	var score : int = 0
	score = (
		particle_death_count["particle1"] +
		particle_death_count["particle2"]*4 +
		particle_death_count["particle3"]*12
		)
	if score > 0:
		coso.text = str(score)
		$Score/ParticlesScore.visible = true
	return score

func clear_and_hide() -> void:
	$Score/ParticlesScore.visible = false
	$Score/UfoScore3.visible = false
	$Score/UfoScore2.visible = false
	$Score/UfoScore1.visible = false
	self.visible = false
