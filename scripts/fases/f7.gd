extends Fase
## FASE 7: a decisão (domingo, 0h40). Portada de f7(), telefoneDisco(), numeroIndisponivel()
## e ligaHomem() de referencia/index.html.
##
## A bronca no sofá → "Liga pro Antônio" → o telefone de disco da sala, com a lista do lado:
## o seu Antônio (ninguém atende) e a polícia (190: "Uma hora, no mínimo"). Quem pegou o número
## do homem de capa na festa (e não foi grosso com o Osmair) pode ligar pra ele: 9 0471-1313.
## Qualquer outro número dá "indisponível". → "Nós dois. Eu com a espingarda na frente..."
## A fase 7B (o cerco) começa daqui.
##
## Como discar: clique no furo do número (ou digite os números no teclado), depois "Ligar" (Enter).

const NUM_HOMEM := "904711313"
const NUM_ANTONIO := "37120457"
const LISTA_TEL := [["Seu Antônio (leite)", NUM_ANTONIO], ["Polícia", "190"], ["Açougue do Tonho", "37120388"],
	["Vendinha do Jegue", "37120216"], ["Roberto", "37120731"], ["Capela São José (padre Geraldo)", "37120105"],
	["Posto de saúde", "37120640"], ["Comadre Cida", "37120592"]]

signal _tel_fim(num: String)
var _bot_nums: Array = [NUM_ANTONIO, "190"]

static func fmt_num(d: String) -> String:
	if d.length() == 9:
		return d[0] + " " + d.substr(1, 4) + "-" + d.substr(5)
	if d.length() == 8:
		return d.substr(0, 4) + "-" + d.substr(4)
	return d

## Fala com o personagem mexendo a boca (anim "Falando")
func diz(p: NPC, nome: String, txt: String) -> void:
	p.tocar("Falando")
	await ui.falar(nome, txt)
	p.tocar("Parado")

func rodar() -> void:
	main.hora("madrugada")
	await ui.card("Domingo, 0h40", "", 2.2)
	luzes(["cozinha", "sala", "fogao"])
	jog.lanterna.visible = false
	mundo.porta("casa", false, 0.0)   # a casa toda fechada, como quem se esconde
	# a bronca: Mateus sentado no sofá da sala, o vô e a vó de pé na frente dele
	var sofa := mundo.ponto("sofa")
	var vo := npc("vo")
	var vovo := npc("vovo")
	var pv := Mundo.HS(2.75, 2.6)
	var pg := Mundo.HS(3.85, 2.6)
	put(sofa.x, sofa.y + 0.05, pv.x, pv.y)
	jog.pode_mover = false
	jog.altura_olhos = 1.0   # sentado
	vo.por(pv.x, pv.y, sofa)
	vovo.por(pg.x, pg.y, sofa)
	vo.tocar("Parado")
	vovo.tocar("Parado")
	await olhar(pv.x, 1.45, pv.y, 0.05)
	await ui.fade(0, 1)
	await diz(vo, "Vô", "Eu te avisei, Mateus! Eu e sua vó te avisamos!")
	await diz(vovo, "Vó", "A gente falou pra num ir nessa festa! Na quaresma, menino! Cê quase matou a gente do coração!")
	await diz(vo, "Vô", "Cê podia tá morto agora. Morto!")
	await conversa([
		["Desculpa, vô... Mas o Lucas tá lá fora.", []],
		["A gente tem que voltar lá!", [["Vô", "Voltar? Cê viu o tamanho daquele trem?"]]],
		["Eu sei que errei. Mas o Lucas precisa da gente.", [["Vó", "Ai, meu Deus... O menino tem razão, Monteiro."]]],
	])
	create_tween().tween_property(jog, "altura_olhos", 1.62, 0.3)   # levanta do sofá
	await esperar(0.3)
	await ui.falar("Mateus", "Ele tava vivo, vô. Eu vi. Se a gente ficar esperando, ele morre.")
	jog.pode_mover = true
	await diz(vo, "Vô", "...Liga pro Antônio. O telefone tá ali. A lista de telefone tá do lado dele, na cômoda.")
	# 40ª leva: o telefone de disco de verdade
	obj("Ligar pro seu Antônio")
	obj("Ligar pra polícia (190)")
	var tel := mundo.ponto("telefone")
	var feito_a := false
	var feito_p := false
	var ligou_homem := false
	while not feito_a or not feito_p:
		await act("Usar o telefone", tel.x - 0.3, tel.y, 1.7, 1.0, 0.3)
		jog.pode_mover = false
		var num: String = await telefone_disco()
		if num == NUM_ANTONIO:
			_chama(2)
			await esperar(8.4)
			await pensar_w("Nada ainda. Ninguém atende lá." if feito_a else "Chama, chama... Ninguém atende.", 2.6)
			if not feito_a:
				feito_a = true
				feito("Ligar pro seu Antônio")
		elif num == "190":
			_chama(1)
			await esperar(2.6)
			if not feito_p:
				await ui.falar("Policial (telefone)", "Polícia Militar... Fazenda do seu Monteiro? Rapaz, a viatura tá do outro lado do município. Uma hora, no mínimo.")
				feito_p = true
				feito("Ligar pra polícia (190)")
			else:
				await ui.falar("Policial (telefone)", "Já anotei, rapaz. A viatura vai assim que puder.")
		elif num == NUM_HOMEM and Estado.sina_falou and not Estado.grosso_osmair and not ligou_homem:
			await _liga_homem()
			ligou_homem = true
		elif num == NUM_HOMEM and ligou_homem:
			_chama(2)
			await esperar(8.4)
			await pensar_w("Chama, chama... Agora ele num atende.", 2.6)
		elif num != "":
			await _indisponivel()
		jog.pode_mover = true
	vo.olhar(jog.global_position)
	vovo.olhar(jog.global_position)
	await diz(vo, "Vô", "Uma hora... O menino num aguenta uma hora.")
	await conversa([
		["Então a gente vai, vô. Agora.", [["Vô", "Calma, menino. Deixa eu pensar..."]]],
		["E o seu Antônio? Ninguém atende lá?", [["Vó", "Tocou, tocou e nada. Deus queira que ele esteja só dormindo."]]],
		["(ficar em silêncio)", [["Vô", "..."]]],
	])
	await diz(vo, "Vô", "Escuta, Mateus. O Lucas ficou lá na beira do milho. Se ele ainda tiver lá, caído...")
	await ui.falar("Mateus", "Então vamo lá buscar ele, vô! Agora!")
	await diz(vo, "Vô", "Nós dois. Eu com a espingarda na frente, cê atrás de mim com a lanterna. Deixa eu só pegar os cartucho...")
	# a fase 7B começa com os dois onde estão agora
	Estado.set_meta("f7_vo", Vector2(vo.no.global_position.x, vo.no.global_position.z))
	Estado.set_meta("f7_vovo", Vector2(vovo.no.global_position.x, vovo.no.global_position.z))

## O telefone tocando do outro lado (chamaTel do navegador)
func _chama(n: int) -> void:
	for i in n:
		get_tree().create_timer(i * 4.3).timeout.connect(func(): Estado.tocar("tel_chama", null, -6.0))

func _indisponivel() -> void:
	Estado.tocar("tel_toca", null, -12.0)
	await esperar(1.1)
	await ui.falar("Gravação", "O número chamado está indisponível no momento. Por favor, tente mais tarde.")

## Ligou pro homem de capa (ligaHomem do navegador)
func _liga_homem() -> void:
	var q := "???"
	_chama(1)
	await esperar(2.4)
	await ui.falar(q, "Vejo que precisa da minha ajuda.")
	await ui.falar("Mateus", "Moço?! Sou eu, o Mateus, da festa! Tem uma fera aqui... um lobisomem! Ele pegou o Lucas e tá atrás da gente!")
	await ui.falar(q, "Fica calmo, moleque.")
	await ui.falar(q, "Eu vou resolver o problema.")
	Estado.tocar("tel_toca", null, -10.0)
	await ui.falar("Mateus", "Alô? ALÔ?")
	await pensar_w("Desligou... Ele num deve ter acreditado em mim.", 3)
	Estado.sina_ligou = true
	Estado.salvar()

# ---------- o telefone de disco (telefoneDisco do navegador) ----------
## Abre o telefone e a lista. Devolve o número discado ("" = desligou).
func telefone_disco() -> String:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Estado.tocar("chave", null, -10.0)
	var tela := ColorRect.new()
	tela.color = Color(0, 0, 0, 0.72)
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(tela)
	var centro := CenterContainer.new()   # deixa o telefone e a lista no meio da tela
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tela.add_child(centro)
	var lin := HBoxContainer.new()
	lin.add_theme_constant_override("separation", 28)
	centro.add_child(lin)
	# o disco, o número discado e os botões
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	lin.add_child(col)
	var num_l := Label.new()
	num_l.text = " "
	num_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num_l.add_theme_font_size_override("font_size", 28)
	num_l.add_theme_color_override("font_color", Color(0.95, 0.91, 0.82))
	col.add_child(num_l)
	var disco := Disco.new()
	disco.custom_minimum_size = Vector2(300, 300)
	col.add_child(disco)
	var aj := Label.new()
	aj.text = "Clique no furo do número (ou digite) · depois de discar tudo, aperte Ligar"
	aj.add_theme_font_size_override("font_size", 12)
	aj.add_theme_color_override("font_color", Color(0.8, 0.75, 0.62))
	aj.autowrap_mode = TextServer.AUTOWRAP_WORD
	aj.custom_minimum_size.x = 300
	aj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(aj)
	var bts := HBoxContainer.new()
	bts.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(bts)
	var b_apaga := Button.new()
	b_apaga.text = "Apagar"
	var b_liga := Button.new()
	b_liga.text = "Ligar [Enter]"
	var b_des := Button.new()
	b_des.text = "Desligar"
	for b in [b_apaga, b_liga, b_des]:
		bts.add_child(b)
	# a lista de telefones, num papel
	var papel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.94, 0.9, 0.81)
	sb.set_content_margin_all(14)
	papel.add_theme_stylebox_override("panel", sb)
	papel.rotation_degrees = 1.5
	lin.add_child(papel)
	var lista := VBoxContainer.new()
	papel.add_child(lista)
	var tit := Label.new()
	tit.text = "TELEFONES"
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit.add_theme_color_override("font_color", Color(0.13, 0.13, 0.13))
	lista.add_child(tit)
	for par in LISTA_TEL:
		var l := HBoxContainer.new()
		var a := Label.new()
		a.text = par[0]
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := Label.new()
		b.text = fmt_num(par[1])
		for x in [a, b]:
			x.add_theme_color_override("font_color", Color(0.13, 0.13, 0.13))
			x.add_theme_font_size_override("font_size", 15)
			l.add_child(x)
		l.add_theme_constant_override("separation", 18)
		lista.add_child(l)
	# a lógica: os números discados, apagar, ligar
	var estado := {"digs": "", "quer": false, "fim": false}
	var sai := func(v: String):
		if estado.fim:
			return
		estado.fim = true
		_tel_fim.emit(v)
	var liga := func():
		if disco.ocupado():
			estado.quer = true
		elif estado.digs != "":
			sai.call(estado.digs)
	disco.discou.connect(func(d: String):
		estado.digs = (estado.digs + d).substr(0, 11)
		num_l.text = fmt_num(estado.digs)
		if estado.quer and not disco.ocupado():
			liga.call())
	b_liga.pressed.connect(liga)
	b_des.pressed.connect(func(): sai.call(""))
	b_apaga.pressed.connect(func():
		if disco.fila.size() > 0:
			disco.fila.pop_back()
		elif not disco.ocupado() and estado.digs != "":
			estado.quer = false
			estado.digs = estado.digs.substr(0, estado.digs.length() - 1)
			num_l.text = fmt_num(estado.digs) if estado.digs != "" else " ")
	disco.teclado = func(ev: InputEventKey):   # números, Enter, Backspace e Esc pelo teclado
		if ev.keycode >= KEY_0 and ev.keycode <= KEY_9:
			disco.disca(str(ev.keycode - KEY_0))
		elif ev.keycode >= KEY_KP_0 and ev.keycode <= KEY_KP_9:
			disco.disca(str(ev.keycode - KEY_KP_0))
		elif ev.keycode == KEY_ENTER or ev.keycode == KEY_KP_ENTER:
			liga.call()
		elif ev.keycode == KEY_BACKSPACE:
			b_apaga.pressed.emit()
		elif ev.keycode == KEY_ESCAPE:
			sai.call("")
	if Estado.has_meta("bot"):   # o robô de teste disca sozinho
		var nb: String = _bot_nums.pop_front() if _bot_nums.size() > 0 else "190"
		for d in nb:
			disco.disca(d)
		estado.quer = true
	var num: String = await _tel_fim
	tela.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return num

## O disco do telefone, desenhado na tela. Os furos giram até o batente e voltam fazendo os cliques.
class Disco extends Control:
	signal discou(d: String)
	const ORD := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
	const STOP := 58.0 * PI / 180.0
	const PASSO := 31.0 * PI / 180.0
	var rot := 0.0
	var alvo := 0.0
	var volta := false
	var dig := ""
	var pulsos := 0
	var pul_t := 0
	var fila: Array = []
	var teclado: Callable

	func ang(i: int) -> float:
		return STOP - PASSO * (i + 1.1)

	func ocupado() -> bool:
		return dig != "" or fila.size() > 0

	func disca(d: String) -> void:
		if dig != "":
			fila.append(d)
			return
		dig = d
		alvo = PASSO * (ORD.find(d) + 1.1)
		volta = false
		pulsos = 10 if d == "0" else int(d)
		pul_t = 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _input(ev: InputEvent) -> void:
		if ev is InputEventKey and ev.pressed and not ev.echo and teclado.is_valid():
			teclado.call(ev)
			get_viewport().set_input_as_handled()

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var r := size.x * 0.5
			var c: Vector2 = ev.position - size * 0.5
			for i in ORD.size():
				var a := ang(i)
				if c.distance_to(Vector2(cos(a), sin(a)) * r * 0.66) < r * 0.125 * 1.25:
					disca(ORD[i])

	func _process(dt: float) -> void:
		dt = minf(dt, 0.25)
		if dig != "":
			if not volta:
				rot = minf(alvo, rot + dt * 7.5)
				if rot >= alvo:
					volta = true
					pul_t = 0
			else:
				rot = maxf(0.0, rot - dt * 4.2)
				var quer := floori((1.0 - rot / alvo) * pulsos)
				while pul_t < quer:
					pul_t += 1
					if pul_t % 3 == 1:
						Estado.tocar("chave", null, -22.0, 2.2)
				if rot <= 0:
					var d := dig
					dig = ""
					discou.emit(d)
					if fila.size() > 0:
						disca(fila.pop_front())
		queue_redraw()

	func _draw() -> void:
		var r := size.x * 0.5
		var c := size * 0.5
		var f := ThemeDB.fallback_font
		draw_circle(c, r * 0.98, Color(0.08, 0.08, 0.08))   # corpo
		draw_circle(c, r * 0.88, Color(0.91, 0.88, 0.78))   # a placa dos números (parada)
		for i in ORD.size():   # os números na placa
			var a := ang(i)
			var p := c + Vector2(cos(a), sin(a)) * r * 0.66
			draw_string(f, p + Vector2(-r * 0.05, r * 0.05), ORD[i], HORIZONTAL_ALIGNMENT_CENTER, r * 0.1, int(r * 0.13), Color(0.1, 0.1, 0.1))
		# o disco preto, girado: um anel escuro entre os furos
		var pts := 64
		for k in pts:
			var a0 := TAU * k / pts
			var a1 := TAU * (k + 1) / pts
			var fura := false
			for i in ORD.size():
				var ah := ang(i) + rot
				if absf(wrapf((a0 + a1) * 0.5 - ah, -PI, PI)) < 0.2:
					fura = true
			if not fura:
				draw_colored_polygon(PackedVector2Array([c + Vector2(cos(a0), sin(a0)) * r * 0.86, c + Vector2(cos(a1), sin(a1)) * r * 0.86,
					c + Vector2(cos(a1), sin(a1)) * r * 0.36, c + Vector2(cos(a0), sin(a0)) * r * 0.36]), Color(0.05, 0.05, 0.05))
			else:   # perto de um furo: só as bordas do disco
				for faixa in [[0.79, 0.86], [0.36, 0.53]]:
					draw_colored_polygon(PackedVector2Array([c + Vector2(cos(a0), sin(a0)) * r * faixa[1], c + Vector2(cos(a1), sin(a1)) * r * faixa[1],
						c + Vector2(cos(a1), sin(a1)) * r * faixa[0], c + Vector2(cos(a0), sin(a0)) * r * faixa[0]]), Color(0.05, 0.05, 0.05))
		for i in ORD.size():   # a borda de cada furo
			var ah := ang(i) + rot
			draw_arc(c + Vector2(cos(ah), sin(ah)) * r * 0.66, r * 0.125, 0, TAU, 24, Color(0.18, 0.18, 0.18), 2.0)
		draw_circle(c, r * 0.34, Color(0.85, 0.81, 0.71))   # o miolo
		draw_string(f, c + Vector2(-r * 0.3, -r * 0.02), "FAZENDA", HORIZONTAL_ALIGNMENT_CENTER, r * 0.6, int(r * 0.08), Color(0.35, 0.11, 0.08))
		draw_string(f, c + Vector2(-r * 0.3, r * 0.1), "MONTEIRO", HORIZONTAL_ALIGNMENT_CENTER, r * 0.6, int(r * 0.08), Color(0.35, 0.11, 0.08))
		draw_line(c + Vector2(cos(STOP), sin(STOP)) * r * 0.62, c + Vector2(cos(STOP), sin(STOP)) * r * 0.92, Color(0.72, 0.72, 0.72), r * 0.04)   # o batente
