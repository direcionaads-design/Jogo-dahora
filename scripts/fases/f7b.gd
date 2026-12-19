extends Fase
## FASE 7B: o cerco (domingo, ~0h45) e a ida ao milharal com o vô (0h50).
## Portada de f7b(), milhoComVo() e espantalhoLugar() de referencia/index.html.
##
## A conversa é cortada: CRASH na janela da sala! O bicho força uma janela (ou a porta) e o Mateus
## tem que correr até lá e empurrar (aperte E ou clique rápido) antes que a barra acabe.
## → o vô segura a janela; pegar as correntes na despensa e passar na janela da sala
## → ele rodeia a casa e força 4 aberturas, cada vez com menos tempo → vai embora (uivo na mata)
## → pegar a lanterna, o sal grosso e o terço → sair com o vô
## → o milharal: seguir o vô em silêncio, o espantalho despenca na frente dos dois,
##   o lugar onde o Lucas caiu (só o tênis e o rastro arrastado pro mato) → o plano.
## Se ele arromba: susto e o cerco recomeça.
##
## Simplificações: o vô segura a janela de costas, sem os braços nela; sem a espingarda nas costas dele.

## As janelas da casa: id → [normal (pra fora), nome]
const JAN := {
	"salaF": [Vector2(0, 1), "janela da sala"], "avoF": [Vector2(0, 1), "janela do quarto do vô"],
	"quaT": [Vector2(0, -1), "janela do quarto do Mateus"], "cozT": [Vector2(0, -1), "janela da cozinha"],
	"cozO1": [Vector2(-1, 0), "janela do fogão"], "avoO": [Vector2(-1, 0), "janela do quarto do vô"],
	"quaL": [Vector2(1, 0), "janela do quarto"], "salL": [Vector2(1, 0), "janela do lado da sala"],
}

var lobo: Lobo
var J := {}                # id → {p, n, t, nome, a, b, sa, open, shake, lock, chain}
var porta := {}            # a porta da frente, como "abertura" (o bicho também força ela)
var _forca := 0.0          # W.porta.forca
var _corrente_porta: MeshInstance3D
var _run := 0
var _over := false
var _cliques := 0
var _cerco_on := false
var _hud: VBoxContainer
var _hud_l: Label
var _hud_b: ProgressBar
var _hud_d: Label
var _itens := {}           # lanterna, sal, terço, correntes (os objetos na casa)
var _seguir_vo := false    # o robô de teste anda atrás do vô
var _vo_dir := Vector2(-1, 0)
var _vo_ant = null
var _aviso_atras := 0.0
var _t := 0.0
var _restringe := false    # G.hook: o Mateus fica atrás do vô

func _process(dt: float) -> void:
	_vulto_tick(dt)
	_t += dt
	# as folhas das janelas: abertas/tremendo conforme o bicho força
	for id in J:
		var j: Dictionary = J[id]
		if j.a == null:
			continue
		var ang: float = j.open * 1.2 + (randf() - 0.5) * j.shake * 0.35
		(j.a as Node3D).rotation.y = j.sa * ang
		(j.b as Node3D).rotation.y = -j.sa * ang
	var pn: Node3D = mundo.portas.get("casa", {}).get("no")
	if pn and _forca > 0.0:
		pn.rotation.y = -1.4 + _forca * 0.3
	if _restringe:
		_mantem_atras()

func _input(e: InputEvent) -> void:
	super(e)
	if _cerco_on and (e.is_action_pressed("usar") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT)):
		_cliques += 1

## Roda uma função daqui a t segundos, se ainda for a mesma tentativa
func _depois(t: float, f: Callable) -> void:
	var r := _run
	get_tree().create_timer(t).timeout.connect(func():
		if r == _run and not _over:
			f.call())

func rodar() -> void:
	main.hora("madrugada")
	jog.lanterna.visible = false
	luzes(["cozinha", "sala", "fogao"])
	Estado.musica("mus_escuro", -12.0)
	_janelas()
	_objetos()
	lobo = Lobo.criar(self, mundo, jog)
	_hud_cria()
	while not await _cerco():
		pass
	await _milho_com_vo()

# ---------- as janelas: separa as folhas de madeira da malha do mundo, pra elas abrirem e tremerem ----------
func _janelas() -> void:
	for jd in mundo.pontos["janelas"]:
		var id: String = jd["id"]
		var n: Vector2 = JAN[id][0]
		var t := Vector2(n.y, -n.x)
		var p := Vector2(jd["x"], jd["z"])
		var half := 0.6125 if n.x == 0 else 0.662
		var j := {"p": p, "n": n, "t": t, "nome": JAN[id][1], "open": 0.0, "shake": 0.0, "lock": false, "a": null, "b": null, "sa": 1.0, "chain": null}
		var folhas := []
		for lado: float in [-1.0, 1.0]:
			var l0 := -half - 0.05 if lado < 0 else 0.004
			var l1 := -0.004 if lado < 0 else half + 0.05
			var c1 := p + t * l0 - n * 0.08
			var c2 := p + t * l1 - n * 0.28
			var mn := Vector3(minf(c1.x, c2.x), 0.85, minf(c1.y, c2.y))
			var mx := Vector3(maxf(c1.x, c2.x), 2.12, maxf(c1.y, c2.y))
			var piv := p + t * (lado * half) - n * 0.2
			folhas.append(mundo.separar("folha_%s_%d" % [id, int(lado)], mn, mx, Vector3(piv.x, 0, piv.y)))
		if folhas[0] and folhas[1]:
			j.a = folhas[0]
			j.b = folhas[1]
		# a corrente com cadeado (aparece quando tranca)
		var ch := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(1.05, 0.05, 0.05)
		ch.mesh = bx
		ch.material_override = _mat(Color(0.22, 0.22, 0.24), 0.4, 0.8)
		mundo.add_child(ch)
		var cp := p - n * 0.3
		ch.global_position = Vector3(cp.x, 1.48, cp.y)
		ch.rotation.y = atan2(t.x, t.y) + PI / 2
		ch.visible = false
		j.chain = ch
		J[id] = j
	porta = {"porta": true, "p": Vector2(0, 4), "n": Vector2(0, 1), "nome": "porta da frente"}
	_corrente_porta = MeshInstance3D.new()
	var bx2 := BoxMesh.new()
	bx2.size = Vector3(1.1, 0.05, 0.05)
	_corrente_porta.mesh = bx2
	_corrente_porta.material_override = _mat(Color(0.22, 0.22, 0.24), 0.4, 0.8)
	mundo.add_child(_corrente_porta)
	_corrente_porta.global_position = Vector3(0, 1.05, 3.84)
	_corrente_porta.visible = false

func _fecha_tudo() -> void:
	for id in J:
		J[id].open = 0.0
		J[id].shake = 0.0
		J[id].lock = false
		(J[id].chain as Node3D).visible = false
	_corrente_porta.visible = false
	_forca = 0.0
	mundo.porta("casa", false, 0.0)

## Lanterna, sal grosso, terço e as correntes (W.it do navegador), feitos aqui mesmo
func _objetos() -> void:
	var it: Dictionary = mundo.pontos["it"]
	var faz := func(k: String, malha: Mesh, cor: Color, dy := 0.0) -> MeshInstance3D:
		var m := MeshInstance3D.new()
		m.mesh = malha
		m.material_override = _mat(cor, 0.6)
		mundo.add_child(m)
		var p: Array = it[k]["p"]
		m.global_position = Vector3(p[0], p[1] + dy, p[2])
		_itens[k] = m
		return m
	var cil := CylinderMesh.new()
	cil.top_radius = 0.03
	cil.bottom_radius = 0.035
	cil.height = 0.22
	var lan: MeshInstance3D = faz.call("lanterna", cil, Color(0.12, 0.12, 0.13), 0.035)
	lan.rotation.z = PI / 2
	var saco := SphereMesh.new()
	saco.radius = 0.07
	saco.height = 0.12
	faz.call("sacoSal", saco, Color(0.95, 0.94, 0.9), 0.05)
	var tor := TorusMesh.new()
	tor.inner_radius = 0.06
	tor.outer_radius = 0.075
	faz.call("terco", tor, Color(0.35, 0.2, 0.1), 0.01)
	var cor := TorusMesh.new()
	cor.inner_radius = 0.12
	cor.outer_radius = 0.2
	var corr: MeshInstance3D = faz.call("correntes", cor, Color(0.25, 0.25, 0.27), 0.04)
	(corr.material_override as StandardMaterial3D).metallic = 0.8

# ---------- a barra de resistência ----------
func _hud_cria() -> void:
	_hud = VBoxContainer.new()
	_hud.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hud.position = Vector2(-170, 90)
	_hud.custom_minimum_size = Vector2(340, 0)
	_hud.alignment = BoxContainer.ALIGNMENT_CENTER
	_hud_l = Label.new()
	_hud_d = Label.new()
	for l in [_hud_l, _hud_d]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
	_hud_l.add_theme_font_size_override("font_size", 18)
	_hud_d.add_theme_font_size_override("font_size", 15)
	_hud_d.add_theme_color_override("font_color", Color(0.95, 0.76, 0.18))
	_hud_b = ProgressBar.new()
	_hud_b.custom_minimum_size = Vector2(300, 14)
	_hud_b.show_percentage = false
	var cor := StyleBoxFlat.new()
	cor.bg_color = Color(0.84, 0.25, 0.18)
	_hud_b.add_theme_stylebox_override("fill", cor)
	_hud.add_child(_hud_l)
	_hud.add_child(_hud_b)
	_hud.add_child(_hud_d)
	_hud.visible = false
	ui.add_child(_hud)

func _exit_tree() -> void:
	super()
	if is_instance_valid(_hud):
		_hud.queue_free()
	for k in _itens:
		if is_instance_valid(_itens[k]):
			_itens[k].queue_free()
	for id in J:
		if is_instance_valid(J[id].chain):
			J[id].chain.queue_free()
	if is_instance_valid(_corrente_porta):
		_corrente_porta.queue_free()

# ---------- um ataque: o bicho força uma abertura; o Mateus tem que chegar e empurrar ----------
func _ataque(a0: Dictionary, tempo: float, need: int, grita_vo: String, primeira := false) -> bool:
	var n: Vector2 = a0.n
	var pos: Vector2 = a0.p + n * 1.5
	var dentro: Vector2 = a0.p - n * 0.75
	var luz := luz_temp(Vector3(a0.p.x + n.x * 0.5, 1.9, a0.p.y + n.y * 0.5), Color(0.55, 0.55, 0.7), 1.0, 5.0, 0.0)   # luar batendo nele
	lobo.por(pos.x, pos.y, 0.0, "janela")
	lobo.virar(dentro.x, dentro.y)
	if not a0.has("porta"):
		a0.open = 0.35
		a0.shake = 0.45
	var p3 := Vector3(pos.x, 1.2, pos.y)
	Estado.tocar("bater", p3, 2.0)
	lobo.rosnar(1.3)
	Estado.tremor = 0.5
	if primeira:   # a primeira vez: rugido de monstro na cara do Mateus
		lobo.rugir(1.5)
		Estado.tocar("impacto", null, -4.0)
		Estado.tremor = 0.9
		vermelho(0.3, 0.4)
		fov_soco(0.3, 0.8)
	var res := 100.0
	var push := 0
	var t_bang := 0.0
	var falou := false
	var t0 := _t
	_hud_l.text = "A " + String(a0.nome).to_upper() + " TÁ CEDENDO!"
	_hud.visible = true
	_cliques = 0
	_cerco_on = true
	var r := _run
	var bot := Estado.has_meta("bot")
	var bot_t := 0.0
	while true:
		await get_tree().process_frame
		if r != _run:
			break
		var dt := get_process_delta_time()
		res -= 100.0 / tempo * dt
		_hud_b.value = maxf(0.0, res)
		var perto := dist(dentro.x, dentro.y) < 1.9
		_hud_d.text = "SEGURA! Aperte E ou clique rápido!" if perto else "Corre pra " + String(a0.nome) + "!"
		if bot:   # o robô de teste: vai até lá e empurra
			bot_t += dt
			if _t - t0 > 0.6 and not perto:
				jog.global_position = Vector3(dentro.x, mundo.chao(dentro.x, dentro.y) + 0.05, dentro.y)
			if perto and bot_t > 0.12:   # ~8 cliques por segundo (mesmo com poucos quadros por segundo)
				_cliques += int(bot_t / 0.12)
				bot_t = fmod(bot_t, 0.12)
		var k := _cliques
		_cliques = 0
		if perto and k > 0:
			push += k
			res = minf(100.0, res + 5.0 * k)
			Estado.tremor = maxf(Estado.tremor, 0.25)
			Estado.tocar("bater", Vector3(dentro.x, 1.2, dentro.y), -10.0, 0.8)
		t_bang -= dt
		if t_bang <= 0:
			t_bang = randf_range(0.35, 0.7)
			Estado.tocar("bater", p3, 0.0, randf_range(0.85, 1.1))
			if randf() < 0.4:
				lobo.rosnar(1.0)
			Estado.tremor = maxf(Estado.tremor, 0.15)
		var kk := 1.0 - maxf(0.0, res) / 100.0
		var f := maxf(0.0, 1.0 - float(push) / need)
		if a0.has("porta"):
			_forca = (0.08 + kk * 0.5) * f * (0.6 + randf() * 0.4)
		else:
			a0.open = (0.2 + kk * 0.75) * f
			a0.shake = 0.35 * f
		if not falou and _t - t0 > 1.1 and grita_vo != "":
			falou = true
			pensar("Vô: " + grita_vo, 2.2)
		if push >= need or res <= 0:
			break
	_cerco_on = false
	if is_instance_valid(luz):
		luz.queue_free()
	if r != _run:
		return false
	_hud.visible = false
	if res <= 0 and push < need:   # arrombou
		if a0.has("porta"):
			_forca = 0.0
			mundo.porta("casa", true, 0.3)
		else:
			a0.open = 1.0
			a0.shake = 0.0
		await _arrombou(a0)
		return false
	if a0.has("porta"):
		_forca = 0.0
		mundo.porta("casa", false, 0.0)
	else:
		a0.open = 0.0
		a0.shake = 0.0
	Estado.tremor = 0.4
	Estado.tocar("impacto", Vector3(dentro.x, 1.0, dentro.y), -6.0)
	lobo.pose = "stand"
	lobo.rosnar(0.9)
	_depois(0.5, func():
		if lobo.modo == "manual":
			lobo.visivel = false)
	return true

## Ele arrombou e entrou: o susto, e o cerco recomeça (G.caught)
func _arrombou(a0: Dictionary) -> void:
	_over = true
	_run += 1
	jog.pode_mover = false
	var f := -jog.cam.global_transform.basis.z
	f.y = 0
	f = f.normalized()
	lobo.por(jog.global_position.x + f.x * 0.9, jog.global_position.z + f.z * 0.9, 0.0, "jumpscare")
	lobo.virar(jog.global_position.x, jog.global_position.z)
	Estado.tocar("js_novo", null, 0.0)
	lobo.rugir(1.4)
	Estado.tremor = 1.5
	Estado.tinta_vermelha = 0.45
	await olhar(lobo.x, mundo.chao(lobo.x, lobo.z) + 1.5, lobo.z, 0.1)
	await esperar(1.0)
	await ui.fade(1, 0.25)
	Estado.tinta_vermelha = 0.0
	lobo.visivel = false
	await ui.card("Ele te pegou.", "Ele arrombou a %s e entrou na casa. A cena vai recomeçar." % a0.nome, 3.0)

# ---------- o cerco (uma tentativa). Devolve true se ele foi embora ----------
func _cerco() -> bool:
	_over = false
	_run += 1
	var r := _run
	Estado.set_objetivos([])
	_fecha_tudo()
	jog.sem_correr = true   # no cerco não dá pra correr
	jog.pode_mover = true
	jog.altura_olhos = 1.62
	for k in _itens:
		_itens[k].visible = true
	var vo := npc("vo")
	var vovo := npc("vovo")
	var pv: Vector2 = Estado.get_meta("f7_vo") if Estado.has_meta("f7_vo") else Vector2.INF
	if pv != Vector2.INF:   # vindo da conversa: andam até os lugares, sem teletransportar
		var pg: Vector2 = Estado.get_meta("f7_vovo")
		Estado.remove_meta("f7_vo")
		Estado.remove_meta("f7_vovo")
		vo.por(pv.x, pv.y, _pp())
		vovo.por(pg.x, pg.y, _pp())
		vo.caminho([Mundo.H(2.6, 2.5)], 1.2)
		vovo.caminho([Mundo.H(0.3, 1.6), Mundo.H(0.4, 0.2), Mundo.H(0.6, -0.4)], 1.0)
	else:
		var a := Mundo.H(2.6, 2.5)
		var b := Mundo.H(0.6, -0.4)
		var c := Mundo.H(3.6, 2.6)
		var o := Mundo.H(2.6, 4)
		vo.por(a.x, a.y, o)
		vovo.por(b.x, b.y, o)
		vo.tocar("Parado")
		vovo.tocar("Parado")
		put(c.x, c.y, o.x, o.y)
		await ui.fade(0, 0.6)
	# 1) a conversa é cortada: CRASH na janela da sala
	await ui.falar("Mateus", "Vô, eu num vou ficar aqui parado esperando...")
	Estado.musica("")
	await esperar(1.0)
	var js: Dictionary = J["salaF"]
	lobo.rosnar(0.8)
	jog.olhar_para(Vector3(js.p.x, 1.45, js.p.y), 0.45)   # o barulho vem da janela da sala
	await esperar(0.9)
	obj("Segure a janela da sala!")
	Estado.musica("mus_tensao", -10.0)
	if not await _ataque(js, 7.0, 10, "SEGURA A JANELA, MATEUS! EMPURRA!", true):
		return false
	feito("Segure a janela da sala!")
	await vo_diz("Segura aí, segura! ...Ele largou. Mas vai voltar.")
	await vo_diz("Eu fico na janela. Corre lá na despensa, do lado do saco de ração: tem umas corrente com cadeado. PEGA!")
	var na_jan: Vector2 = js.p - js.n * 0.42
	vo.caminho([na_jan], 1.6)   # de costas pra janela, segurando com o corpo
	_depois(na_jan.distance_to(Vector2(vo.no.global_position.x, vo.no.global_position.z)) / 1.6 + 0.2, func():
		vo.no.rotation.y = atan2(-js.n.x, -js.n.y)
		vo.tocar("Assustado"))
	# enquanto o Mateus busca a corrente, o bicho continua batendo na janela que o vô segura
	var segura := {"on": true}
	_bate_janela(js, segura, r)
	obj("Pegar as correntes com cadeado (despensa da cozinha)")
	var pc: Vector3 = _itens["correntes"].global_position
	await act("Pegar as correntes com cadeado", pc.x, pc.z, 1.8)
	if r != _run:
		return false
	_itens["correntes"].visible = false
	Estado.tocar("chave", null, -8.0)
	feito("Pegar as correntes com cadeado (despensa da cozinha)")
	obj("Trancar a janela da sala com a corrente")
	var pj: Vector2 = js.p - js.n * 0.6
	await act("Passar a corrente na janela", pj.x, pj.y, 1.7, 1.4, 0.5, 1.2)
	segura.on = false
	_tranca(js)
	feito("Trancar a janela da sala com a corrente")
	vo.tocar("Parado")
	await vo_diz("Isso! Agora eu fecho e tranco as janela do fundo e da cozinha. Cê fica de olho no resto e trava onde ele forçar!")
	for id in ["cozT", "cozO1", "salL"]:
		_tranca(J[id])
	vo.caminho([Mundo.H(0.4, 1.7)], 1.6)
	_vovo_assustada(vovo)
	# 2) ele rodeia a casa e tenta cada abertura
	var seq := [[J["avoO"], "No nosso quarto! A janela do lado!"], [porta, "Na porta! Ele tá na porta!"],
		[J["quaL"], "No seu quarto! A janela do seu quarto!"], [J["avoF"], "Lá na frente, no nosso quarto!"]]
	obj("Trave as janelas e a porta onde ele forçar (4)")
	var nn := 0
	var tempos := [5.2, 4.7, 4.3, 4.0]   # cada vez menos tempo pra chegar
	var msgs := ["Travou! Tô ouvindo ele dando a volta...", "A porta tá com corrente! Ele foi pro outro lado...", "Mais uma... Onde ele tá agora?"]
	for par in seq:
		await _ronda(randf_range(1.1, 1.8))
		if not await _ataque(par[0], tempos[nn], 11, par[1]):
			return false
		_tranca(par[0])
		nn += 1
		Estado.renomear_objetivo("Trave as janelas e a porta onde ele forçar (%d)" % (5 - nn), "Trave as janelas e a porta onde ele forçar (%d)" % (4 - nn))
		if nn < 4:
			pensar(msgs[nn - 1], 2.2)
	feito("Trave as janelas e a porta onde ele forçar (0)")
	# 3) ele desiste e vai embora
	Estado.musica("")
	lobo.visivel = false
	await esperar(2.0)
	Estado.tocar("uivo", Vector3(-60, 5, -40), 4.0)
	await esperar(2.2)
	vovo.tocar("Parado")
	vo.olhar(jog.global_position)
	vovo.olhar(jog.global_position)
	Estado.musica("mus_escuro", -14.0)
	await vo_diz("...Foi embora. Esse uivo veio lá do lado da mata.")
	await conversa([
		["Então é agora, vô. Se a gente sair quieto, ele nem percebe.", []],
		["Vô, eu tô com medo. Mas eu vou.", [["Vô", "Medo é bom, menino. Quem num tem medo é que morre primeiro."]]],
		["E se ele tiver esperando a gente lá fora?", [["Vô", "Se tivesse, tava forçando a porta ainda. Ele foi pra mata."], ["Mateus", "Então é agora."]]],
	])
	await diz(vovo, "Vó", "Meu Deus do céu... Cês vão sair com esse bicho rondando?")
	await vo_diz("O menino tá certo, Graça. É agora ou nunca.")
	jog.sem_correr = false
	vo.caminho([Mundo.H(1.0, 2.1)], 1.3)
	await vovo.caminho([Mundo.H(0.4, 0.2), Mundo.H(0.15, 1.5)], 1.1)
	vo.olhar(jog.global_position)
	vovo.olhar(jog.global_position)
	await vo_diz("Escuta bem. Pra quebrar o feitiço tem que desvirar a roupa dele. Ele deixa a roupa onde rolou.")
	await vo_diz("Primeiro o milharal, onde o Lucas ficou. Se ele tiver lá, a gente traz ele pra casa.")
	if Estado.medalha_billy:
		await diz(vovo, "Vó", "Então leva o sal grosso e o terço. ...Ué. Cadê sua medalha, menino?")
		await ui.falar("Mateus", "Pendurei na coleira do Billy, vó. Antes da festa.")
		await diz(vovo, "Vó", "...Que São Bento proteja os dois, então. E pega uma lanterna nova na mesinha.")
	else:
		await diz(vovo, "Vó", "Então leva o sal grosso e o terço. A medalha cê já tá usando. E pega uma lanterna nova na mesinha.")
	# os três, em qualquer ordem
	var falta := {"n": 3}
	for par in [["lanterna", "Pegar a lanterna", 1.7], ["sacoSal", "Pegar o saquinho de sal grosso", 1.7], ["terco", "Pegar o terço", 1.9]]:
		var objt: String = par[1]
		obj(objt)
		var m: MeshInstance3D = _itens[par[0]]
		var it := opcao(objt, m.global_position.x, m.global_position.z, Callable(), par[2], m.global_position.y + 0.05, 0.3)
		it.uma_vez = true
		it.usado.connect(func(_j):
			m.visible = false
			Estado.tocar("chave", null, -12.0)
			feito(objt)
			falta.n -= 1
			it.queue_free())
	await ate(func(): return falta.n <= 0)
	jog.lanterna.visible = true
	await diz(vovo, "Vó", "Vem cá. São Bento, protegei esse menino e meu velho. Vão com Deus, e voltem com Deus.")
	await vo_diz("Bora. Fica atrás de mim e num solta essa lanterna.")
	await vo_diz("Devagar com essa corrente da porta... sem barulho.")
	_corrente_porta.visible = false
	mundo.porta("casa", true)
	vo.caminho([Mundo.H(0.2, 2.4), Mundo.H(0, 5.4)], 1.4)
	obj("Sair com o vô")
	var sai := Mundo.H(0, 5.3)
	await ate(func(): return dist(sai.x, sai.y) < 1.8)
	feito("Sair com o vô")
	jog.pode_mover = false
	await ui.fade(1, 1.2)
	vovo.no.visible = false
	return true

func _pp() -> Vector2:
	return Vector2(jog.global_position.x, jog.global_position.z)

func vo_diz(txt: String) -> void:
	await diz(npc("vo"), "Vô", txt)

func diz(p: NPC, nome: String, txt: String) -> void:
	p.tocar("Falando")
	await ui.falar(nome, txt)
	p.tocar("Parado")

func _vovo_assustada(vovo: NPC) -> void:
	await vovo.caminho([Mundo.H(0.4, 1.6), Mundo.H(0.4, 0.2), Mundo.H(1.0, -0.9)], 1.2)
	vovo.tocar("Assustado")

## Tranca uma abertura com a corrente
func _tranca(a0: Dictionary) -> void:
	if a0.has("porta"):
		_corrente_porta.visible = true
	else:
		a0.open = 0.0
		a0.shake = 0.0
		a0.lock = true
		(a0.chain as Node3D).visible = true
	Estado.tocar("chave", null, -6.0, 0.8)

## O bicho batendo na janela que o vô segura (até o Mateus passar a corrente)
func _bate_janela(j: Dictionary, segura: Dictionary, r: int) -> void:
	var px: Vector2 = j.p + j.n * 1.5
	var k := 0
	var frases := ["Vô: ANDA, MATEUS! Num vou aguentar muito!", "Vô: A CORRENTE, MENINO! DEPRESSA!", "Vô: Ele tá forçando! CORRE!"]
	while segura.on and r == _run and not _over:
		Estado.tocar("bater", Vector3(px.x, 1.2, px.y), -1.0, randf_range(0.85, 1.1))
		j.shake = 0.35
		j.open = 0.12
		if randf() < 0.5:
			lobo.rosnar(0.9)
		Estado.tremor = maxf(Estado.tremor, 0.08)
		k += 1
		if k % 5 == 0:
			pensar(frases[(k / 5) % 3], 2)
		await esperar(0.25 + randf() * 0.25)
		j.shake = 0.12
		j.open = 0.04
		await esperar(0.35 + randf() * 0.6)
	j.shake = 0.0
	if not j.lock:
		j.open = 0.0

## Os passos dele rodeando a casa, cada hora de um lado
func _ronda(seg: float) -> void:
	var t1 := _t + seg
	var a := randf() * TAU
	while _t < t1:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		if randf() < dt * 2.2:
			a += randf_range(0.4, 1.0)
			Estado.tocar("pgr%d" % randi_range(0, 5), Vector3(cos(a) * 7.5, 0.5, sin(a) * 6.0), -4.0)
		if randf() < dt * 0.25:
			Estado.tocar("rosnado%d" % randi_range(0, 2), Vector3(cos(a) * 7.0, 1.0, sin(a) * 6.0), -6.0)

# ---------- 29ª leva: o milharal com o vô ----------
## Onde fica o espantalho: na beira da trilha de milho pisado, no meio do caminho até onde o Lucas caiu
func _espantalho_lugar() -> Dictionary:
	var rota := Labirinto.mpath()
	var iE := maxi(2, floori(rota.size() * 0.5))
	var pa: Vector2 = rota[iE]
	var pb: Vector2 = rota[iE + 1] if iE + 1 < rota.size() else rota[-1]
	var dl := maxf(0.001, pa.distance_to(pb))
	var d := (pb - pa) / dl
	var T := pa + d * minf(2.3, dl * 0.7)
	var n := Vector2(-d.y, d.x)
	return {"iE": iE, "d": d, "T": T, "S": T + n * 1.85}

## O Mateus fica sempre atrás do vô (se tentar passar na frente, para e o vô segura ele)
func _mantem_atras() -> void:
	var vo := npc("vo")
	var q := vo.no.global_position
	var ry := vo.no.rotation.y
	var f := Vector2(sin(ry), cos(ry))
	var rel := _pp() - Vector2(q.x, q.z)
	var fr := rel.dot(f)
	if fr > -0.9:
		jog.global_position.x -= f.x * (fr + 0.9)
		jog.global_position.z -= f.y * (fr + 0.9)
		if _t > _aviso_atras:
			_aviso_atras = _t + 6
			pensar("Melhor ficar atrás do vô...", 2)

## O ponto atrás do vô (e um pouco de lado), pra onde o Mateus deve ir
func _atras_vo() -> Vector2:
	var q := npc("vo").no.global_position
	var qv := Vector2(q.x, q.z)
	if _vo_ant != null:
		var m: Vector2 = qv - _vo_ant
		if m.length() > 0.08:
			_vo_dir = m.normalized()
			_vo_ant = qv
	else:
		_vo_ant = qv
	return qv - _vo_dir * 1.9 + Vector2(_vo_dir.y, -_vo_dir.x) * 0.9

func _physics_process(dt: float) -> void:
	super(dt)
	if _seguir_vo and Estado.has_meta("bot") and jog.pode_mover:   # o robô de teste vai atrás do vô
		var a := _atras_vo()
		var p := _pp()
		var np := p.move_toward(a, 3.0 * dt)
		jog.global_position = Vector3(np.x, mundo.chao(np.x, np.y) + 0.05, np.y)
		jog.rotation.y = atan2(-(a.x - p.x), -(a.y - p.y)) if p.distance_to(a) > 0.1 else jog.rotation.y

func _anda(pts: Array, v := 1.5) -> void:
	var vo := npc("vo")
	for p in pts:
		await vo.andar_ate(Vector3(p.x, 0, p.y), v)
		while dist(vo.no.global_position.x, vo.no.global_position.z) > 4.6:
			await esperar(0.2)
	vo.tocar("Parado")

func _milho_com_vo() -> void:
	var vo := npc("vo")
	main.hora("madrugada")
	luzes([])
	jog.lanterna.visible = true
	Estado.musica("")
	Labirinto.gerar()   # a trilha de milho pisado do sábado (a mesma das fases 5 e 6)
	var rota := Labirinto.mpath()
	var fim: Vector2 = rota[-1]
	var L := _espantalho_lugar()
	var iE: int = L.iE
	var d: Vector2 = L.d
	var T: Vector2 = L.T
	var esp := _espantalho_prepara(L)
	var arrasto := _arrasto(fim)
	var r0: Vector2 = rota[0]
	var r1: Vector2 = rota[1]
	put(13.4, r0.y - 0.6, r1.x, r1.y)
	vo.por(12.4, r0.y + 0.2, r1)
	vo.tocar("Parado")
	jog.sem_correr = true
	jog.pode_mover = true
	await ui.card("Domingo, 0h50", "A beira do milharal", 2.2)
	Estado.musica("mus_tensao", -14.0)
	await ui.fade(0, 1.2)
	await vo_diz("(cochichando) Psiu. Daqui pra frente, nem um pio.")
	await vo_diz("(cochichando) Fica atrás de mim e pisa onde eu pisar. Lanterna pro chão.")
	obj("Seguir o vô pelo milharal, em silêncio")
	_restringe = true
	_seguir_vo = true
	var sons := {"on": true}
	_barulhos(sons)
	var meio := ceili(iE / 2.0)
	await _anda(rota.slice(1, meio + 1))
	await ui.falar("Mateus", "(cochichando) Vô... cê ouviu isso?")
	await vo_diz("(cochichando) Ouvi. Fica quieto.")
	await esperar(1.0)
	var luar := luz_temp(Vector3(T.x, 3.4, T.y), Color(0.6, 0.63, 0.8), 0.8, 9.0, 0.0)   # um luar fraco no corredor
	await _anda(rota.slice(meio + 1, iE + 1), 1.35)
	# sem aviso: o vô chega perto e o espantalho despenca na frente dos dois
	if esp.anim and esp.anim.has_animation("Cabeca_virando"):
		esp.anim.play("Cabeca_virando")   # a cabeça de estopa vira devagar pros dois...
	await _anda([T - d * 1.5], 1.2)
	await ate(func(): return dist(T.x, T.y) < 5.4)
	_seguir_vo = false
	jog.pode_mover = false
	_restringe = false
	# ele despenca
	Estado.tocar("pgw%d" % randi_range(0, 5), Vector3(L.S.x, 1, L.S.y), 2.0)
	jog.olhar_para(Vector3(T.x, 0.9, T.y), 0.14)
	var tw2 := create_tween()
	tw2.tween_property(esp.piv, "rotation:x", PI / 2 - 0.04, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await esperar(0.34)
	Estado.tocar("impacto", Vector3(T.x, 0.3, T.y), 2.0)
	Estado.tocar("js_novo", null, -6.0)
	Estado.tremor = 1.0
	fov_soco(0.32, 0.7)
	vermelho(0.12, 0.2)
	vo.no.rotation.y = atan2(T.x - vo.no.global_position.x, T.y - vo.no.global_position.z)
	await pose_atirando(vo)
	await esperar(0.3)
	await olhar(T.x, 0.3, T.y, 0.35)
	await ui.falar("Mateus", "AAAH! VÔ!")
	await esperar(0.8)
	await ui.falar("Vô", "...É o espantalho. É só o espantalho do Antônio, menino.")
	tira_arma(vo)
	vo.tocar("Parado")
	if esp.anim:
		esp.anim.play("Vento")
	await ui.falar("Mateus", "(ofegando) Meu coração quase saiu pela boca...")
	await vo_diz("(cochichando) O mourão tava podre. Mas fala baixo. Se o bicho tiver aqui, já sabe que a gente chegou.")
	jog.pode_mover = true
	_restringe = true
	_seguir_vo = true
	var resto := [T + d * 1.2] + rota.slice(iE + 1, rota.size() - 2) + [fim + Vector2(0.6, -1.15)]
	await _anda(resto, 0.9)   # o vô para de lado, sem pisar no rastro
	_restringe = false
	_seguir_vo = false
	sons.on = false
	var gp := fim + Vector2(1.5, 0.4)
	if Estado.has_meta("bot"):
		jog.global_position = Vector3(gp.x, mundo.chao(gp.x, gp.y) + 0.05, gp.y)
	await ate(func(): return dist(gp.x, gp.y) < 1.2)
	feito("Seguir o vô pelo milharal, em silêncio")
	jog.pode_mover = false
	vo.no.rotation.y = atan2(fim.x - vo.no.global_position.x, fim.y - vo.no.global_position.z)
	await olhar(fim.x, 0.1, fim.y, 0.8)
	await pensar_w("Foi aqui. Foi bem aqui que eu vi o bicho em cima dele...", 3.2)
	await olhar(fim.x + 0.9, 0.05, fim.y + 0.55, 0.6)
	await pensar_w("O tênis do Lucas...", 2.4)
	await ui.falar("Mateus", "Lucas?... Lucas!")
	await esperar(1.2)
	vo.olhar(jog.global_position)
	await vo_diz("Ele num tá aqui, Mateus.")
	await olhar(fim.x - 3.5, 0.1, fim.y + 0.3, 0.9)
	await vo_diz("Óia o chão. O rastro dele, arrastado pro meio do mato. O bicho levou o menino.")
	Estado.musica("mus_escuro", -14.0)
	await ui.falar("Mateus", "Levou?! Então ele tá vivo, vô! Se fosse pra matar, matava ali mesmo!")
	await olhar(vo.no.global_position.x, 1.5, vo.no.global_position.z, 0.5)
	await vo_diz("Pode ser. Mas olha isso aqui: essa espingarda é velha, e eu só tenho três cartucho. Três!")
	await vo_diz("Com três tiro eu num seguro aquele trem. O Roberto tem munição, ele caça paca. A casa dele é lá atrás do morro do Osmair.")
	await conversa([
		["Então passa na casa do seu Osmair primeiro, vô. Se ele é o bicho, a resposta tá lá.", [["Vô", "...Cê num desiste, né? Tá bom. É no caminho mesmo."]]],
		["Vô, a gente viu um livro na casa dele. Vamo lá primeiro.", [["Vô", "O livro... Tá bom. Mas é rapidinho. Entra, olha e sai."]]],
		["A gente tem que saber o que o seu Osmair tá aprontando.", [["Vô", "Se ele num tiver em casa, a gente já sabe que é ele. Tá bom, passa lá primeiro."]]],
	])
	await vo_diz("Então tá combinado. Primeiro a casa do Osmair. Depois a do Roberto, pegar munição. E aí a gente acha o Lucas.")
	await vo_diz("Bora. Volta pela trilha, devagarinho.")
	await ui.fade(1, 1.4)
	if is_instance_valid(luar):
		luar.queue_free()
	arrasto.queue_free()
	jog.sem_correr = false
	jog.pode_mover = true
	# o espantalho fica caído? No navegador ele volta a ficar em pé nas fases seguintes
	esp.piv.rotation.x = 0.0

## Barulhos no milharal enquanto andam (galhos, vento)
func _barulhos(sons: Dictionary) -> void:
	var b := 0
	while sons.on:
		await esperar(2.6)
		b += 1
		if b % 3 == 0:
			var p := jog.global_position + Vector3(randf_range(-7, 7), 0.5, randf_range(-7, 7))
			Estado.tocar("pgw%d" % randi_range(0, 5), p, -10.0)

## O espantalho do mapa (instância "espantalho") ganha um pivô no pé do pau, pra poder despencar
func _espantalho_prepara(L: Dictionary) -> Dictionary:
	var S: Vector2 = L.S
	var T: Vector2 = L.T
	var e := instancia("espantalho")
	var y0 := mundo.chao(S.x, S.y)
	var piv := Node3D.new()
	mundo.add_child(piv)
	var dir := (T - S).normalized()
	piv.global_position = Vector3(S.x, y0, S.y)
	piv.rotation.y = atan2(dir.x, dir.y)   # o +z do pivô aponta pra trilha: girar em x derruba pra lá
	var anim: AnimationPlayer = null
	if e:
		e.reparent(piv, true)
		anim = e.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim:
			for a in ["Vento"]:
				if anim.has_animation(a):
					anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
			anim.play("Vento")
	# o pau do espantalho (vem na malha do mundo)
	var pau := mundo.separar("pau_espantalho", Vector3(S.x - 0.3, y0 - 0.3, S.y - 0.3), Vector3(S.x + 0.3, y0 + 1.5, S.y + 0.3), Vector3(S.x, y0, S.y))
	if pau:
		pau.reparent(piv, true)
	return {"piv": piv, "anim": anim}

## O rastro do Lucas arrastado pro mato: dois sulcos, milho deitado e o tênis branco caído de lado
func _arrasto(fim: Vector2) -> Node3D:
	var raiz := Node3D.new()
	mundo.add_child(raiz)
	var base := Vector3(fim.x - 0.2, mundo.chao(fim.x, fim.y), fim.y)
	raiz.global_position = base
	raiz.rotation.y = 0.12
	var esc := _mat(Color(0.07, 0.05, 0.03), 1.0)
	var pal := _mat(Color(0.43, 0.42, 0.23), 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for k in 10:
		for o in [-0.2, 0.2]:
			var m := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.55, 0.012, 0.15)
			m.mesh = b
			m.material_override = esc
			raiz.add_child(m)
			m.position = Vector3(-k * 0.5, 0.05, o + k * 0.035 + (rng.randf() - 0.5) * 0.04)
	for k in 7:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.9, 0.015, 0.06)
		m.mesh = b
		m.material_override = pal
		raiz.add_child(m)
		m.position = Vector3(-1.2 - k * 0.55, 0.06, (rng.randf() - 0.5) * 0.9)
		m.rotation.y = rng.randf() * PI
	var tenis := MeshInstance3D.new()   # o tênis branco do Lucas, caído de lado
	var tb := BoxMesh.new()
	tb.size = Vector3(0.28, 0.1, 0.11)
	tenis.mesh = tb
	tenis.material_override = _mat(Color(0.92, 0.92, 0.9), 0.7)
	raiz.add_child(tenis)
	tenis.position = Vector3(0.9, 0.06, 0.55)
	tenis.rotation = Vector3(0.7, 0, 1.35)
	return raiz
