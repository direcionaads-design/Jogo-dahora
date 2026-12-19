extends Fase
## FASE 2: a cozinha com a vó (sábado, 11h20). Portada da função f2() de referencia/index.html.
## Descascar a mandioca (minigame da faca) → pôr a mesa → a vó conta do lobisomem pactuado,
## do bisavô que viu um, e de como quebrar a maldição (desvirar as roupas) → medalhinha de
## São Bento → sal grosso na soleira (um vulto espia pela janela do quarto dos avós) → almoço.
##
## Simplificação (pra fazer depois): sem o placar com "refazer" no fim da mandioca.

const VO_FOGAO := Vector2(-5.175, -5.093)
const FOGAO := Vector2(-5.375, -5.773)

var _coisas: Array[Node3D] = []    # o que a fase cria (some no fim)

func rodar() -> void:
	main.hora("manha")
	jog.lanterna.visible = false
	await ui.card("Sábado, 11h20", "", 2.2)
	limite = LIMITE_FAZENDA
	Estado.musica("dia", -18.0)
	mundo.porta("casa", true, 0.0)
	mundo.porta("avos", true, 0.0)
	var vovo := npc("vovo")
	vovo.por(VO_FOGAO.x, VO_FOGAO.y, FOGAO)
	vovo.tocar("Parado")
	luzes(["fogao"])
	# a tábua com as mandiocas, os pratos no guarda-louça e o pote de sal
	var mand := _mandioca()
	var it: Dictionary = mundo.pontos["it"]
	var pilha := _pratos(["Pilha_de_pratos"], 1.25)
	var pp: Array = it["pratos"]["p"]
	pilha.global_position = Vector3(pp[0], pp[1], pp[2] - 0.3 * 1.25)
	var sal := mundo.criar("pote_de_sal", _v3(it["salPote"]["p"]), 0.4)
	sal.scale = Vector3.ONE * 1.1
	_coisas.append(sal)
	# o Billy dormindo na varanda, do lado da vasilha
	var billy := npc("billy")
	var pb := mundo.H(-2.6, 5.9)
	billy.por(pb.x, pb.y)
	billy.no.rotation.y = 0.4
	billy.tocar("Deitado")
	var carinho := carinho_billy(billy)
	radio("radio_chora", Vector3(-2.13, 1.75, -4.903), -16.0)   # o radinho da cozinha toca "Chora Viola"
	var lugar := mundo.HM(-1.9, -0.3)
	put(lugar.x, lugar.y, VO_FOGAO.x, VO_FOGAO.y)
	await ui.fade(0, 1)
	vovo.olhar(jog.global_position)
	vovo.tocar("Falando")
	await ui.falar("Vó", "Ô Mateus, me ajuda aqui. Descasca essa mandioca pra mim, que eu vou fazer pro almoço.")
	vovo.tocar("Parado")
	obj("Descascar a mandioca")
	obj("Pôr a mesa")
	var tel := mundo.ponto("telefone")
	var testar := func(_j):
		var ch = Estado.tocar("rasga_chiado", Vector3(tel.x, 1.0, tel.y), -14.0)
		get_tree().create_timer(2.2).timeout.connect(func():
			if is_instance_valid(ch):
				ch.queue_free())
		pensar("Só chiado. Esse telefone é mais velho que eu.", 3)
	var telefone := opcao("Testar o telefone", tel.x, tel.y, testar, 1.8, 1.0, 0.3)
	await act("Descascar mandioca", mand.raiz.global_position.x, mand.raiz.global_position.z, 1.8, 0.9, 0.35)
	await mg_mandioca(mand)
	feito("Descascar a mandioca")
	await act("Pegar os pratos no guarda-louça", pp[0], pp[2], 1.8, 1.0)
	pilha.visible = false
	Estado.tocar("bater", Vector3(pp[0], 1, pp[2]), -18.0, 2.4)   # tlim dos pratos
	var pm: Array = it["pratosMesa"]["p"]
	await act("Arrumar os pratos na mesa", pm[0], pm[2], 1.9, 0.9, 0.5)
	var pratos := _pratos_mesa(Vector3(pm[0], pm[1], pm[2]))
	feito("Pôr a mesa")
	# a conversa: o lobisomem pactuado
	vovo.olhar(jog.global_position)
	vovo.tocar("Falando")
	await ui.falar("Vó", "Seu vô me contou que cê tava debochando do lobisomem lá no curral.")
	await conversa([
		["Ah, vó, eu só falei que essas coisas num existem.", []],
		["Foi ele que começou, vó! Falando de galinha sumida.", [["Vó", "Começou porque é verdade, uai. E cê num precisava rir."]]],
		["Debochando não, vó... eu só fiquei curioso.", [["Vó", "Curiosidade é bom. Deboche é que num é."]]],
	])
	await ui.falar("Vó", "Mateus, na quaresma o bicho anda solto. Principalmente nas sexta-feira. Num é brincadeira não.")
	await conversa([
		["E como é que alguém vira lobisomem?", []],
		["Por que justo na quaresma?", [["Vó", "Porque é tempo de penitência, e o que é ruim aproveita. Cê sabe como é que alguém vira lobisomem?"], ["Mateus", "Num faço ideia."]]],
		["Vó, a senhora acredita mesmo nisso?", [["Vó", "Acredito no que meu pai viu com os olho dele. Mas primeiro escuta como é que alguém vira o bicho."]]],
	])
	Estado.musica("mus_escuro", -30.0)   # um zumbido baixinho de medo (o G.drone do navegador)
	radio_volume(-26.0)
	await ui.falar("Vó", "Tem lobisomem de sina, que nasce assim, sétimo filho homem... Mas o pior é o pactuado.")
	await ui.falar("Mateus", "Pactuado?")
	await ui.falar("Vó", "É quando um homem faz pacto com coisa ruim. Usa magia de livro, desses livro amaldiçoado, pra virar fera por vontade própria.")
	await ui.falar("Vó", "A lenda diz que o homem tira a roupa, vira ela do avesso e se rola num lugar onde um animal já tenha deitado. Aí ele vira o bicho.")
	await ui.falar("Mateus", "E quem te contou isso, vó?")
	await ui.falar("Vó", "Meu pai. Seu bisavô. Ele contava isso pra gente na beira do fogão, todo ano na quaresma.")
	await conversa([
		["E a senhora acreditava?", [["Vó", "Ele num era homem de inventar história, Mateus."]]],
		["Ele contava pra assustar vocês, né?", [["Vó", "Assustar? Ele ficava branco quando contava. Branco igual esse polvilho."]]],
		["(continuar descascando, em silêncio)", [["Vó", "..."]]],
	])
	Estado.musica_volume(-24.0, 3.0)
	await ui.falar("Vó", "E ele num contava de ouvir falar não, viu? Ele viu um.")
	if Estado.lenda == 3:   # o Mateus escolheu essa história ontem à noite: aí ela revela de quem era
		await ui.falar("Vó", "Lembra da história de ontem? Do bicho que pede licença?")
		await ui.falar("Mateus", "Do homem da fazenda Água Limpa... que viu o vizinho na porta com os olho branco?")
		Estado.musica_volume(-18.0, 2.0)
		Estado.tocar("coracao", null, -4.0)
		await ui.falar("Vó", "O Tião da história era o meu pai, Mateus. Sebastião. Seu bisavô.")
		await ui.falar("Vó", "Eu era menina quando ele voltou daquela fazenda. Chegou de madrugada, branco que nem papel, e a primeira coisa que fez foi pregar uma tranca nova na nossa porta.")
		await pensar_w("(\"Abre só um pouquinho. Tá muito frio aqui fora...\")", 2.6)
		await ui.falar("Vó", "Ele dizia que o bicho era alto, curvado, os braço comprido demais... e que fedia a carniça. Nunca mais abriu a porta pra ninguém depois que escurecia. Nem pra parente.")
	else:
		await ui.falar("Vó", "Uma quaresma ele pegou serviço numa fazenda longe, sozinho. Voltou de lá antes do tempo, branco que nem papel.")
		await ui.falar("Vó", "Dizia que o bicho era alto, curvado, os braço comprido demais... e que fedia a carniça. E nunca mais abriu a porta pra ninguém depois que escurecia.")
	await ui.falar("Mateus", "...E como faz pra acabar com isso?")
	await ui.falar("Vó", "Pra quebrar a maldição tem que achar as roupas dele e desvirar. Desvirou a roupa, o feitiço quebra e ele volta a ser gente.")
	await ui.falar("Vó", "Mas ninguém tem coragem de chegar perto. Meu pai mesmo nunca teve.")
	Estado.musica("dia", -18.0)
	radio_volume(-16.0)
	await ui.falar("Vó", "Toma. É uma medalhinha de São Bento. Põe no pescoço e num tira, ouviu?")
	Estado.tocar("chave", null, -10.0, 1.6)
	await pensar_w("(Mateus põe a medalha no pescoço)", 2)
	await conversa([
		["Obrigado, vó.", [["Vó", "Deus te proteja, meu filho."]]],
		["Vó, isso é superstição...", [["Vó", "Superstição ou não, cê usa. Faz isso pela sua vó."]]],
		["Vou usar, vó. Prometo.", [["Vó", "Promessa feita pra vó é promessa feita pra santo, hein."]]],
	])
	await ui.falar("Vó", "Agora pega aquele sal grosso ali e joga na soleira da porta. É pra num entrar coisa ruim.")
	vovo.tocar("Parado")
	obj("Jogar sal grosso na soleira da porta")
	var ps: Array = it["salPote"]["p"]
	await act("Pegar o sal grosso", ps[0], ps[2], 1.7, ps[1] + 0.1)
	sal.visible = false
	_vulto_janela_avos()
	var soleira := mundo.H(0, 3.6)
	await act("Jogar sal na soleira", soleira.x, soleira.y, 1.6, 0.4)
	Estado.tocar("comer", Vector3(0, 0.3, 4.2), -10.0, 1.8)   # os grãos caindo
	_sal_soleira()
	feito("Jogar sal grosso na soleira da porta")
	vulto_some()   # ninguém viu: ele já não está mais lá
	_serve_pratos(pratos)   # a vó serve o almoço nos pratos de ágata
	obj("Almoçar")
	var mesa := mundo.ponto("mesa")
	await act("Sentar pra almoçar", mesa.x, mesa.y, 3.4, 0.75, 1.4)   # vale de qualquer lado da mesa
	feito("Almoçar")
	telefone.queue_free()
	carinho.queue_free()
	await ui.fade(1, 1.2)
	radio_off()
	luzes([])
	for c in _coisas:
		if is_instance_valid(c):
			c.queue_free()
	terminou.emit()

func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func radio_volume(db: float) -> void:
	if is_instance_valid(_radio):
		create_tween().tween_property(_radio, "volume_db", db, 1.5)

# ------------------------------------------------------------------ a mandioca
## A tábua, as mandiocas, a bacia d'água e a faca em cima da mesa (buildMandioca do navegador).
## As 6 rodelas: casca marrom por fora e o miolo branco dentro.
class Mandioca:
	var raiz: Node3D
	var modelo: Node3D
	var faca: Node3D
	var pecas: Array = []    # [{no, casca, p0, voa}]

func _mandioca() -> Mandioca:
	var m := Mandioca.new()
	var mesa := mundo.ponto("mesa")
	m.raiz = Node3D.new()
	mundo.add_child(m.raiz)
	m.raiz.global_position = Vector3(mesa.x + 0.5, 0.79, mesa.y)
	m.raiz.rotation.y = PI / 2   # a tábua de frente pra cadeira da ponta (a bacia do outro lado)
	_coisas.append(m.raiz)
	m.modelo = mundo.criar("mandioca_bacia", Vector3.ZERO)
	m.modelo.reparent(m.raiz, false)
	m.modelo.position = Vector3(0.25, 0, -0.3)   # a tábua do modelo fica bem embaixo das rodelas
	for n in ["Mandioca_solta", "Pedacos_na_bacia", "Faca"]:
		var p := peca(m.modelo, n)
		if p:
			p.visible = false
	# a faca (a do modelo fica escondida: esta aqui é a que se mexe)
	m.faca = Node3D.new()
	m.raiz.add_child(m.faca)
	m.faca.position = Vector3(0.03, 0.14, 0.02)
	var lam := MeshInstance3D.new()
	var bl := BoxMesh.new()
	bl.size = Vector3(0.17, 0.035, 0.004)
	lam.mesh = bl
	lam.material_override = _mat(Color(0.78, 0.8, 0.82), 0.3, 0.8)
	lam.position = Vector3(0.09, -0.012, 0)
	m.faca.add_child(lam)
	var cabo := MeshInstance3D.new()
	var bc := BoxMesh.new()
	bc.size = Vector3(0.11, 0.03, 0.02)
	cabo.mesh = bc
	cabo.material_override = _mat(Color(0.23, 0.14, 0.09))
	cabo.position = Vector3(-0.05, -0.012, 0)
	m.faca.add_child(cabo)
	m.faca.visible = false
	var miolo_m := _mat(Color(0.95, 0.92, 0.82))
	var casca_m := _mat(Color(0.37, 0.23, 0.13), 0.95)
	for k in 6:
		var x := -0.19 + k * 0.066
		var no := Node3D.new()
		m.raiz.add_child(no)
		no.position = Vector3(x, 0.07, 0)
		var miolo := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		var r: float = [0.026, 0.035, 0.036, 0.034, 0.026, 0.018][k] * 0.9
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = 0.06
		miolo.mesh = cm
		miolo.material_override = miolo_m
		miolo.rotation.z = PI / 2
		no.add_child(miolo)
		# a casca marrom por fora (no navegador, quando falta o modelo, ela é feita assim também)
		var casca := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.top_radius = r + 0.008
		cc.bottom_radius = r + 0.006
		cc.height = 0.064
		casca.mesh = cc
		casca.material_override = casca_m
		casca.rotation.z = PI / 2
		no.add_child(casca)
		no.visible = false
		m.pecas.append({"no": no, "casca": casca, "p0": no.position, "voa": -1.0})
	return m

## O minigame da mandioca (mgMandioca): o marcador vai e volta na barra; clique ou E no verde
func mg_mandioca(m: Mandioca) -> void:
	jog.pode_mover = false
	var mi := peca(m.modelo, "Mandiocas_inteiras")
	if mi:
		mi.visible = false
	for p in m.pecas:
		p.no.visible = true
		p.casca.visible = true
		p.no.position = p.p0
		p.no.rotation = Vector3.ZERO
		p.voa = -1.0
	m.faca.visible = true
	var r := m.raiz.global_position
	put(r.x + 0.62, r.z, r.x, r.z)
	await olhar(r.x, 0.82, r.z, 0.6)
	var fov0 := jog.cam.fov
	create_tween().tween_property(jog.cam, "fov", fov0 * 0.7, 0.6)   # chega perto da tábua
	# a barra embaixo, com a faixa verde e o marcador
	var caixa := Control.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(caixa)
	_texto(caixa, "Clique ou aperte E quando o marcador estiver no verde!", 0.09, 17, Color.WHITE)
	var fb := _texto(caixa, "", 0.145, 15, Color(0.95, 0.76, 0.18))
	var cont := _texto(caixa, "", 0.88, 14, Color.WHITE)
	var barra := ColorRect.new()
	barra.color = Color(0.08, 0.06, 0.05, 0.8)
	barra.anchor_left = 0.5
	barra.anchor_right = 0.5
	barra.anchor_top = 0.8
	barra.anchor_bottom = 0.8
	barra.offset_left = -210
	barra.offset_right = 210
	barra.offset_bottom = 22
	caixa.add_child(barra)
	var zona := ColorRect.new()
	zona.color = Color(0.25, 0.68, 0.29)
	barra.add_child(zona)
	var mk := ColorRect.new()
	mk.color = Color.WHITE
	barra.add_child(mk)
	var precisa := m.pecas.size()
	var feitos := 0
	var x := 0.0
	var dir := 1.0
	var vel := 0.75
	var zx := 0.0
	var zw := 0.2
	var trava := 0.0
	var tempo := 0.0
	var golpe := {}
	var bot := Estado.has_meta("bot")
	zx = 0.1 + randf() * (0.8 - zw)
	_apertou = false
	while true:
		var dt := get_process_delta_time()
		tempo += dt
		if _apertou:
			_apertou = false
			if tempo >= trava and feitos < precisa:
				trava = tempo + 0.35
				var folga := 0.018 + (0.012 if feitos == precisa - 1 else 0.0)
				if x >= zx - folga and x <= zx + zw + folga:   # corte certo: a faca desce e a casca sai
					golpe = {"t": tempo, "p": m.pecas[feitos]}
					feitos += 1
					fb.text = ["Isso!", "Bonito!", "Tá pegando o jeito!", "Caprichado!"][feitos % 4]
					Estado.tocar("bater", r + Vector3(0, 0.1, 0), -14.0, 2.6)
					vel = min(1.15, vel + 0.08)
					zw = max(0.14, 0.24 - feitos * 0.02)   # a faixa nova, mais estreita
					zx = 0.1 + randf() * (0.8 - zw)
				else:
					golpe = {"t": tempo, "p": null}
					fb.text = "Ai! Quase cortei o dedo..."
					Estado.tremor = 0.35
					Estado.tinta_vermelha = 0.2
					get_tree().create_timer(0.2).timeout.connect(func(): Estado.tinta_vermelha = 0.0)
		# o marcador só anda depois de julgar o clique (em passinhos de 1/60 s, pra não
		# pular a faixa verde quando o jogo trava; o robô de teste aperta no meio da faixa)
		var resto := dt
		while feitos < precisa and resto > 0.0:
			var h: float = min(resto, 1.0 / 60.0)
			resto -= h
			x += dir * vel * h
			if x > 1.0:
				x = 1.0
				dir = -1.0
			if x < 0.0:
				x = 0.0
				dir = 1.0
			if bot and tempo >= trava and absf(x - (zx + zw / 2.0)) < zw * 0.3:
				_apertou = true
				break
		var w := barra.size.x
		zona.position = Vector2(w * zx, 0)
		zona.size = Vector2(w * zw, barra.size.y)
		mk.position = Vector2(w * x - 2.5, -2)
		mk.size = Vector2(5, barra.size.y + 4)
		cont.text = "Pedaços descascados %d/%d" % [feitos, precisa]
		_faca_tick(m, golpe, tempo, dt)
		if feitos >= precisa and tempo - golpe.t > 0.6:
			break
		await get_tree().process_frame
	# espera os últimos pedaços chegarem na bacia
	var fim := tempo + 0.8
	while tempo < fim:
		var dt := get_process_delta_time()
		tempo += dt
		_faca_tick(m, golpe, tempo, dt)
		await get_tree().process_frame
	caixa.queue_free()
	create_tween().tween_property(jog.cam, "fov", fov0, 0.4)
	jog.pode_mover = true
	await esperar(0.4)
	m.raiz.visible = false

## A faca paira sobre o próximo pedaço, desce rápido no golpe e volta; a casca sai
## e o miolo branco vai pra bacia d'água (mandiocaTick do navegador)
func _faca_tick(m: Mandioca, g: Dictionary, tempo: float, dt: float) -> void:
	var k: float = (tempo - g.t) / 0.28 if not g.is_empty() else 9.0
	var feitas := m.pecas.filter(func(p): return not p.casca.visible).size()
	var alvo = m.pecas[min(m.pecas.size() - 1, feitas)]
	var fx: float = alvo.p0.x + 0.03
	var desce := sin(min(1.0, k) * PI) if k < 1.0 else 0.0
	m.faca.position = Vector3(lerp(m.faca.position.x, fx, min(1.0, dt * 10.0)), 0.14 - desce * 0.11 + sin(tempo * 3.0) * 0.005, 0.02)
	m.faca.rotation = Vector3(0, 0, -0.25 + desce * 0.25)
	if not g.is_empty() and g.p != null and k > 0.45 and g.p.casca.visible:
		g.p.casca.visible = false
		g.p.voa = 0.0
	var bacia := Vector3(0.55, 0.09, -0.3)
	for p in m.pecas:
		if p.voa >= 0.0 and p.voa < 1.0:
			p.voa = min(1.0, p.voa + dt * 1.6)
			var u: float = p.voa
			p.no.position = p.p0.lerp(bacia, u) + Vector3(0, sin(u * PI) * 0.12, 0)
			p.no.rotation = Vector3(0, u * 2.2, u * 1.5)
			if u >= 1.0:
				p.no.visible = false
				var pb := peca(m.modelo, "Pedacos_na_bacia")
				if pb:
					pb.visible = true

# ------------------------------------------------------------------ os pratos
## Um modelo pratos_mesa mostrando só algumas peças
func _pratos(mostrar: Array, escala: float) -> Node3D:
	var n := mundo.criar("pratos_mesa", Vector3.ZERO)
	n.scale = Vector3.ONE * escala
	for nome in ["Prato_raso", "Prato_fundo", "Prato_servido", "Comida", "Pilha_de_pratos"]:
		var p := peca(n, nome)
		if p:
			p.visible = false
	for nome in mostrar:
		var p := peca(n, nome)
		while p and p != n:   # mostra a peça e quem está acima dela
			p.visible = true
			p = p.get_parent() as Node3D
	_coisas.append(n)
	return n

## Os 3 pratos na mesa (vô, vó e Mateus): vazios e servidos (só um aparece de cada vez)
func _pratos_mesa(base: Vector3) -> Array:
	var lista := []
	for d in [[-0.7, 0.0, 0.3], [0.7, 0.0, -0.4], [0.0, -0.35, 1.1]]:
		var vazio := _pratos(["Prato_raso"], 1.15)
		vazio.global_position = base + Vector3(d[0], 0, d[1])
		vazio.rotation.y = d[2]
		var cheio := _pratos(["Prato_servido", "Comida"], 1.15)
		var off := Vector3(0.3 * 1.15, 0, 0).rotated(Vector3.UP, d[2])   # o prato servido fica a -0,3 no modelo
		cheio.global_position = base + Vector3(d[0], 0, d[1]) + off
		cheio.rotation.y = d[2]
		cheio.visible = false
		lista.append([vazio, cheio])
	return lista

func _serve_pratos(lista: Array) -> void:
	for par in lista:
		par[0].visible = false
		par[1].visible = true

## Os grãos de sal grosso na soleira da porta
func _sal_soleira() -> void:
	var r := Node3D.new()
	mundo.add_child(r)
	var p: Array = mundo.pontos["it"]["salSoleira"]["p"]
	r.global_position = Vector3(p[0], p[1], p[2])
	var bm := BoxMesh.new()
	bm.size = Vector3(0.03, 0.02, 0.03)
	var mat := _mat(Color(0.96, 0.96, 0.94), 0.4)
	for k in 60:
		var g := MeshInstance3D.new()
		g.mesh = bm
		g.material_override = mat
		g.position = Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.08, 0.08))
		g.rotation.y = randf() * TAU
		r.add_child(g)
	# o sal fica na soleira nas próximas fases também (não entra em _coisas)
	r.name = "SalSoleira"

# ------------------------------------------------------------------ o vulto na janela
## 45ª leva: na hora do sal grosso, um vulto parado do lado de fora da janela do quarto dos avós,
## olhando pra dentro. Só dá pra notar com o canto do olho, da sala, pelo vão da porta:
## olhou direto, pisca e some; entrou no quarto, ele já não está mais lá.
func _vulto_janela_avos() -> void:
	var j: Dictionary = mundo.pontos["janelas"][5]   # avoO: janela do lado do quarto dos avós
	var vx: float = j["x"] - 0.9
	var vz: float = j["z"]
	vulto_mata(vx, vz, Vector2(j["x"] + 3.0, vz), 0.16, 0.0, 0.4)
	var pa := mundo.ponto("portaAvos")
	_vm["sai"] = func() -> bool:
		var p := jog.global_position
		return p.x < pa.x - 0.2 and absf(p.z - pa.y) < 2.6
	_vm["ve"] = func() -> bool:
		var p := jog.global_position
		if p.x < pa.x:
			return false
		var zl := vz + (pa.y - vz) * (p.x - vx) / (pa.x - vx)
		return absf(p.z - zl) < 0.75 + (p.x - pa.x) * 0.32
