extends CanvasLayer
## Interface: falas (nome em tarja amarela + texto com tarja escura, estilo do navegador),
## pensamentos no alto da tela, escolhas, lista de tarefas e o aviso de interação.
##
## Uso nas cenas (com await):
##   await ui.falar("Vô", "Num duvida não, ainda mais na quaresma.")
##   await ui.pensar("Que trem é esse?")
##   var i = await ui.escolher(["Ah, vô...", "Tá falando sério?", "(Ficar calado)"])

signal _avancou
signal _escolheu(i: int)

var _nome: Label
var _fala: Label
var _caixa: VBoxContainer
var _pens: Label
var _prompt: Label
var _barra: ProgressBar
var _tarefas: Label
var _opcoes: VBoxContainer
var _pos: ColorRect
var _esperando := false

func _ready() -> void:
	layer = 5
	_pos = ColorRect.new()
	_pos.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/pos.gdshader")
	_pos.material = sm
	add_child(_pos)

	_caixa = VBoxContainer.new()
	_caixa.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caixa.position = Vector2(-300, -170)
	_caixa.custom_minimum_size = Vector2(600, 0)
	add_child(_caixa)
	_nome = _rotulo(18, Color(1, 0.85, 0.2))
	_fala = _rotulo(22, Color.WHITE)
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fala.custom_minimum_size.x = 600
	_caixa.add_child(_nome)
	_caixa.add_child(_fala)
	_caixa.visible = false

	_opcoes = VBoxContainer.new()
	_opcoes.set_anchors_preset(Control.PRESET_CENTER)
	_opcoes.position = Vector2(-260, 40)
	add_child(_opcoes)

	_pens = _rotulo(22, Color(0.95, 0.95, 0.9))
	_pens.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_pens.position = Vector2(-400, 90)
	_pens.custom_minimum_size.x = 800
	_pens.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pens.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_pens)

	_prompt = _rotulo(18, Color(1, 1, 1, 0.9))
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.position = Vector2(-200, 30)
	_prompt.custom_minimum_size.x = 400
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_prompt)
	_barra = ProgressBar.new()
	_barra.set_anchors_preset(Control.PRESET_CENTER)
	_barra.position = Vector2(-60, 60)
	_barra.custom_minimum_size = Vector2(120, 6)
	_barra.show_percentage = false
	_barra.max_value = 1.0
	_barra.visible = false
	add_child(_barra)

	_tarefas = _rotulo(19, Color.WHITE)
	_tarefas.position = Vector2(24, 24)
	add_child(_tarefas)
	Estado.objetivo_mudou.connect(_mostra_tarefas)

func _rotulo(tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.55)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	l.add_theme_stylebox_override("normal", sb)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _process(_dt: float) -> void:
	var m := _pos.material as ShaderMaterial
	m.set_shader_parameter("vermelho", Estado.tinta_vermelha)
	m.set_shader_parameter("saturacao", Estado.saturacao)

func _unhandled_input(ev: InputEvent) -> void:
	if _esperando and (ev.is_action_pressed("usar") or ev.is_action_pressed("pular_fala")):
		get_viewport().set_input_as_handled()
		_avancou.emit()

func _digita(l: Label, txt: String) -> void:
	l.text = txt
	l.visible_characters = 0
	var tw := create_tween()
	tw.tween_property(l, "visible_characters", txt.length(), txt.length() * 0.028)

## Fala de personagem: espera o jogador apertar E/clique/Espaço
func falar(nome: String, txt: String) -> void:
	_caixa.visible = true
	_nome.text = nome.to_upper()
	_nome.visible = nome != ""
	_digita(_fala, txt)
	await get_tree().create_timer(0.15).timeout
	_esperando = true
	await _avancou
	_esperando = false
	_caixa.visible = false

## Pensamento do Mateus (no alto da tela, some sozinho)
func pensar(txt: String, tempo := -1.0) -> void:
	_digita(_pens, txt)
	_pens.visible = true
	await get_tree().create_timer(tempo if tempo > 0 else 1.6 + txt.length() * 0.045).timeout
	_pens.visible = false

## Escolhas de fala (devolve o índice)
func escolher(opcoes: Array) -> int:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for c in _opcoes.get_children():
		c.queue_free()
	for i in opcoes.size():
		var b := Button.new()
		b.text = "■  " + String(opcoes[i]).to_upper()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color", Color(1, 0.85, 0.2))
		b.flat = true
		b.pressed.connect(func(): _escolheu.emit(i))
		_opcoes.add_child(b)
	var r: int = await _escolheu
	for c in _opcoes.get_children():
		c.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return r

func prompt(txt: String, progresso := -1.0) -> void:
	_prompt.text = ("[E] " + txt) if txt != "" else ""
	_prompt.visible = txt != ""
	_barra.visible = progresso >= 0.0 and txt != ""
	_barra.value = max(progresso, 0.0)

func _mostra_tarefas(lista: Array) -> void:
	var s := ""
	for o in lista:
		s += ("✓ " if o.feito else "• ") + o.txt + "\n"
	_tarefas.text = s.strip_edges()
	_tarefas.visible = s != ""
