extends Fase
## FASE 1: as tarefas com o vô (sábado, 6h50). Portada da função f1() de referencia/index.html.
## O galo canta → o vô na varanda → balde de milho → tratar e contar as galinhas (tratarGalinhas)
## → o poço e a horta (regarHorta) → rachar lenha (mgLenha) → café com pão de queijo com a vó
## → o curral: o saco de ração e o cocho → a conversa do trote e a descrição do bicho
## → o Billy latindo pro milharal → as pegadas deformadas perto da cerca → voltar pra casa.
##
## Simplificações (pra fazer depois): sem o cacarejo das galinhas (no navegador é som sintetizado),
## sem a mão do Mateus na manivela do poço e sem o placar com "refazer" no fim da lenha.

const GALINHEIRO := Vector2(-9, 10)
const CONCHA := Vector3(-12.99, 0.44, -14.73)     # no barraquinho dos fundos
const PUNHADOS := [Vector2(-9.8, 9.65), Vector2(-8.3, 10.05), Vector2(-8.95, 9.05)]
const POCO := Vector2(-6.0, -12.4)
const REGA_POCO := Vector2(-4.7, -11.25)           # o regador no chão, do lado do poço
const REGA_HORTA := Vector2(-9.65, 3.05)           # onde ele fica depois de regar
const HORTA := Vector2(-13.0, 3.11)
const LENHA := Vector2(9.1, -0.6)                  # o toco de rachar (do lado da pilha)
const LENHA_FOGAO := Vector2(-4.0, -5.892)         # CASA.lenha: a lenha do lado do fogão
const FOGAO := Vector2(-5.375, -5.773)
const VO_FOGAO := Vector2(-5.175, -5.093)
const COCHO := Vector2(31.55, -10.7)               # SPOT.curral + COCHO_DX, z + 3,3
const RADIO_PAIOL := Vector3(25.8, 0.6, -22.6)     # o radinho do vô no caixote do paiol
const CERCA := Vector2(-1.2, 40.2)                 # as pegadas perto da cerca do milharal

var galinhas: Array = []     # [{n: NPC, alvo: Vector2, espera: float, comida: bool}]
var galo: NPC
var _vo_chegou := false
var _medo := false

func rodar() -> void:
	main.hora("manha")
	jog.lanterna.visible = false
	await ui.card("Sábado, 6h50", "", 2.4)
	limite = LIMITE_FAZENDA
	Estado.musica("dia", -16.0)
	_prepara_galinhas()
	var cocho := instancia("cocho_vacas")
	if cocho and peca(cocho, "Racao_no_cocho"):
		peca(cocho, "Racao_no_cocho").visible = false
	var vo := npc("vo")
	var vovo := npc("vovo")
	var p_vo := mundo.H(1.2, 5.6)
	vo.por(p_vo.x, p_vo.y, Vector2(1.2, 9))
	vovo.por(VO_FOGAO.x, VO_FOGAO.y, FOGAO)
	var cama := mundo.ponto("spawnCama")
	var porta_q := mundo.ponto("portaMateus")
	put(cama.x, cama.y, porta_q.x, porta_q.y)
	mundo.porta("casa", true, 0.0)
	mundo.porta("avos", true, 0.0)
	# 25ª leva: o curral toca "Faca que não corta"
	radio("radio_faca", RADIO_PAIOL, -14.0)
	await ui.fade(0, 1.2)
	Estado.tocar("galo", Vector3(-9, 1, 10), 4.0)   # o galo canta: hora de levantar
	obj("Encontrar o vô na varanda")
	# 59ª leva: só começa com o Mateus do lado de fora da porta
	await ate(func():
		var p := jog.global_position
		return Vector2(p.x - 1.2, p.z - 5.6).length() < 2.8 and not dentro(p.x, p.z) and p.z > 4.5)
	feito("Encontrar o vô na varanda")
	jog.pode_mover = false
	await olhar(vo.no.global_position.x, 1.55, vo.no.global_position.z, 0.5)
	vo.olhar(jog.global_position)
	vo.tocar("Falando")
	jog.pode_mover = true
	await ui.falar("Vô", "Bom dia, dorminhoco! A roça num espera ninguém não, sô.")
	await conversa([
		["Bom dia, vô. Que horas são?", [["Vô", "Seis e pouco. Na roça isso já é quase meio-dia, sô."]]],
		["Mais cinco minutinhos, vô...", [["Vô", "Cinco minutinho o galo já deu faz tempo! Levanta, moço."]]],
		["Dormi mal. Ouvi uns barulho de madrugada.", [["Vô", "Barulho? Depois cê me conta, lá no curral. Agora tem serviço."]]],
	])
	await ui.falar("Vô", "Pega o balde de milho aí na varanda e trata das galinhas pra mim. Depois rega a horta da sua vó, lá atrás do galinheiro. A água cê tira do poço.")
	await ui.falar("Vô", "E racha uma lenha e leva pro fogão dela. Eu vou indo pro curral.")
	_vo_pro_curral(vo)
	# o curral só aparece depois do café
	for t in ["Pegar o balde de milho", "Tratar das galinhas", "Regar a horta (água do poço)", "Rachar lenha no toco (ao lado da casa)", "Levar a lenha pro fogão"]:
		obj(t)
	var balde := instancia("balde_milho")
	var pb := mundo.H(-2.9, 5.7)
	if balde:
		balde.visible = true
		balde.global_position = Vector3(pb.x, 0.16, pb.y)
	await act("Pegar o balde de milho", pb.x, pb.y, 1.7, 0.45)
	if balde:
		balde.visible = false
	feito("Pegar o balde de milho")
	await tratar_galinhas()
	await regar_horta()
	await rachar_lenha()
	await cafe_com_a_vo()
	await curral()
	await o_billy_latindo()
	obj("Voltar pra casa")
	await ate(func(): return dist(2, 6.5) < 3.0)
	feito("Voltar pra casa")
	vulto_some()
	radio_off()
	await ui.fade(1, 1.2)
	terminou.emit()

func _vo_pro_curral(vo: NPC) -> void:
	_vo_chegou = false
	await vo.caminho([Vector2(3, 7), Vector2(14, 2), Vector2(24, -14), Vector2(27.5, -14)], 1.5)
	vo.olhar(Vector3(COCHO.x, 0, COCHO.y))
	_vo_chegou = true

# ------------------------------------------------------------------ galinhas
func _prepara_galinhas() -> void:
	galinhas.clear()
	for g in instancias("galinha"):
		var p: Vector3 = g.global_position
		if Vector2(p.x, p.z).distance_to(GALINHEIRO) < 6.0:
			var n := NPC.new(g, mundo)
			galinhas.append({"n": n, "alvo": Vector2(p.x, p.z), "espera": randf_range(0.5, 3.0), "comida": false})
	# 7 de ontem, 6 hoje: uma sumiu de madrugada
	if galinhas.size() > 6:
		galinhas[6].n.no.visible = false
		galinhas.remove_at(6)
	var gl := instancia("galo")
	if gl:
		galo = NPC.new(gl, mundo)
		galinhas.append({"n": galo, "alvo": Vector2(gl.global_position.x, gl.global_position.z), "espera": 1.0, "comida": false, "galo": true})

## As galinhas andando, ciscando e bicando dentro do galinheiro (6 x 4 m)
func _process(dt: float) -> void:
	_vulto_tick(dt)
	for g in galinhas:
		var n: NPC = g.n
		var p := n.no.global_position
		var alvo: Vector2 = g.alvo
		var d := alvo - Vector2(p.x, p.z)
		if d.length() > 0.08:
			var passo: Vector2 = d.normalized() * min(d.length(), 0.45 * dt)
			n.no.global_position = Vector3(p.x + passo.x, p.y, p.z + passo.y)
			n.no.rotation.y = lerp_angle(n.no.rotation.y, atan2(d.x, d.y), min(1.0, dt * 6.0))
			n.tocar("Andando")
			continue
		g.espera -= dt
		if g.espera > 0.0:
			continue
		# chegou: fica ciscando ou bicando um tempo e escolhe outro lugar
		g.espera = randf_range(1.5, 4.5)
		if g.comida:
			var pu: Vector2 = PUNHADOS[randi() % PUNHADOS.size()]
			g.alvo = pu + Vector2(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4))
			n.tocar("Bicando")
		else:
			g.alvo = GALINHEIRO + Vector2(randf_range(-2.6, 2.6), randf_range(-1.6, 1.6))
			n.tocar("Ciscando" if randf() < 0.6 else "Parada")

func tratar_galinhas() -> void:
	await pensar_w("Ih... cadê a concha de pegar milho? Num tá no balde.", 2.8)
	await pensar_w("O vô sempre deixa ela no barraquinho de madeira, lá nos fundos da casa.", 3.2)
	obj("Buscar a concha no barraquinho dos fundos")
	var concha := _concha()
	# 56ª leva: lá no fundo, entre as árvores da mata, um vulto andando (olhou, pisca e some)
	vulto_andando([Vector2(-31, -24), Vector2(-32, -15), Vector2(-33.5, -7), Vector2(-31.5, 1), Vector2(-32.5, 7)], 0.75, 0.32, 6.0, 0.3)
	await act("Pegar a concha", CONCHA.x, CONCHA.z, 1.9, 0.5, 0.4)
	concha.visible = false
	feito("Buscar a concha no barraquinho dos fundos")
	vulto_some()
	pensar("Achei. Agora sim.", 1.8)
	# de qualquer lado do galinheiro (6 x 4 m)
	await act("Jogar milho pras galinhas", GALINHEIRO.x, GALINHEIRO.y, 5.4, 0.7, 3.2)
	jog.pode_mover = false
	await olhar(GALINHEIRO.x, 0.2, GALINHEIRO.y - 0.3, 0.6)
	# três punhados: cada clique (ou E) joga um pouco de milho
	var montes: Array[Node3D] = []
	for k in 3:
		ui.dica("Clique (ou E) pra jogar o milho · %d/3" % k)
		await apertar()
		var alvo: Vector2 = PUNHADOS[k]
		var voo := _graos(10, 0.12)
		var p0 := jog.cam.global_position - jog.cam.global_transform.basis.z * 0.45 - Vector3(0, 0.35, 0)
		var p1 := Vector3(alvo.x, mundo.chao(alvo.x, alvo.y) + 0.05, alvo.y)
		var tw := create_tween()
		tw.tween_method(func(u: float):
			voo.global_position = p0.lerp(p1, u) + Vector3(0, sin(u * PI) * 0.9, 0)
			var e := 0.6 + u * 2.4
			voo.scale = Vector3(e, 1, e), 0.0, 1.0, 0.55)
		await tw.finished
		voo.queue_free()
		var monte := _graos(26, 0.45)
		monte.global_position = p1 - Vector3(0, 0.03, 0)
		montes.append(monte)
		if k == 0:
			for g in galinhas:
				g.comida = true
				g.espera = 0.0
		await esperar(0.35)
	ui.dica("")
	feito("Tratar das galinhas")
	# contar as galinhas: clicar em cada uma (fica uma plaquinha com o número em cima)
	jog.pode_mover = true
	var vivas := galinhas.filter(func(g): return not g.has("galo"))
	var total := vivas.size()
	var conta := [0]
	var marcas: Array[Label3D] = []
	ui.dica("Conte as galinhas: clique em cada uma · 0/%d" % total)
	await pensar_w("Deixa eu contar se tão todas aqui...", 2.4)
	var its: Array[Interagivel] = []
	for g in vivas:
		var n: NPC = g.n
		var acao := func(_j):
			conta[0] += 1
			var m := Label3D.new()
			m.text = str(conta[0])
			m.font_size = 96
			m.pixel_size = 0.0028
			m.outline_size = 18
			m.modulate = Color(0.96, 0.93, 0.83)
			m.outline_modulate = Color(0.1, 0.08, 0.05)
			m.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			m.no_depth_test = true
			n.no.add_child(m)
			m.position = Vector3(0, 0.72 / n.no.scale.y, 0)
			marcas.append(m)
			pensar(str(conta[0]) + ("!" if conta[0] == total else "..."), 1.2)
			ui.dica("Conte as galinhas: clique em cada uma · %d/%d" % [conta[0], total])
		var it := opcao("Contar a galinha", n.no.global_position.x, n.no.global_position.z, acao, 6.0, 0.28, 0.32)
		it.uma_vez = true
		its.append(it)
	# a placa de "contar" vai junto com a galinha
	await ate(func():
		for i in vivas.size():
			if is_instance_valid(its[i]):
				its[i].global_position = vivas[i].n.no.global_position + Vector3(0, 0.28, 0)
		return conta[0] >= total)
	ui.dica("")
	for it in its:
		it.queue_free()
	await esperar(0.6)
	await pensar_w("...seis. Seis galinhas.", 2.4)
	if galo:
		var z := galo.no.global_position
		await olhar(z.x, 0.35, z.z, 0.6)
	await pensar_w("E tem o Zezé, claro. O galo mais metido da roça.", 2.8)
	await pensar_w("Mas... achei que eram mais galinhas. Deve ser impressão minha.", 3.0)
	for m in marcas:
		m.queue_free()
	jog.pode_mover = true
	concha.visible = true   # a concha volta pro lugar (pras outras fases)

## A concha de pegar milho (no navegador é feita à mão): cuia de lata e cabo de madeira
func _concha() -> Node3D:
	var r := Node3D.new()
	mundo.add_child(r)
	r.global_position = CONCHA
	r.rotation.y = 0.6
	var cuia := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.075
	cm.bottom_radius = 0.06
	cm.height = 0.07
	cuia.mesh = cm
	cuia.material_override = _mat(Color(0.55, 0.57, 0.58), 0.4, 0.7)
	r.add_child(cuia)
	var cabo := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.025, 0.02, 0.26)
	cabo.mesh = bm
	cabo.material_override = _mat(Color(0.55, 0.4, 0.24))
	cabo.position = Vector3(0, 0.03, 0.19)
	r.add_child(cabo)
	return r

## Um monte de grãos de milho (amarelos) num raio
func _graos(n: int, raio: float) -> Node3D:
	var r := Node3D.new()
	mundo.add_child(r)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.045, 0.02, 0.045)
	var m1 := _mat(Color(0.91, 0.75, 0.19))
	var m2 := _mat(Color(0.85, 0.66, 0.16))
	for i in n:
		var g := MeshInstance3D.new()
		g.mesh = bm
		g.material_override = m1 if i % 2 else m2
		var a := randf() * TAU
		var rr := sqrt(randf()) * raio
		g.position = Vector3(cos(a) * rr, 0.02, sin(a) * rr)
		g.rotation.y = randf() * TAU
		r.add_child(g)
	return r

func _mat(cor: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rough
	m.metallic = metal
	return m

# ------------------------------------------------------------------ o poço e a horta
func regar_horta() -> void:
	var poco := instancia("poco_novo")
	var anim := poco.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var balde_poco := peca(poco, "Balde_poco")
	var balde := instancia("balde_agua")          # o balde de zinco em cima da borda do poço
	var agua_b := peca(balde, "Agua")
	var regador := instancia("regador_novo")
	var horta := _horta()
	for c in horta:
		c.set_v(0.0)   # a horta começa murcha
	await pensar_w("Pronto, galinhas tratadas. Agora tenho que regar a horta da vó, lá atrás do galinheiro.", 3.2)
	await pensar_w("Primeiro tenho que pegar água no poço, do lado do barraquinho.", 3.0)
	obj("Pegar o regador no poço")
	await act("Pegar o regador", REGA_POCO.x, REGA_POCO.y, 1.9, 0.2, 0.4)
	_regador_na_mao(regador, true)
	feito("Pegar o regador no poço")
	await pensar_w("Vazio. Tem que puxar água do poço primeiro.", 2.4)
	obj("Tirar água do poço")
	await act("Soltar o balde no poço", POCO.x + 0.3, POCO.y, 2.2, 1.1, 0.9)
	# larga o regador no chão e desce o balde: a manivela roda sozinha e lá embaixo... tchibum
	jog.pode_mover = false
	_regador_na_mao(regador, false)
	regador.global_position = Vector3(REGA_POCO.x, 0.04, REGA_POCO.y)
	put(POCO.x + 1.7, POCO.y + 0.55, POCO.x, POCO.y)
	await olhar(POCO.x + 0.3, 0.9, POCO.y + 0.1, 0.7)
	balde.visible = false
	balde_poco.visible = true
	anim.play("Descer_balde", -1, 7.0 / 1.5)
	await anim.animation_finished
	await esperar(0.35)
	Estado.tocar("impacto", Vector3(POCO.x, -6, POCO.y), -16.0, 1.9)   # tchibum
	await pensar_w("Tchibum. Agora é puxar de volta.", 2.2)
	await olhar(POCO.x + 1.1, 1.6, POCO.y, 0.6)
	# girar a manivela: segurando, o balde sobe; soltando, ele escorrega de volta devagar
	anim.play("Subir_balde")
	anim.pause()
	var som = Estado.tocar("manivela_sq", Vector3(POCO.x + 1.1, 1.2, POCO.y), -4.0)
	if som:
		som.stream = som.stream.duplicate()
		som.stream.loop = true
		som.stream_paused = true
	var prog := 0.0
	while prog < 1.0:
		var dt := get_process_delta_time()
		var seg := Input.is_action_pressed("usar") or Estado.has_meta("bot")
		if seg:
			prog = min(1.0, prog + dt / 5.0)   # ~5 s segurando pra trazer o balde lá do fundo
		elif prog > 0.0:
			prog = max(0.0, prog - dt * 0.035)
		anim.seek(prog * anim.current_animation_length, true)
		if som:
			som.stream_paused = not seg
		ui.dica("Segure [E] ou o botão do mouse pra girar a manivela  ·  %d%%" % int(prog * 100))
		await get_tree().process_frame
	ui.dica("")
	if som:
		som.queue_free()
	await pensar_w("Ufa... pesado. Mas veio cheinho.", 2.4)
	feito("Tirar água do poço")
	# derrama o balde no regador, que tá no chão do lado do poço
	obj("Encher o regador")
	await ui.fade(1, 0.25)
	put(REGA_POCO.x + 0.75, REGA_POCO.y + 1.05, REGA_POCO.x, REGA_POCO.y)
	await ui.fade(0, 0.25)
	await olhar(REGA_POCO.x - 0.12, 0.42, REGA_POCO.y, 0.5)
	var b0 := balde_poco.global_position
	balde_poco.visible = false
	balde.visible = true
	balde.global_position = b0
	balde.rotation = Vector3.ZERO
	agua_b.visible = true
	var b1 := Vector3(REGA_POCO.x - 0.34, 0.62, REGA_POCO.y)
	var alto := 1.3
	# o balde sobe acima da borda, passa por cima da mureta e desce do lado de fora, onde está o regador
	await _tween_pos(balde, Vector3(b0.x, alto, b0.z), 0.45)
	await _tween_pos(balde, Vector3(b1.x, alto, b1.z), 0.75)
	await _tween_pos(balde, b1, 0.45)
	var jato := _jato_agua(b1 + Vector3(0.2, 0.2, 0), Vector3(REGA_POCO.x, 0.31, REGA_POCO.y))
	jato.visible = false
	var tw := create_tween()
	tw.tween_method(func(u: float):
		balde.rotation.z = -min(1.0, u * 3.0) * 1.2 - u * 0.25
		jato.visible = u > 0.22 and u < 0.95
		agua_b.visible = u < 0.92
		agua_b.scale = Vector3(1, 1, 1) * max(0.15, 1.0 - u * 0.85), 0.0, 1.0, 2.6)
	await tw.finished
	jato.queue_free()
	agua_b.visible = false
	agua_b.scale = Vector3.ONE
	var tw2 := create_tween()
	tw2.tween_property(balde, "rotation:z", 0.0, 0.5)
	await tw2.finished
	# e volta por cima pra borda do poço, vazio
	var r1 := Vector3(POCO.x + 0.55, 0.893, POCO.y + 0.45)
	await _tween_pos(balde, Vector3(balde.global_position.x, 1.2, balde.global_position.z), 0.4)
	await _tween_pos(balde, Vector3(r1.x, 1.2, r1.z), 0.5)
	await _tween_pos(balde, r1, 0.3)
	pensar("Cheinho. Agora é regar.", 2)
	jog.pode_mover = true
	feito("Encher o regador")
	var od := ["Regar os canteiros da horta (0/%d)" % horta.size()]   # (array: o texto muda dentro da função de baixo)
	obj(od[0])
	await act("Pegar o regador cheio", REGA_POCO.x, REGA_POCO.y, 1.9, 0.2, 0.4)
	_regador_na_mao(regador, true)
	jog.mult_vel = 0.8
	jog.sem_correr = true
	pensar("Pesadinho... Bora pra horta.", 2)
	# os canteiros: olhando pra um e segurando, o Mateus vira o regador e a terra vai escurecendo
	var feitos := [0]
	var its: Array[Interagivel] = []
	for c in horta:
		var it := opcao("Regar o canteiro de " + c.nome, c.x, c.z, Callable(), 3.4, 0.25, 2.0, 3.2)
		it.uma_vez = true
		it.usado.connect(func(_j):
			c.k = 1.0
			c.set_v(1.0)
			feitos[0] += 1
			var novo := "Regar os canteiros da horta (%d/%d)" % [feitos[0], horta.size()]
			Estado.renomear_objetivo(od[0], novo)
			od[0] = novo)
		its.append(it)
	var inclina := peca(regador, "Regador_inclinavel")
	var jato_r := peca(regador, "Jato_agua")
	var t_som := 0.0
	while feitos[0] < horta.size():
		var regando := false
		for i in horta.size():
			var c = horta[i]
			if is_instance_valid(its[i]) and its[i].ativo and jog._alvo == its[i] and jog._segurando > 0.001:
				regando = true
				c.k = max(c.k, jog._segurando / its[i].segurar)
				c.set_v(c.k)
		if inclina:
			inclina.rotation.z = lerp(inclina.rotation.z, -0.75 if regando else 0.0, 0.2)
		if jato_r:
			jato_r.visible = regando
			jato_r.scale = Vector3.ONE
		t_som -= get_process_delta_time()
		if regando and t_som < 0.0:
			t_som = 0.5
			Estado.tocar("xixi", jog.global_position + Vector3(0, 0.3, 0), -14.0, 1.4)   # a água caindo na terra
		await get_tree().process_frame
	for it in its:
		if is_instance_valid(it):
			it.queue_free()
	if inclina:
		inclina.rotation.z = 0.0
	if jato_r:
		jato_r.visible = false
	_regador_na_mao(regador, false)
	regador.global_position = Vector3(REGA_HORTA.x, mundo.chao(REGA_HORTA.x, REGA_HORTA.y), REGA_HORTA.y)
	regador.rotation = Vector3(0, 0.9, 0)
	jog.mult_vel = 1.0
	jog.sem_correr = false
	feito(od[0])
	await pensar_w("Pronto. A terra tá molhadinha. A vó vai gostar.", 2.6)
	feito("Regar a horta (água do poço)")

func _tween_pos(n: Node3D, p: Vector3, t: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(n, "global_position", p, t)
	await tw.finished

## O fio de água caindo do balde na boca do regador
func _jato_agua(de: Vector3, ate_p: Vector3) -> MeshInstance3D:
	var j := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.018
	cm.bottom_radius = 0.012
	cm.height = de.distance_to(ate_p)
	j.mesh = cm
	var m := _mat(Color(0.7, 0.86, 0.93, 0.55), 0.1)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	j.material_override = m
	mundo.add_child(j)
	j.global_position = (de + ate_p) / 2.0
	var d := (ate_p - de).normalized()
	j.global_transform.basis = Basis(Quaternion(Vector3.UP, -d))
	return j

## O regador vai pra mão do Mateus (preso na câmera) ou volta pro mundo
func _regador_na_mao(r: Node3D, na_mao: bool) -> void:
	if na_mao:
		r.reparent(jog.cam, false)
		r.position = Vector3(0.34, -0.5, -0.62)
		r.rotation = Vector3(0, PI / 2, 0)   # o bico (+x no modelo) aponta pra frente
		r.scale = Vector3.ONE * 0.8
	else:
		r.reparent(mundo, true)
		r.rotation = Vector3(0, 0.6, 0)
		r.scale = Vector3.ONE

## Os dois canteiros do modelo da horta. Regando, as plantas murchas vão ficando viçosas
## de uma ponta do canteiro à outra, e a terra vai escurecendo (molhada).
func _horta() -> Array:
	var h := instancia("horta_novo")
	var terras := _terras(h)
	var lista := []
	var defs := [["couve e alface", 0.0, ["Couve", 4, "Alface", 6]], ["tomate e cebolinha", 1.76, ["Tomateiro", 4, "Cebolinha", 5]]]
	for i in defs.size():
		var d: Array = defs[i]
		var plantas := []
		var f: Array = d[2]
		for j in range(0, f.size(), 2):
			for k in f[j + 1]:
				var nome := "%s_%d" % [f[j], k + 1]
				plantas.append({"viva": peca(h, nome), "murcha": peca(h, nome + "_murcha"), "terra": peca(h, nome + "_terra_molhada")})
		plantas.sort_custom(func(a, b): return a.viva.position.x < b.viva.position.x)
		var c := Canteiro.new()
		c.nome = d[0]
		c.x = HORTA.x
		c.z = HORTA.y + d[1]
		c.plantas = plantas
		c.terra = terras[i] if i < terras.size() else null
		lista.append(c)
	return lista

## Acha a terra de cada canteiro (material "Terra_canteiro") e dá um material próprio pra escurecer
func _terras(h: Node3D) -> Array:
	var achadas := []
	for mi: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m and m.resource_name == "Terra_canteiro":
				var nova := m.duplicate() as BaseMaterial3D
				mi.set_surface_override_material(s, nova)
				var v: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				var zm := 0.0
				for p in v:
					zm += p.z
				achadas.append({"z": zm / max(1, v.size()), "mat": nova, "cor": nova.albedo_color})
	achadas.sort_custom(func(a, b): return a.z < b.z)
	return achadas

class Canteiro:
	var nome := ""
	var x := 0.0
	var z := 0.0
	var k := 0.0
	var plantas := []
	var terra = null
	func set_v(v: float) -> void:
		for i in plantas.size():
			var p: Dictionary = plantas[i]
			var u := (i + 0.5) / plantas.size()
			var f: float = clamp((v * 1.2 - u) / 0.2 + 0.5, 0.0, 1.0)
			var e := f * f * (3.0 - 2.0 * f)
			p.viva.scale = Vector3.ONE * max(0.001, e)
			p.viva.visible = e > 0.002
			p.murcha.scale = Vector3.ONE * max(0.001, 1.0 - e)
			p.murcha.visible = e < 0.998
			if p.terra:
				p.terra.visible = false
		if terra:
			var kk: float = 1.0 - 0.5 * clamp(v * 1.25, 0.0, 1.0)
			var c: Color = terra.cor
			terra.mat.albedo_color = Color(c.r * kk, c.g * kk * 0.93, c.b * kk * 0.86, c.a)

# ------------------------------------------------------------------ a lenha
func rachar_lenha() -> void:
	var t := _toco()
	await act("Rachar lenha", LENHA.x, LENHA.y, 2.2)
	await pensar_w("Bora ver se eu ainda sei usar um machado...", 2.2)
	await mg_lenha(t, 4)
	await pensar_w("Pronto. Agora é levar pra vó.", 2)
	await act("Juntar a lenha rachada", LENHA.x - 0.65, LENHA.y + 0.25, 2.0, 0.4, 0.5)
	t.raiz.queue_free()
	feito("Rachar lenha no toco (ao lado da casa)")
	# enquanto isso a vó já está no fogão, passando o café no coador de pano
	var bule := _bule()
	bule.global_position = Vector3(-5.075, 0.84, -5.873)
	var vovo := npc("vovo")
	vovo.por(VO_FOGAO.x, VO_FOGAO.y, FOGAO)
	vovo.tocar("Parado")
	pensar("(carregando a lenha)", 2.5)
	await act("Pôr a lenha perto do fogão", LENHA_FOGAO.x, LENHA_FOGAO.y + 0.3, 1.8)
	_lenha_fogao()
	feito("Levar a lenha pro fogão")
	set_meta("bule", bule)

## A tora em pé em cima do toco, as metades, o machado e a pilha de rachadas (buildLenhaMg)
class Toco:
	var raiz: Node3D
	var tora: Node3D
	var metades: Array[Node3D] = []
	var pv: Node3D        # pivô do machado (nas mãos do Mateus)
	var pilha: Array[Node3D] = []

func _toco() -> Toco:
	var t := Toco.new()
	t.raiz = Node3D.new()
	mundo.add_child(t.raiz)
	t.raiz.global_position = Vector3(LENHA.x, mundo.chao(LENHA.x + 1.5, LENHA.y + 1.5), LENHA.y)
	var casca := _mat(Color(0.35, 0.24, 0.15))
	var miolo := _mat(Color(0.85, 0.72, 0.53))
	var cm := CylinderMesh.new()
	cm.top_radius = 0.11
	cm.bottom_radius = 0.107
	cm.height = 0.36
	cm.material = casca
	var topo := CylinderMesh.new()
	topo.top_radius = 0.104
	topo.bottom_radius = 0.104
	topo.height = 0.004
	topo.material = miolo
	t.tora = Node3D.new()
	t.raiz.add_child(t.tora)
	t.tora.position = Vector3(0, 0.5, 0)
	var corpo := MeshInstance3D.new()
	corpo.mesh = cm
	corpo.position.y = 0.18
	t.tora.add_child(corpo)
	var tp := MeshInstance3D.new()
	tp.mesh = topo
	tp.position.y = 0.362
	t.tora.add_child(tp)
	# as duas metades (meia-tora: casca por fora, a face do corte clarinha)
	for s in [-1, 1]:
		var m := Node3D.new()
		t.raiz.add_child(m)
		m.position = Vector3(0, 0.5, 0)
		m.visible = false
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.1, 0.36, 0.21)
		b.mesh = bm
		b.material_override = miolo
		b.position = Vector3(s * 0.05, 0.18, 0)
		m.add_child(b)
		t.metades.append(m)
	# o machado: cabo de madeira e a cabeça de ferro, com o fio clarinho
	t.pv = Node3D.new()
	t.raiz.add_child(t.pv)
	t.pv.position = Vector3(0.08, 0.95, 0.78)
	var cabo := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.018
	cc.bottom_radius = 0.022
	cc.height = 0.8
	cabo.mesh = cc
	cabo.material_override = _mat(Color(0.6, 0.45, 0.28))
	cabo.rotation.x = PI / 2
	cabo.position.z = -0.4
	t.pv.add_child(cabo)
	var cab := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(0.035, 0.1, 0.16)
	cab.mesh = cb
	cab.material_override = _mat(Color(0.42, 0.42, 0.44), 0.5, 0.6)
	cab.position = Vector3(0, -0.04, -0.78)
	t.pv.add_child(cab)
	var fio := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(0.02, 0.15, 0.04)
	fio.mesh = fb
	fio.material_override = _mat(Color(0.72, 0.74, 0.75), 0.3, 0.8)
	fio.position = Vector3(0, -0.06, -0.86)
	t.pv.add_child(fio)
	_machado_descanso(t)
	# a pilha das rachadas (vai aparecendo a cada tora)
	for k in 6:
		var n := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.36, 0.09, 0.15)
		n.mesh = bm
		n.material_override = miolo if k % 2 else casca
		n.position = Vector3(-0.75 + (k % 3) * 0.12, 0.05 + (k / 3) * 0.1, 0.25)
		n.rotation.y = PI / 2 + 0.1 * (k % 2)
		n.visible = false
		t.raiz.add_child(n)
		t.pilha.append(n)
	return t

## Fora do minigame o machado fica encostado no toco
func _machado_descanso(t: Toco) -> void:
	t.pv.position = Vector3(0.28, 0.62, 0.02)
	t.pv.rotation = Vector3(-1.1, -PI / 2, 0)

## O minigame da lenha (mgLenha): segura E/clique pra erguer o machado e solta no verde
func mg_lenha(t: Toco, precisa := 4) -> void:
	jog.pode_mover = false
	t.tora.visible = true
	t.pv.position = Vector3(0.08, 0.95, 0.78)
	t.pv.rotation = Vector3(-0.3, 0, 0)
	var b := t.raiz.global_position
	put(b.x + 0.05, b.z + 1.35, b.x, b.z)
	await olhar(b.x, b.y + 0.75, b.z, 0.6)
	# a barrinha na direita da tela, com a faixa verde
	var caixa := Control.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(caixa)
	var tit := _texto(caixa, "Segure o botão do mouse ou E pra erguer o machado. Solte no verde!", 0.09, 17, Color.WHITE)
	var fb := _texto(caixa, "", 0.145, 15, Color(0.95, 0.76, 0.18))
	var cont := _texto(caixa, "", 0.88, 14, Color.WHITE)
	var col := ColorRect.new()
	col.color = Color(0.08, 0.06, 0.05, 0.8)
	col.anchor_left = 0.86
	col.anchor_right = 0.86
	col.anchor_top = 0.22
	col.anchor_bottom = 0.68
	col.offset_right = 26
	caixa.add_child(col)
	var zona := ColorRect.new()
	zona.color = Color(0.25, 0.68, 0.29)
	col.add_child(zona)
	var enche := ColorRect.new()
	enche.color = Color(0.9, 0.45, 0.2, 0.85)
	col.add_child(enche)
	var mk := ColorRect.new()
	mk.color = Color.WHITE
	col.add_child(mk)
	tit.visible = true
	var feitos := 0
	var erros := 0
	var f := 0.0
	var segura := false
	var cansa := 0.0
	var z0 := 0.7
	var z1 := 0.86
	var trava := 0.0
	var golpe := {}
	var tempo := 0.0
	var bot := Estado.has_meta("bot")
	z0 = randf_range(0.55, 0.9 - 0.17)
	z1 = z0 + 0.17
	while true:
		var dt_quadro := get_process_delta_time()
		var h := col.size.y
		# a conta anda em passinhos de no máximo 1/60 s: com o jogo travando (ou acelerado)
		# a barrinha não pula a faixa verde de uma vez
		var resto := dt_quadro
		while resto > 0.0:
			var dt: float = min(resto, 1.0 / 60.0)
			resto -= dt
			tempo += dt
			# segurar e soltar (o robô de teste solta no meio da faixa verde)
			var apertado := Input.is_action_pressed("usar")
			if bot:
				apertado = segura or tempo > trava + 0.3
				if segura and f >= (z0 + z1) / 2.0:
					apertado = false
			var soltou := false
			if apertado and not segura and tempo >= trava and feitos < precisa:
				segura = true
			elif not apertado and segura:
				segura = false
				soltou = true
			if segura:
				if f < 1.0 and cansa == 0.0:
					f = min(1.0, f + dt * (0.38 + f * 0.4))   # sobe acelerando
				if f >= 0.999:
					cansa += dt
				if cansa > 0.35:
					f = max(0.0, f - dt * 0.5)   # braço cansado: a força cai
				if cansa > 0.35 and f <= 0.15:
					segura = false
					f = 0.13
					soltou = true
			if soltou:
				trava = tempo + 1.0
				if f < 0.12:
					f = 0.0   # só encostou
				else:
					var ok := f >= z0 and f <= z1
					golpe = {"t": tempo, "ok": ok, "n": feitos + 1 if ok else feitos, "r0": t.pv.rotation.x, "som": false, "fim": false}
					if ok:
						feitos += 1
						fb.text = ["Rachou no meio!", "Isso!", "Pegou o jeito!", "Que machadada!"][feitos % 4]
						var hh: float = max(0.09, 0.17 - feitos * 0.02)
						z0 = randf_range(0.55, 0.9 - hh)
						z1 = z0 + hh
					else:
						erros += 1
						if cansa > 0.35:
							fb.text = "Segurou demais... o braço não aguentou."
						else:
							fb.text = "Fraco demais... pegou de raspão." if f < z0 else "O braço cansou, o machado escorregou!"
					f = 0.0
					cansa = 0.0
		zona.position = Vector2(0, h * (1.0 - z1))
		zona.size = Vector2(col.size.x, h * (z1 - z0))
		cont.text = "Toras rachadas %d/%d" % [feitos, precisa]
		enche.position = Vector2(3, h * (1.0 - f))
		enche.size = Vector2(col.size.x - 6, h * f)
		mk.position = Vector2(-4, h * (1.0 - f) - 2)
		mk.size = Vector2(col.size.x + 8, 4)
		# o machado sobe junto com a barrinha; soltou: desce de uma vez
		if golpe.is_empty() or tempo - golpe.t > 0.85:
			t.pv.rotation = Vector3(lerp(-0.3, 1.35, sin(min(1.0, f) * PI / 2)) + (sin(tempo * 40) * 0.04 if cansa > 0 else 0.0), 0, 0)
		if not golpe.is_empty():
			_golpe_tick(t, golpe, tempo - golpe.t, precisa)
		if feitos >= precisa and not golpe.is_empty() and tempo - golpe.t > 1.0:
			break
		await get_tree().process_frame
	caixa.queue_free()
	_machado_descanso(t)
	t.tora.visible = false
	for m in t.metades:
		m.visible = false
	jog.pode_mover = true

func _golpe_tick(t: Toco, g: Dictionary, k: float, precisa: int) -> void:
	var fim := -0.11 if g.ok else -0.3   # -0,11 = lâmina no topo da tora
	if k < 0.1:
		var u := k / 0.1
		t.pv.rotation = Vector3(lerp(float(g.r0), fim, u * u), 0, 0.0 if g.ok else 0.18 * u)
	elif k < 0.36:
		t.pv.rotation = Vector3(fim, 0, 0.0 if g.ok else 0.18)
	elif k < 0.71:
		var u := (k - 0.36) / 0.35
		t.pv.rotation = Vector3(lerp(fim, -0.3, u), 0, 0.0 if g.ok else 0.18 * (1 - u))
	if k >= 0.1 and not g.som:
		g.som = true
		if g.ok:
			Estado.tocar("bater", t.raiz.global_position + Vector3(0, 0.6, 0), -2.0, 0.8)
			Estado.tremor = max(Estado.tremor, 0.25)
			t.tora.visible = false
			for m in t.metades:
				m.visible = true
				m.position = Vector3(0, 0.5, 0)
				m.rotation = Vector3.ZERO
		else:
			Estado.tocar("bater", t.raiz.global_position + Vector3(0, 0.6, 0), -10.0, 1.6)
			Estado.tremor = max(Estado.tremor, 0.15)
	if g.ok and k >= 0.1:   # as metades caem pros lados
		var u: float = min(1.0, (k - 0.1) / 0.4)
		for i in 2:
			var s := 1.0 if i else -1.0
			t.metades[i].position = Vector3(s * u * 0.28, 0.5 - max(0.0, u - 0.4) * 0.6, 0)
			t.metades[i].rotation = Vector3(0, 0, s * u * 1.3)
		if k > 0.78 and not g.fim:
			g.fim = true
			for m in t.metades:
				m.visible = false
			for i in min(t.pilha.size(), int(g.n * 1.5)):
				t.pilha[i].visible = true
			if g.n < precisa:
				t.tora.visible = true

func _texto(pai: Control, txt: String, y: float, tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = y
	l.anchor_bottom = y
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	pai.add_child(l)
	return l

## A lenha rachada do lado do fogão
func _lenha_fogao() -> void:
	var r := Node3D.new()
	mundo.add_child(r)
	r.global_position = Vector3(LENHA_FOGAO.x, mundo.chao(LENHA_FOGAO.x, LENHA_FOGAO.y), LENHA_FOGAO.y)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.36, 0.09, 0.12)
	for k in 6:
		var n := MeshInstance3D.new()
		n.mesh = bm
		n.material_override = _mat(Color(0.85, 0.72, 0.53) if k % 2 else Color(0.35, 0.24, 0.15))
		n.position = Vector3(-0.12 + (k % 3) * 0.13, 0.05 + (k / 3) * 0.09, 0)
		n.rotation.y = PI / 2 + 0.08 * (k % 2)
		r.add_child(n)

## O bule de ágata (no navegador é feito à mão)
func _bule() -> Node3D:
	var r := Node3D.new()
	mundo.add_child(r)
	var corpo := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.055
	cm.bottom_radius = 0.075
	cm.height = 0.16
	corpo.mesh = cm
	corpo.material_override = _mat(Color(0.82, 0.83, 0.8), 0.35, 0.2)
	corpo.position.y = 0.08
	r.add_child(corpo)
	var bico := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.012
	bm.bottom_radius = 0.02
	bm.height = 0.1
	bico.mesh = bm
	bico.material_override = corpo.material_override
	bico.position = Vector3(0.08, 0.11, 0)
	bico.rotation.z = -0.8
	r.add_child(bico)
	return r

# ------------------------------------------------------------------ café com a vó
func cafe_com_a_vo() -> void:
	var vovo := npc("vovo")
	var bule: Node3D = get_meta("bule")
	# pausa pro café: ela termina de passar, pega o bule e leva pra mesa
	vovo.olhar(jog.global_position)
	vovo.tocar("Falando")
	await ui.falar("Vó", "Brigada, meu filho. Chegou bem na hora: tô acabando de passar um café fresquinho.")
	vovo.olhar(Vector3(FOGAO.x, 0, FOGAO.y))
	vovo.tocar("Parado")
	Estado.tocar("xixi", Vector3(FOGAO.x, 1, FOGAO.y), -18.0, 1.6)   # o café escorrendo no coador
	await esperar(1.0)
	bule.visible = false
	await ui.falar("Vó", "Senta aí na mesa. E tem pão de queijo saindo do forno.")
	await vovo.caminho([mundo.HM(-4.0, -1.3), mundo.HM(-3.6, -0.55)], 1.1)
	# põe o bule, a xícara do Mateus e o prato na mesa
	var cadeira := mundo.HM(-2.6, -0.45)
	var alvo := mundo.HM(-2.6, -1.2)
	bule.visible = true
	bule.global_position = Vector3(-3.45, 0.78, -3.031)
	var lanche := _xicara_mateus(cadeira, alvo)
	vovo.olhar(jog.global_position)
	obj("Sentar pra tomar café com a vó")
	await act("Sentar à mesa", cadeira.x, cadeira.y, 1.6)
	jog.pode_mover = false
	put(cadeira.x, cadeira.y, alvo.x, alvo.y)
	jog.altura_olhos = 1.17
	await olhar(alvo.x, 0.85, alvo.y, 0.6)
	vovo.tocar("Falando")
	await ui.falar("Mateus", "Café preto com pão de queijo, vó? Isso aqui é o que eu mais gosto no mundo!")
	await ui.falar("Vó", "Eu sei, uai. Desde pequenininho cê pedia. Come à vontade, que fiz bastante.")
	await comer(cadeira, alvo, 4, true)
	jog.pode_mover = false
	jog.altura_olhos = 1.17
	await pensar_w("Hmm... quentinho. Que saudade disso.", 2.4)
	await conversa([
		["O vô ainda acorda antes do galo, vó?", [["Vó", "Ô, se acorda. Quarenta ano casada e nunca vi aquele homem dormir até o sol nascer."]]],
		["Na cidade não tem pão de queijo igual ao da senhora.", [["Vó", "Ah, isso é porque lá eles num põe amor, sô. Só polvilho."]]],
		["(comer calado)", [["Vó", "Tá com fome, hein? Come, come."]]],
	])
	feito("Sentar pra tomar café com a vó")
	lanche.queue_free()
	bule.queue_free()
	jog.altura_olhos = 1.62
	await esperar(0.3)
	jog.pode_mover = true
	await ui.falar("Vó", "Agora vai lá, que seu vô tá te esperando no curral.")
	vovo.tocar("Parado")

## A xícara e o prato de pão de queijo na frente do Mateus (xicaraMateus do navegador)
func _xicara_mateus(cadeira: Vector2, alvo: Vector2) -> Node3D:
	var u := (alvo - cadeira).normalized()
	var n := mundo.criar("lanche_vo_graca", Vector3(cadeira.x + u.x * 0.62, 0.785, cadeira.y + u.y * 0.62), atan2(u.x, u.y))
	n.scale = Vector3.ONE * 1.2
	for nome in ["Travessa_bolinho_de_chuva", "Bolinhos", "Bolinho_solto"]:
		var c := peca(n, nome)
		if c:
			c.visible = false
	return n

# ------------------------------------------------------------------ o curral
func curral() -> void:
	var vo := npc("vo")
	obj("Ajudar o vô no curral")
	radio("radio_faca", RADIO_PAIOL, -14.0)
	await ate(func():
		var p := vo.no.global_position
		return _vo_chegou and dist(p.x, p.z) < 3.2)
	vo.olhar(jog.global_position)
	vo.tocar("Falando")
	await ui.falar("Vô", "Chegou na hora. O cocho tá vazio. Vai lá no paiol e traz um saco de ração pra mim, ó. É aquela casinha de madeira ali atrás.")
	await conversa([
		["Esse rádio aí é do tempo do senhor, né, vô?", [["Vô", "É mais novo que você, sô! Só pega essa rádio de viola. E precisa de mais o quê?"]]],
		["Pode deixar, vô.", []],
	])
	vo.tocar("Parado")
	obj("Pegar um saco de ração no paiol")
	obj("Encher o cocho")
	var saco := instancia("racao_gado")   # o primeiro vem escondido: é o saco da tarefa
	if saco:
		saco.visible = true
		saco.global_position = Vector3(23.15, 0.05, -24.8)
		saco.rotation.y = 0.4
	await act("Pegar o saco de ração", 23.15, -24.8, 2.4, 0.4, 0.5, 0.8)
	if saco:
		saco.visible = false
	feito("Pegar um saco de ração no paiol")
	Estado.tocar("respira", null, -8.0)
	jog.mult_vel = 0.5
	jog.sem_correr = true
	Estado.tremor = max(Estado.tremor, 0.15)
	await pensar_w("Nossa senhora... que saco pesado! Isso aqui tem uns trinta quilo.", 2.8)
	_ofego()
	get_tree().create_timer(6.0).timeout.connect(func():
		if jog.mult_vel < 1.0:
			pensar("Ai, minhas costas...", 2))
	# 38ª leva: vale olhando pra qualquer parte do cocho
	await act("Despejar a ração no cocho", COCHO.x, COCHO.y, 2.9, 0.45, 1.4, 2.0)
	jog.mult_vel = 1.0
	jog.sem_correr = false
	var cocho := instancia("cocho_vacas")
	if cocho and peca(cocho, "Racao_no_cocho"):
		peca(cocho, "Racao_no_cocho").visible = true
	Estado.tocar("comer", Vector3(COCHO.x, 0.5, COCHO.y), -6.0, 0.6)   # a ração caindo no cocho
	feito("Encher o cocho")
	feito("Ajudar o vô no curral")
	vo.olhar(jog.global_position)
	vo.tocar("Falando")
	await ui.falar("Mateus", "Ufa... Vô, como é que o senhor carrega isso todo dia?")
	await ui.falar("Vô", "Costume, meu filho. Na sua idade eu carregava dois, um em cada ombro.")
	await ui.falar("Mateus", "Vô, o senhor comprou um cavalo?")
	await ui.falar("Vô", "Cavalo? Comprei não, uai. Faz anos que num tem cavalo nessa fazenda. Por quê?")
	await ui.falar("Mateus", "Essa noite eu acordei com um uivo, lá pelas duas e quarenta. Fui no banheiro e ouvi um trote bem pertinho da casa, rodando os fundos.")
	await ui.falar("Vô", "...Trote, de madrugada. Cê chegou a ver o bicho?")
	await conversa([
		["Achei que vi um vulto no bambuzal... mas eu tava morrendo de sono, vô. Era sombra.", [["Vô", "Sombra, é?"], ["Mateus", "É. Acordei no susto, nem tava enxergando direito. A cabeça inventa as coisa."]]],
		["Vi nada não. Acordei meio grogue, sono faz a gente ver coisa.", [["Vô", "Faz, é?..."], ["Mateus", "Faz. Eu tava mais dormindo que acordado."]]],
		["Pensei ter visto um trem preto passando correndo. Mas devia ser sombra.", [["Vô", "...Passando correndo."], ["Mateus", "Sombra, vô. Tava escuro e eu tava caindo de sono."]]],
	])
	await ui.falar("Mateus", "O barulho devia ser cavalo de algum vizinho que fugiu.")
	await ui.falar("Vô", "Ninguém aqui perto tem cavalo, Mateus. E hoje cedo faltava uma galinha no galinheiro.")
	await ui.falar("Mateus", "Então foi raposa, vô. Ou gambá.")
	await ui.falar("Vô", "Raposa num trota. E num é cavalo que fica rondando casa de madrugada na quaresma, não.")
	await conversa([
		["Ih, lá vem. Vai falar de lobisomem?", [["Mateus", "Lobisomem de filme é forte, peludão, mas nem dá medo. É tudo efeito."]]],
		["Vô, o senhor tá querendo me assustar?", [["Vô", "Querendo não. Tô avisando."], ["Mateus", "Já sei, lobisomem, né? Os de filme nem dão medo, vô. É tudo efeito."]]],
		["Então foi o quê, vô? Assombração?", [["Mateus", "Daqui a pouco o senhor fala que é lobisomem. Lobisomem de filme é peludão e nem dá medo."]]],
	])
	await ui.falar("Vô", "Num é desse que eu tô falando não.")
	# o medo da descrição: a viola do radinho vai sumindo, o coração e uma música de terror vão crescendo
	if is_instance_valid(_radio):
		create_tween().tween_property(_radio, "volume_db", -34.0, 0.8)
	Estado.musica("mus_escuro", -30.0)
	_medo = true
	_coracao()
	await ui.falar("Vô", "O de verdade é alto, sô. Mais alto que porta. E magro, magro que dá pra contar as costela.")
	Estado.musica_volume(-20.0, 4.0)
	await ui.falar("Vô", "O pelo é ralo, cheio de falha, parecendo bicho sarnento. Os braço e as perna é torto, deformado, cumprido demais pro corpo.")
	Estado.musica_volume(-14.0, 4.0)
	await ui.falar("Vô", "E a cara... a cara é meio de gente, Mateus. Meio de bicho, meio de gente. É isso que mais assusta.")
	Estado.musica_volume(-10.0, 3.0)
	Estado.tocar("coracao", null, -6.0)
	await pensar_w("(Mateus engole seco)", 2)
	await ui.falar("Vô", "Num duvida não, Mateus. Ainda mais na quaresma.")
	var c := await ui.escolher(["Ah, vô...", "Tá falando sério?", "(ficar calado)"])
	await ui.falar("Vô", ["Pode rir. Mas ontem eram sete galinhas. Hoje tem seis.", "Sério que nem missa. Ontem eram sete galinhas. Hoje tem seis.", "Tá vendo? Até cê ficou quieto. Ontem eram sete galinhas, hoje tem seis."][c])
	_medo = false
	Estado.musica("dia", -16.0)
	if is_instance_valid(_radio):
		create_tween().tween_property(_radio, "volume_db", -14.0, 2.0)
	vo.tocar("Parado")

## Ofegando com o saco nas costas (a cada 2,2 s)
func _ofego() -> void:
	while jog.mult_vel < 1.0:
		await esperar(2.2)
		if jog.mult_vel < 1.0:
			Estado.tocar("respira", null, -12.0)

## O coração batendo cada vez mais rápido enquanto o vô descreve o bicho
func _coracao() -> void:
	var bpm := 0.95
	while _medo:
		Estado.tocar("coracao", null, -20.0 + (0.95 - bpm) * 25.0)
		await esperar(bpm)
		bpm = max(0.6, bpm - 0.025)

# ------------------------------------------------------------------ o Billy e as pegadas
func o_billy_latindo() -> void:
	var vo := npc("vo")
	var billy := npc("billy")
	billy.por(-3, 38.5)
	billy.no.rotation.y = 0.0
	billy.tocar("Rosnando")
	Estado.tocar("latido", Vector3(-3, 0.5, 38.5), 2.0)
	await esperar(1.2)
	vo.tocar("Falando")
	await ui.falar("Vô", "Uai, o Billy tá latindo pro lado do milharal. Vai lá ver o que é, que eu termino aqui.")
	vo.tocar("Parado")
	obj("Ver por que o Billy tá latindo")
	# 38ª leva: lá na beira da mata, entre as árvores (só vê quem olhar; olhou, pisca e some)
	vulto_mata(-45.5, 30)
	await ate(func(): return dist(-3, 38.5) < 5.0)
	billy.tocar("Latindo")
	Estado.tocar("latido", Vector3(-3, 0.5, 38.5), 4.0)
	_pegadas()
	await act("Olhar o chão perto da cerca", CERCA.x, CERCA.y, 2.2, 0.3, 0.6)
	jog.pode_mover = false
	await olhar(-1.2, 0.0, 40.6, 1.0)
	Estado.musica("mus_tensao", -26.0)
	await pensar_w("Pegadas... Parecem de gente. Tem calcanhar, tem planta do pé... são humanoides.", 3.4)
	await pensar_w("Mas são todas deformadas. Os dedos são compridos demais, esticados, e na ponta de cada um... garra.", 3.8)
	Estado.tocar("coracao", null, -6.0)
	await pensar_w("Que trem é esse? O que será que fez isso?", 2.8)
	Estado.musica("dia", -16.0)
	billy.tocar("Parado")
	jog.pode_mover = true
	feito("Ver por que o Billy tá latindo")

## As pegadas humanoides deformadas na terra perto da cerca (calcanhar, planta e dedos compridos com garra)
func _pegadas() -> void:
	var r := Node3D.new()
	mundo.add_child(r)
	var m := _mat(Color(0.22, 0.15, 0.1))
	var garra := _mat(Color(0.08, 0.06, 0.05))
	var passos := [[-1.9, 38.6, 0.25], [-1.35, 39.4, 0.15], [-1.75, 40.3, 0.2], [-1.15, 41.0, 0.1]]
	for i in passos.size():
		var ps: Array = passos[i]
		var pe := Node3D.new()
		r.add_child(pe)
		pe.global_position = Vector3(ps[0], mundo.chao(ps[0], ps[1]) + 0.012, ps[1])
		pe.rotation.y = ps[2] + PI
		var lado := 1.0 if i % 2 else -1.0
		# calcanhar e planta (achatados)
		for parte in [[0.0, -0.1, 0.075, 0.1], [0.0, 0.06, 0.085, 0.14]]:
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = parte[2]
			cm.bottom_radius = parte[2]
			cm.height = 0.004
			mi.mesh = cm
			mi.material_override = m
			mi.position = Vector3(parte[0], 0, parte[1])
			mi.scale = Vector3(1, 1, parte[3] / parte[2])
			pe.add_child(mi)
		# os dedos compridos demais, esticados, e a garra na ponta
		for d in 4:
			var dx := (-0.06 + d * 0.04) * lado
			var dedo := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.018, 0.004, 0.16 + d % 2 * 0.03)
			dedo.mesh = bm
			dedo.material_override = m
			dedo.position = Vector3(dx, 0, 0.27)
			dedo.rotation.y = dx * 1.5
			pe.add_child(dedo)
			var g := MeshInstance3D.new()
			var gm := BoxMesh.new()
			gm.size = Vector3(0.01, 0.006, 0.05)
			g.mesh = gm
			g.material_override = garra
			g.position = Vector3(dx * 1.25, 0, 0.375)
			g.rotation.y = dx * 1.5
			pe.add_child(g)
