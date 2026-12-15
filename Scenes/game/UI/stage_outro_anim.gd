extends Control


func _ready() -> void:
	clear_and_hide()

func build_stage_end(ufo_count: Dictionary, particle_count, money: int) -> void:
	print("deubg: llegamos al armado, cantidad de normales: ", str(ufo_count["normal"]))
	visible = true
	build_particle_score($Score/ParticlesScore/Label, particle_count)
	build_score($Score/UfoScore1/Label,ufo_count["normal"],500,1) #numeros magicos
	build_score($Score/UfoScore2/Label,ufo_count["normal"],500,2) #numeros magicos
	build_score($Score/UfoScore3/Label,ufo_count["normal"],500,3) #numeros magicos
	$Money/Money.text = str(money)
	pass

func build_score(coso : Label, cantidad:int, puntaje:int, fila: int) -> void:
	if cantidad > 0:
		match fila:
			1: 
				$Score/UfoScore1.visible = true
			2:
				$Score/UfoScore2.visible = true
			3:
				$Score/UfoScore3.visible = true
			4:
				$Score/UfoScore4.visible = true
		coso.text = str(cantidad)+"x"+str(puntaje)
	pass

func build_particle_score(coso: Label, puntaje: int) -> void:
	coso.text = str(puntaje)
	$Score/ParticlesScore.visible = true
	pass

func clear_and_hide() -> void:
	$Score/ParticlesScore.visible = false
	$Score/UfoScore3.visible = false
	$Score/UfoScore2.visible = false
	$Score/UfoScore1.visible = false
	self.visible = false
