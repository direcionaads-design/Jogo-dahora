extends CanvasLayer
class_name Interface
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
var _preto: ColorRect          # tela preta dos cortes (fade)
var _card_t: Label             # cartela: "Sexta-feira, 16h00"
var _card_s: Label             # subtítulo da cartela: "Fazenda dos avós, sul de Minas"
var _relato: Label             # frases grandes no meio da tela (relato do Mateus)
var _dica: Label               # dica no alto da tela ("Segure [Shift] pra correr!")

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

	_dica = _rotulo(18, Color(1, 0.92, 0.6))
	_dica.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_dica.position = Vector2(-300, 40)
	_dica.custom_minimum_size.x = 600
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.visible = false
	add_child(_dica)

	# por cima de tudo: tela preta, cartela e relato
	_preto = ColorRect.new()
	_preto.color = Color.BLACK
	_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preto.modulate.a = 0.0
	add_child(_preto)
	_card_t = _texto_central(40, -40)
	_card_s = _texto_central(22, 14)
	_card_s.add_theme_color_override("font_color", Color(0.8, 0.78, 0.7))
	_relato = _texto_central(30, -30)
	_relato.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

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

func _texto_central(tam: int, dy: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.position = Vector2(-450, dy - 30)
	l.custom_minimum_size = Vector2(900, 60)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = false
	add_child(l)
	return l

## Escurece (alvo 1) ou clareia (alvo 0) a tela. Ex.: await ui.fade(1, 0.9)
func fade(alvo: float, tempo := 1.0) -> void:
	var tw := create_tween()
	tw.tween_property(_preto, "modulate:a", alvo, tempo)
	await tw.finished

## Cartela de horário em tela preta (o "card" do navegador). Ex.: await ui.card("Sexta-feira, 16h00", "Fazenda dos avós", 3)
## Se "tempo" > 0 espera, tira a cartela e deixa a tela preta pro fade(0) da cena.
func card(titulo: String, sub := "", tempo := 2.4) -> void:
	await fade(1, 0.6)
	_card_t.text = titulo
	_card_s.text = sub
	_card_t.visible = true
	_card_s.visible = sub != ""
	_card_t.modulate.a = 0.0
	_card_s.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_card_t, "modulate:a", 1.0, 0.6)
	tw.tween_property(_card_s, "modulate:a", 1.0, 0.9)
	await get_tree().create_timer(tempo).timeout
	var tw2 := create_tween().set_parallel()
	tw2.tween_property(_card_t, "modulate:a", 0.0, 0.4)
	tw2.tween_property(_card_s, "modulate:a", 0.0, 0.4)
	await tw2.finished
	_card_t.visible = false
	_card_s.visible = false

## Relato em tela preta, uma frase por vez (o "relato" do navegador).
## linhas = [["Meu nome é Mateus.", 2.2], ...]. E/clique/Espaço pula a frase.
func relato(linhas: Array, antes := 0.8) -> void:
	_preto.modulate.a = 1.0
	await get_tree().create_timer(antes).timeout
	for ln in linhas:
		_relato.text = ln[0]
		_relato.visible = true
		_relato.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_relato, "modulate:a", 1.0, 0.5)
		_esperando = true
		var t := get_tree().create_timer(float(ln[1]) + 0.5)
		var pulou := [false]
		var f := func(): pulou[0] = true
		_avancou.connect(f, CONNECT_ONE_SHOT)
		while t.time_left > 0 and not pulou[0]:
			await get_tree().process_frame
		if _avancou.is_connected(f):
			_avancou.disconnect(f)
		_esperando = false
		var tw2 := create_tween()
		tw2.tween_property(_relato, "modulate:a", 0.0, 0.35)
		await tw2.finished
	_relato.visible = false

## Dica fixa no alto da tela ("" apaga)
func dica(txt: String) -> void:
	_dica.text = txt
	_dica.visible = txt != ""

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
var _pens_id := 0

func pensar(txt: String, tempo := -1.0) -> void:
	# o pensamento aparece inteiro, clareando (digitar deixava a tarja vazia na largura toda)
	_pens_id += 1
	var meu := _pens_id
	_pens.text = txt
	_pens.visible_characters = -1
	_pens.visible = true
	_pens.modulate.a = 0.0
	create_tween().tween_property(_pens, "modulate:a", 1.0, 0.25)
	await get_tree().create_timer(tempo if tempo > 0 else 1.6 + txt.length() * 0.045).timeout
	if meu == _pens_id:   # se outro pensamento entrou no meio, ele que apaga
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

# ---------- tela de leitura dos segredos (o mostraPapel do navegador) ----------
## Mostra só a imagem do papel (jornal, caderno, foto...) e, do lado, o título e o texto.
## [Z] amplia a imagem (pra ler o jornal de perto), [R] vira a foto (se tiver verso), [E]/Espaço/Esc fecha.
signal _papel_fechou
var _papel: Control

func mostrar_papel(titulo: String, texto: String, rodape: String, img: Texture2D, verso := "") -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.025, 0.02, 0.93)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_papel = fundo
	var tela := get_viewport().get_visible_rect().size
	var linha := HBoxContainer.new()
	linha.set_anchors_preset(Control.PRESET_FULL_RECT)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 36)
	fundo.add_child(linha)
	# a imagem (ocupa a altura da tela, sem moldura)
	var foto := TextureRect.new()
	foto.texture = img
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var alt := tela.y * 0.86
	var asp := float(img.get_width()) / img.get_height() if img else 0.75
	foto.custom_minimum_size = Vector2(alt * asp, alt)
	foto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(foto)
	# o verso da foto (escrito à mão), aparece no lugar da imagem quando vira
	var atras := Label.new()
	atras.text = verso
	atras.visible = false
	atras.custom_minimum_size = foto.custom_minimum_size
	atras.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	atras.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	atras.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	atras.add_theme_font_size_override("font_size", 26)
	atras.add_theme_color_override("font_color", Color(0.2, 0.15, 0.1))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.92, 0.88, 0.8)
	atras.add_theme_stylebox_override("normal", sb)
	atras.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(atras)
	# a coluna do texto, clara sobre o escuro
	var col := VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.custom_minimum_size.x = min(460.0, tela.x * 0.36)
	col.add_theme_constant_override("separation", 12)
	linha.add_child(col)
	var t := _rotulo(24, Color(1, 0.85, 0.45))
	t.text = titulo
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	if texto != "":
		var rol := ScrollContainer.new()
		rol.custom_minimum_size = Vector2(col.custom_minimum_size.x, min(tela.y * 0.6, 40.0 + texto.length() * 0.55))
		rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(rol)
		var tx := _rotulo(17, Color(0.93, 0.9, 0.8))
		tx.text = texto
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tx.custom_minimum_size.x = col.custom_minimum_size.x - 16
		rol.add_child(tx)
	if rodape != "":
		var r := _rotulo(16, Color(0.75, 0.72, 0.62))
		r.text = rodape
		col.add_child(r)
	var teclas := "[Z] ampliar    " + ("[R] virar a foto    " if verso != "" else "") + "[E] fechar"
	var k := _rotulo(15, Color(0.7, 0.7, 0.65))
	k.text = teclas
	col.add_child(k)
	var modo := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # o mouse solto: a rodinha rola o texto
	await get_tree().create_timer(0.3).timeout   # o mesmo E que abriu não fecha
	var aberto := true
	var grande := false
	var no_bot := Estado.has_meta("bot")
	var t_bot := 0.0
	while aberto:
		await get_tree().process_frame
		t_bot += get_process_delta_time()
		if Input.is_action_just_pressed("usar") or Input.is_action_just_pressed("pular_fala") or Input.is_action_just_pressed("pausa") or (no_bot and t_bot > 1.5):
			aberto = false
		elif Input.is_action_just_pressed("ampliar"):   # a imagem enche a tela (some o texto)
			grande = not grande
			col.visible = not grande
			var a2 := tela.y * (0.98 if grande else 0.86)
			foto.custom_minimum_size = Vector2(min(a2 * asp, tela.x * 0.98), min(a2, tela.x * 0.98 / asp))
		elif Input.is_action_just_pressed("virar") and verso != "":
			foto.visible = not foto.visible
			atras.visible = not foto.visible
	Input.mouse_mode = modo
	fundo.queue_free()
	_papel = null
	_papel_fechou.emit()

