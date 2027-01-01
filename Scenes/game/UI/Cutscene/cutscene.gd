extends Control

signal dialogo_terminado

@export var left_chara : TextureRect
@export var right_chara : TextureRect
@export var texto : RichTextLabel

# Tiempo sin personajes entre un mensaje y otro
@export var pausa_entre_mensajes : float = 0.15

# Retratos de los personajes

@export var sussy : Texture2D
@export var bobby : Texture2D
# faltan mas

# Scripts de dialogo
@export var script_prueba : DialogScript


################################################
var retratos : Dictionary = {}
var script_actual : DialogScript
var indice : int = 0
var activo : bool = false
var esperando : bool = false


func _ready() -> void:
	# La clave tiene que coincidir con "who" (en minusculas)
	retratos = {
		"sussy": sussy,
		"bobby": bobby,
	}
	hide()

	# Solo para probar
	#if script_prueba:
		#iniciar(script_prueba)


func iniciar(nuevo_script : DialogScript = null) -> void:
	if nuevo_script == null:
		nuevo_script = script_prueba
	if activo or nuevo_script == null or nuevo_script.text_lines.is_empty():
		return
	script_actual = nuevo_script
	indice = 0
	activo = true
	show()
	mostrar_linea()


func _input(event : InputEvent) -> void:
	if not activo:
		return

	var click : bool = event is InputEventMouseButton \
		and event.button_index == MOUSE_BUTTON_LEFT \
		and event.pressed

	if click or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if not esperando:
			avanzar()


func avanzar() -> void:
	esperando = true
	ocultar_personajes()
	texto.text = ""
	indice += 1

	if indice >= script_actual.text_lines.size():
		terminar()
		return

	await get_tree().create_timer(pausa_entre_mensajes).timeout
	mostrar_linea()
	esperando = false


func mostrar_linea() -> void:
	var linea : Dialog = script_actual.text_lines[indice]
	ocultar_personajes()
	texto.text = linea.text

	var clave : String = linea.who.strip_edges().to_lower()
	var retrato : Texture2D = retratos.get(clave)
	if retrato == null:
		push_warning("No hay retrato para: " + linea.who)
		return

	var destino : TextureRect
	match linea.side.strip_edges().to_lower():
		"left":
			destino = left_chara
		"right":
			destino = right_chara
		_:
			push_warning("Lado invalido: " + linea.side)
			return

	destino.texture = retrato
	destino.modulate.a = 1.0


func ocultar_personajes() -> void:
	# Se usa transparencia para que no se mueva el layout
	left_chara.modulate.a = 0.0
	right_chara.modulate.a = 0.0


func terminar() -> void:
	activo = false
	esperando = false
	hide()
	dialogo_terminado.emit()
