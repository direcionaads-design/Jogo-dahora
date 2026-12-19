extends Fase
## FASE 6: a fuga pelo milharal. Portada de f6() e tropeco() de referencia/index.html.
##
## CORRE! O bicho vem atrás pelo mesmo caminho que o Mateus faz (o rastro dos passos).
## O rastro amarelo fraco no chão mostra os próximos corredores:
##   1) primeiro uma volta inteira em torno do lugar do Lucas (o "desvio" e a "rota");
##   2) ele aparece DE FRENTE num cruzamento → "Pro outro lado, pelo corredor!";
##   3) no corredor comprido ele corre do lado, dentro do milho, e passa na frente;
##   4) no fim do corredor ele aparece de frente de novo e abre-se uma brecha no milho (o beco):
##      lá dentro é apertado, num dá pra correr (mas ele também vem devagar);
##   5) saindo do milharal: tropeço OBRIGATÓRIO (aperte E rápido pra levantar);
##   6) passar por baixo da cerca de arame → cena: o Mateus cai, a lanterna falha, o bicho vem
##      de quatro, se ergue pra dar a patada... e o vô atira. Ele foge. Dentro de casa, a vó reza.
## Se ele te alcança: susto, e a fuga recomeça do começo (o milharal volta como era).
##
## Simplificações: o vô não tem uma animação de mirar, então os braços dele são dobrados na mão
## (pelos ossos) e a espingarda fica no ombro; sem a mão do bicho tremendo na patada.

var lobo: Lobo
var PS: Dictionary             # Labirinto.passagem (MZ.pass)
var sai := 0
var rota: Array = []
var ev := {}
var visitadas: Array = []
var _t := 0.0                  # TIME
var _run := 0                  # cada tentativa (os timers velhos não valem mais)
var _over := false             # G.over: ele te pegou
var _hook := false             # G.hook ligado
var _cerca: Interagivel
var _cerca_feita := false
var _mira = null               # Vector3: a cabeça fica virada pra lá
var _mira_vel := 8.0
var _segue_lobo := false
var _lanterna_on := true
var _pisca := 0.0
var _pisca_vivo := false
var _prox := 0.0
var _lw: OmniLight3D           # o luar em cima do bicho (só com a lanterna acesa)
var _fundo: OmniLight3D        # o fiozinho de luar atrás dele (recorta a silhueta)
var _rastro_on := true
var _rastro_t := 0.0
var _pontos: Array = []        # o rastro: os próximos pontos
var _bolinhas: Array[MeshInstance3D] = []
var _qte := false
var _qte_n := 0
var _arma: Node3D
var _milho_pronto := false

func _process(dt: float) -> void:
	_t += dt
	if _segue_lobo and lobo:
		_mira = Vector3(lobo.x, mundo.chao(lobo.x, lobo.z) + 0.8, lobo.z)
	if _mira != null:
		seguir_olhar(_mira, dt, _mira_vel)
	# a lanterna
	_pisca = maxf(0.0, _pisca - dt * 0.4)
	if _pisca_vivo:
		_lanterna_piscando()
	jog.lanterna.visible = _lanterna_on
	jog.lanterna.light_energy = 2.2 * (0.12 if randf() < _pisca * 0.45 else 1.0)
	if _hook and not _over:
		_gancho()
	# o rastro amarelo no chão
	_rastro_t -= dt
	if _rastro_t <= 0:
		_rastro_t = 0.2
		_pontos = _rastro() if _rastro_on else []
		_desenha_rastro()
	if Estado.has_meta("bot"):
		_bot(dt)

func _input(e: InputEvent) -> void:
	super(e)
	if not _qte:
		return
	if e.is_action_pressed("usar"):
		_bate()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_bate()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE:
		_bate()

func _pp() -> Vector2:
	return Vector2(jog.global_position.x, jog.global_position.z)

## Roda uma função daqui a t segundos, se ainda for a mesma tentativa (o setTimeout do navegador)
func _depois(t: float, f: Callable) -> void:
	var r := _run
	get_tree().create_timer(t).timeout.connect(func():
		if r == _run and not _over:
			f.call())

## Uma animação "na mão": f(k) com k de 0 a 1 durante d segundos
func _anima(d: float, f: Callable) -> void:
	var t := 0.0
	while t < d:
		await get_tree().process_frame
		t += get_process_delta_time()
		f.call(minf(1.0, t / d))

func rodar() -> void:
	Labirinto.gerar()
	main.hora("madrugada")
	Estado.musica("mus_escuro", -10.0)
	luzes(["varanda", "casaForte", "luaCerca", "lampiao", "poste"])
	PS = Labirinto.passagem
	sai = Labirinto.idv(Labirinto.SAI)
	_prepara_milho()
	# 62ª leva: a volta em torno do Lucas, e (78ª) antes dela o desvio
	if not PS.is_empty():
		var a9 := Labirinto.id(9, 9)
		var b9 := Labirinto.id(8, 9)
		var l := Labirinto.caminho(b9, Labirinto.id(9, 10), {a9: true})
		if l.size() > 6:
			rota = [a9] + l + [a9]
		if not rota.is_empty() and PS.has("desvio"):
			rota = [a9] + PS["desvio"] + rota.slice(1)
	var lucas := npc("lucas")
	lucas.por(-9.0, 78.2)
	lucas.no.rotation.y = 1.2
	lucas.tocar("Desmaiado")
	lobo = Lobo.criar(self, mundo, jog)
	lobo.pegou.connect(func():
		if _hook and not _over:
			_over = true)
	_cerca = opcao("Passar por baixo da cerca", 0.0, 42.4, func(_j): _cerca_feita = true, 3.0, -1.0, 0.8)
	_cerca.ativo = false
	var c5 = null
	if Estado.has_meta("cont5"):
		c5 = Estado.get_meta("cont5")
		Estado.remove_meta("cont5")
	while not await _fuga(c5):
		c5 = null
	# dentro de casa
	jog.sem_gastar_folego = false
	await ui.falar("Vô", "Tá tudo bem, Mateus? Levanta! Corre pra dentro, menino! Anda!")
	# 69ª leva: corta direto pros dois dentro de casa
	jog.pode_mover = false
	await ui.fade(1, 0.6)
	put(0.4, 2.2, -1.0, 3.2)
	lobo.visivel = false
	lobo.modo = "off"
	lucas.no.visible = false
	var vo := npc("vo")
	_tira_arma(vo)
	vo.por(-1.0, 3.2, _pp())
	vo.tocar("Parado")
	var vovo := npc("vovo")
	var hv := Mundo.H(2.0, 2.2)
	vovo.por(hv.x, hv.y, _pp())
	vovo.tocar("Parado")
	luzes(["cozinha", "sala", "varanda"])
	_lanterna_on = false
	mundo.porta("casa", false, 0.0)
	Estado.tocar("chave", null, -6.0)
	Estado.musica("")
	_mira = null
	await ui.fade(0, 0.6)
	Estado.tremor = 0.3
	vo.tocar("Falando")
	await ui.falar("Vô", "Tá machucado? Fala, menino!")
	vo.tocar("Parado")
	await ui.falar("Mateus", "O Lucas... o bicho pegou o Lucas, vô! Ele tá caído lá no milharal!")
	vovo.tocar("Falando")
	await ui.falar("Vó", "Ave Maria, cheia de graça, o Senhor é convosco... São Bento, protegei...")
	vovo.tocar("Parado")
	await ui.fade(1, 1.4)
	_desfaz_milho()   # (a tela fica preta: a fase 7 começa com a cartela)

## preparaFuga: o corredor da linha 3 fica comprido e reto, e as saídas dos lados são tampadas
func _prepara_milho() -> void:
	if PS.is_empty() or _milho_pronto:
		return
	_milho_pronto = true
	Labirinto.prepara_fuga_grafo()
	mundo.milho_tirar(PS["abre"])
	mundo.milho_cortar(PS["abre"])
	mundo.milho_por(PS["tampa"])
	for r in PS["tampa"]:
		mundo.milho_caixa(r)

## fechaPassagem: volta o milharal como era (pra tentar de novo)
func _desfaz_milho() -> void:
	mundo.milho_restaurar()
	Labirinto.desfaz_fuga_grafo()
	_milho_pronto = false

## As cercas dos lados do pasto (W.fenceSides): só deixam passar por baixo da cerca
func _lados(on: bool) -> void:
	for c in mundo.solidos:
		if c.get_meta("tag", "") == "lado":
			(c.get_child(0) as CollisionShape3D).set_deferred("disabled", not on)

# ---------- a fuga (uma tentativa). Devolve true se chegou no vô ----------
func _fuga(c5) -> bool:
	_run += 1
	_over = false
	ev = {"etapa": "", "frente": false, "lado": false, "tropeco": false, "k_rota": 0, "volta_feita": false,
		"no_beco": false, "ja_no_beco": false, "beco_aviso": false, "tF": 0.0}
	visitadas.clear()
	_cerca_feita = false
	_cerca.ativo = false
	_rastro_on = true
	jog.sem_correr = false
	jog.mult_vel = 1.0
	jog.altura_olhos = 1.62
	jog.cam.rotation.z = 0.0
	jog.cam.fov = 70.0
	_mira = null
	_lanterna_on = true
	Estado.set_objetivos([])
	lobo.boost = 1.0
	lobo.lento = 1.0
	lobo.pode_pegar = true
	lobo.sombra(false)
	if c5 != null:
		lobo.por(c5.x, c5.y, 0.0, "crawl")
		lobo.virar(jog.global_position.x, jog.global_position.z)
		jog.olhar_para(Vector3(0, 1.6, 0), 0.45)   # a cabeça vira pro lado de casa
	else:
		var a := Labirinto.ctr(Labirinto.S[1])
		var b := Labirinto.ctr(Labirinto.S[2])
		put(a.x, a.y, b.x, b.y)
		lobo.por(-10.1, 78.45, PI / 2, "crawl")
	jog.sem_gastar_folego = true
	jog.folego = 1.0
	jog.pode_mover = true
	await ui.fade(0, 0.3)
	Estado.tremor = 0.6
	pensar("CORRE! Segure Shift pra correr e vai pelas luzinhas, onde tem que virar!", 3.2)
	obj("CORRA! Fuja pelo labirinto de milho até a cerca")
	await esperar(1.0 if c5 != null else 1.4)
	lobo.rosnar(1.4)
	lobo.trilha = [Vector2(lobo.x, lobo.z), _pp()]
	lobo.re_trilha = true
	lobo.modo = "maze"
	lobo.boost = 1.0
	_lados(true)
	_hook = true
	var z0 := Labirinto.Z0
	await ate(func(): return _over or jog.global_position.z < z0 - 0.3 or _cerca_feita or jog.global_position.z < 41)
	if _over:
		return await _pego()
	obj("Passe por baixo da cerca de arame (pano branco)")
	if not _cerca_feita and jog.global_position.z >= 41:
		pensar("A cerca! Chegue perto e aperte E pra passar por baixo.", 3.5)
	await ate(func(): return _over or _cerca_feita or jog.global_position.z < 41)
	if _over:
		return await _pego()
	lobo.pode_pegar = false
	_cerca.ativo = false
	if _cerca_feita:
		jog.pode_mover = false
		create_tween().tween_property(jog, "altura_olhos", 0.7, 0.3)
		lobo.lento = 0.3
		Estado.tocar("rasga_chiado", null, -6.0)
		await esperar(0.9)
		jog.global_position.z = 41.3
		jog.altura_olhos = 1.62
		lobo.lento = 1.0
		jog.pode_mover = true
		pensar("O arame rasgou a camisa...", 2)
	_rastro_on = false
	feito("Passe por baixo da cerca de arame (pano branco)")
	_lados(false)
	await _cena_vo()
	return true

## G.caught: o susto, e a cena recomeça
func _pego() -> bool:
	_hook = false
	_qte = false
	jog.pode_mover = false
	lobo.modo = "manual"
	lobo.visivel = true
	var f := -jog.cam.global_transform.basis.z
	f.y = 0
	f = f.normalized()
	lobo.x = jog.global_position.x + f.x * 0.9
	lobo.z = jog.global_position.z + f.z * 0.9
	lobo.virar(jog.global_position.x, jog.global_position.z)
	lobo.pose = "jumpscare"
	_mira = Vector3(lobo.x, mundo.chao(lobo.x, lobo.z) + 1.5, lobo.z)
	_mira_vel = 20.0
	Estado.tocar("js_novo", null, 0.0)
	lobo.rugir(1.4)
	Estado.tremor = 1.5
	Estado.tinta_vermelha = 0.45
	await esperar(1.1)
	await ui.fade(1, 0.25)
	Estado.tinta_vermelha = 0.0
	_mira = null
	_mira_vel = 8.0
	lobo.modo = "manual"
	lobo.visivel = false
	await ui.card("Ele te pegou.", "Ele te alcançou no milharal. A cena vai recomeçar.", 3.0)
	_desfaz_milho()
	_prepara_milho()
	_lados(false)
	await ui.fade(1, 0.01)
	return false

# ---------- o rastro amarelo fraco no chão (G.rastro) ----------
func _ctrs(cs: Array) -> Array:
	return cs.map(func(c): return Labirinto.ctr(c))

## Não passar pela célula onde o bicho está
func _bl_lobo(pc: int) -> Dictionary:
	var wc := Labirinto.cel(lobo.x, lobo.z) if lobo.visivel else -1
	return {wc: true} if wc >= 0 and wc != pc else {}

func _rastro() -> Array:
	var p := _pp()
	var pc := Labirinto.cel(p.x, p.y)
	var sx := Labirinto.ctr(sai).x
	if not PS.is_empty() and ev.etapa == "corredor" and pc >= 0:
		var c := Labirinto.caminho(pc, PS["E"], _bl_lobo(pc))
		if c.is_empty():
			c = Labirinto.caminho(pc, PS["E"])
		if c.is_empty():
			c = [pc]
		return _ctrs(c.slice(1, 7))
	if not rota.is_empty() and not ev.volta_feita and ev.etapa == "" and pc >= 0:
		var k: int = ev.k_rota
		var alvo: int = rota[mini(k + 1, rota.size() - 1)]
		if rota[k] == pc:
			return _ctrs(rota.slice(k + 1, k + 7))
		var c := Labirinto.caminho(pc, alvo)
		if c.is_empty():
			c = [pc]
		return _ctrs((c.slice(1) + rota.slice(k + 2, k + 6)).slice(0, 6))
	if not PS.is_empty() and ev.etapa == "beco":
		var k := 0
		var bd := 1e9
		var pts: Array = PS["pts"]
		for i in pts.size():
			var d: float = (pts[i] as Vector2).distance_to(p)
			if d < bd:
				bd = d
				k = i
		var c := Labirinto.caminho(PS["F"], sai)
		if c.is_empty():
			c = [PS["F"]]
		return pts.slice(k + 1) + _ctrs(c.slice(1, 4))
	if pc < 0:
		return [Vector2(clampf(p.x, sx - 1, sx + 1), 43), Vector2(-2.6, 42.3)] if p.y > 42.2 else []
	var c := Labirinto.caminho(pc, sai, _bl_lobo(pc))
	if c.is_empty():
		c = Labirinto.caminho(pc, sai)
	if c.is_empty():
		c = [pc]
	var r := _ctrs(c.slice(1, 7))
	if c.size() <= 7:
		r += [Vector2(sx, Labirinto.Z0 - 0.6), Vector2(sx, 43)]
	return r

## Bolinhas amarelas fracas no chão, do Mateus até os próximos pontos
func _desenha_rastro() -> void:
	if _bolinhas.is_empty():
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 0.82, 0.25, 0.45)
		var disco := CylinderMesh.new()
		disco.top_radius = 0.06
		disco.bottom_radius = 0.06
		disco.height = 0.004
		disco.radial_segments = 10
		for i in 22:
			var m := MeshInstance3D.new()
			m.mesh = disco
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mundo.add_child(m)
			_bolinhas.append(m)
	var n := 0
	if not _pontos.is_empty():
		var a := _pp()
		var anda := 1.0   # a primeira bolinha fica 1 m à frente
		for q in _pontos:
			var b: Vector2 = q
			var seg := a.distance_to(b)
			while anda < seg and n < _bolinhas.size():
				var c := a.lerp(b, anda / seg)
				_bolinhas[n].global_position = Vector3(c.x, mundo.chao(c.x, c.y) + 0.03, c.y)
				_bolinhas[n].visible = true
				n += 1
				anda += 0.85
			anda -= seg
			a = b
	for i in range(n, _bolinhas.size()):
		_bolinhas[i].visible = false

# ---------- G.hook: os sustos da fuga ----------
## Uma célula n passos atrás do Mateus (mais longe da saída)
func _atras(n: int) -> int:
	var pc := Labirinto.cel(jog.global_position.x, jog.global_position.z)
	if pc < 0:
		return Labirinto.idv(Labirinto.LUC)
	var d := Labirinto.bfs(pc)
	var best := -1
	var bs := -1
	for c in d.size():
		if d[c] == n and Labirinto.dS[c] > bs:
			bs = Labirinto.dS[c]
			best = c
	return best if best >= 0 else Labirinto.idv(Labirinto.LUC)

func _gancho() -> void:
	var p := _pp()
	_cerca.global_position = Vector3(clampf(p.x, -35, 15), mundo.chao(clampf(p.x, -35, 15), 42.4) + 0.5, 42.4)
	var pc := Labirinto.cel(p.x, p.y)
	if pc >= 0 and (visitadas.is_empty() or visitadas[-1] != pc):
		visitadas.append(pc)
	# tropeço OBRIGATÓRIO logo depois de sair do milharal, antes da cerca
	if not PS.is_empty() and not ev.tropeco and pc < 0 and p.y < Labirinto.Z0 - 0.5 and p.y > 42.6:
		ev.tropeco = true
		ev.etapa = "fim"
		jog.sem_correr = false
		jog.mult_vel = 1.0
		_cerca.ativo = false
		_tropeco(func(n: int) -> int: return visitadas[maxi(0, visitadas.size() - 1 - n)] if visitadas.size() > 0 else sai)
		return
	# dentro do beco: o Mateus não corre e mal anda; o bicho também entra devagar, espremido
	if not PS.is_empty():
		var dentro := Labirinto.na_passagem(p.x, p.y, 0.1)
		if dentro:
			jog.sem_correr = true
			jog.mult_vel = 0.6
			ev.no_beco = true
			if not ev.beco_aviso:
				ev.beco_aviso = true
				pensar("É apertado demais... num dá pra correr!", 2.4)
				Estado.tocar("coracao", null, -6.0)
			if randf() < 0.04:
				Estado.tocar("pgw%d" % randi_range(0, 5), jog.global_position, -12.0)
		elif ev.no_beco:
			ev.no_beco = false
			jog.sem_correr = false
			jog.mult_vel = 1.0
		if lobo.modo == "maze" and (ev.etapa == "beco" or ev.etapa == "fim"):
			lobo.boost = 0.18 if Labirinto.na_passagem(lobo.x, lobo.z, 0.3) else (0.45 if ev.etapa == "beco" else 1.0)
		if ev.etapa == "beco" and (PS["Fs"] as Array).has(pc) and not dentro and ev.ja_no_beco:
			ev.etapa = "fim"
		if dentro:
			ev.ja_no_beco = true
	if pc < 0:
		return
	var ds: int = Labirinto.dS[pc]
	# 62ª leva: antes do susto de frente, o rastro leva o Mateus por uma volta inteira em torno do Lucas
	if not rota.is_empty() and not ev.volta_feita:
		var k := rota.find(pc, maxi(0, ev.k_rota))
		if k >= ev.k_rota and k <= ev.k_rota + 3:
			ev.k_rota = k
		if ev.k_rota >= rota.size() - 1:
			ev.volta_feita = true
		return
	# 1) ele aparece DE FRENTE num cruzamento: tem que mudar de direção
	if not ev.frente and (pc == Labirinto.alt or ds <= Labirinto.dS[Labirinto.alt] - 1) and ds > 4:
		ev.frente = true
		var c := pc
		var dir = null
		for k in 3:   # no mesmo corredor, em linha reta: dá pra ver ele vindo
			var nx := -1
			for n in Labirinto.viz(c):
				if Labirinto.dS[n] == Labirinto.dS[c] - 1:
					nx = n
					break
			if nx < 0 or nx == sai or (dir != null and nx - c != dir):
				break
			dir = nx - c
			c = nx
		var q := Labirinto.ctr(c)
		lobo.x = q.x
		lobo.z = q.y
		lobo.visivel = true
		lobo.modo = "manual"
		lobo.virar(p.x, p.y)
		lobo.pose = "roar"
		lobo.rugir(1.3)
		Estado.tocar("impacto", null, -4.0)
		Estado.tremor = 0.8
		vermelho(0.2, 0.25)
		_pisca = 0.4
		pensar("ELE TÁ NA FRENTE! Pro outro lado, pelo corredor!" if not PS.is_empty() else "ELE TÁ NA FRENTE! Volta, volta!", 2.4)
		ev.tF = _t
		if not PS.is_empty():
			ev.etapa = "corredor"
		_mira = Vector3(q.x, mundo.chao(q.x, q.y) + 1.5, q.y)   # a cabeça vira pro bicho e o Mateus trava de susto
		_mira_vel = 10.0
		jog.mult_vel = 0.35
		_depois(1.4, func():
			_mira = null
			_mira_vel = 8.0
			jog.mult_vel = 1.0)
		_depois(1.9, func():   # ruge um tempão antes de vir, e vem devagar no começo
			if lobo.modo != "manual":
				return
			lobo.re_trilha = true
			lobo.modo = "maze"
			lobo.pose = "crawl"
			lobo.boost = 0.7
			_depois(3.5, func(): lobo.boost = 1.0))
		return
	# 2') NO CORREDOR LONGO: ele corre do lado, dentro do milho, e passa na frente; no fim do corredor
	#     ele aparece DE FRENTE e uma brecha estreita no milho aparece bem ali
	if not PS.is_empty() and ev.etapa == "corredor":
		if not ev.lado and _t - ev.tF > 2.2 and (PS["cor"] as Array).slice(1, 3).has(pc) and lobo.modo == "maze":
			ev.lado = true
			var s := 1.0 if randf() < 0.5 else -1.0
			var fx := -sin(jog.rotation.y)
			var fz := -cos(jog.rotation.y)
			lobo.lado = {"t": 0.0, "d": 2.4, "px": -fz * s, "pz": fx * s, "fim": func():
				lobo.modo = "manual"
				lobo.visivel = false
				_depois(9.0, func():   # se o Mateus enrolar, ele volta por trás
					if ev.etapa != "corredor" or lobo.visivel:
						return
					var q := Labirinto.ctr(_atras(4))
					lobo.x = q.x
					lobo.z = q.y
					lobo.visivel = true
					lobo.re_trilha = true
					lobo.modo = "maze"
					lobo.rosnar(1.2))}
			lobo.x = p.x - fz * s * 2.7 - fx * 3
			lobo.z = p.y + fx * s * 2.7 - fz * 3
			lobo.pose = "crawl"
			lobo.visivel = true
			lobo.modo = "lado"
			Estado.tocar("pgr%d" % randi_range(0, 5), Vector3(lobo.x, 1, lobo.z), 0.0)
			_depois(0.7, func():
				pensar("Ele tá correndo do meu lado... passando na minha frente!", 2.4)
				lobo.rosnar(0.9))
			return
		if pc == PS["E"] and p.x < PS["xl"] + 2.6:
			_beco()
		return

## 60ª leva: assim que entra na célula 8, a brecha abre do lado dele; o bicho aparece lá no fundo
func _beco() -> void:
	ev.etapa = "beco"
	var q: Vector2 = PS["lobo"]
	Estado.tocar("pgr%d" % randi_range(0, 5), Vector3(q.x, 1, q.y), 2.0)
	# a lanterna pega ele em cheio por ~1,2 s, depois só o fio de lua
	luz_temp(Vector3(q.x + 2.2, 1.9, q.y), Color(1.0, 0.94, 0.85), 1.1, 6.0, 1.5)
	luz_temp(Vector3(q.x + 0.8, 3.0, q.y), Color(0.6, 0.65, 0.85), 0.6, 7.0, 4.5)
	lobo.x = q.x
	lobo.z = q.y
	lobo.visivel = true
	lobo.modo = "manual"
	lobo.virar(jog.global_position.x, jog.global_position.z)
	lobo.pose = "roar"
	lobo.rugir(1.4)
	Estado.tocar("impacto", null, -3.0)
	Estado.tremor = 0.3
	vermelho(0.12, 0.2)
	_mira = Vector3(q.x, mundo.chao(q.x, q.y) + 1.35, q.y)
	_mira_vel = 12.0
	jog.mult_vel = 0.3
	pensar("DE NOVO NA FRENTE!", 1.6)
	fov_soco(0.12, 0.45)
	# a brecha no milho
	mundo.milho_tirar(PS["rects"])
	mundo.milho_cortar(PS["rects"])
	Estado.tocar("rasga_chiado", Vector3(PS["xl"], 1, PS["ez"] - 1), -8.0)
	_depois(1.4, func():
		_mira = Vector3(PS["xl"], mundo.chao(PS["xl"], PS["ez"]) + 0.9, PS["ez"] - 0.6)
		_mira_vel = 8.0
		pensar("ALI! Uma brecha no milho! ENTRA!", 2.6))
	_depois(2.1, func():
		_mira = null
		jog.mult_vel = 1.0)
	# ele ruge e só vem quando o Mateus já entrou no beco (ou depois de 4 s parado), e vem devagar
	var t0 := _t
	var vem := func(eu: Callable) -> void:
		if lobo.modo != "manual" or ev.etapa != "beco":
			return
		if not ev.no_beco and _t - t0 < 4.2:
			_depois(0.1, func(): eu.call(eu))
			return
		lobo.re_trilha = true
		lobo.modo = "maze"
		lobo.pose = "crawl"
		lobo.boost = 0.45
		lobo.rosnar(1.2)
	_depois(2.6, func(): vem.call(vem))

# ---------- tropeço: LEVANTA! (tropeco() do navegador) ----------
func _tropeco(atras: Callable) -> void:
	var r := _run
	jog.pode_mover = false
	Estado.tremor = 1.1
	Estado.tocar("impacto", null, -2.0)
	pensar("AI! Tropecei numa raiz!", 1.6)
	create_tween().tween_property(jog, "altura_olhos", 0.55, 0.25)
	var q := Labirinto.ctr(atras.call(3))
	lobo.x = q.x
	lobo.z = q.y
	lobo.visivel = true
	lobo.re_trilha = true
	lobo.modo = "maze"
	lobo.lento = 0.45
	lobo.rosnar(1.3)
	# a caixinha do "LEVANTA!"
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.position = Vector2(-200, -40)
	box.custom_minimum_size = Vector2(400, 80)
	var t1 := Label.new()
	t1.text = "LEVANTA! Clique ou aperte E rápido!"
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.add_theme_font_size_override("font_size", 26)
	t1.add_theme_constant_override("outline_size", 6)
	t1.add_theme_color_override("font_outline_color", Color.BLACK)
	var barra := ProgressBar.new()
	barra.custom_minimum_size = Vector2(320, 16)
	barra.show_percentage = false
	barra.max_value = 7
	var cor := StyleBoxFlat.new()
	cor.bg_color = Color(0.95, 0.76, 0.18)
	barra.add_theme_stylebox_override("fill", cor)
	box.add_child(t1)
	box.add_child(barra)
	ui.add_child(box)
	_qte_n = 0
	_qte = true
	var bot_t := 0.0
	while _qte_n < 7 and not _over and r == _run:
		await get_tree().process_frame
		barra.value = _qte_n
		if Estado.has_meta("bot"):
			bot_t += get_process_delta_time()
			if bot_t > 0.2:
				bot_t = 0.0
				_bate()
	_qte = false
	box.queue_free()
	if _over or r != _run:
		return
	jog.altura_olhos = 1.62
	lobo.lento = 1.0
	jog.pode_mover = true
	jog.mult_vel = 0.6
	_depois(0.6, func(): jog.mult_vel = 1.0)
	pensar("Corre!", 1.2)
	if not _cerca_feita:
		_cerca.ativo = true   # a cerca só aceita o E depois de levantar

func _bate() -> void:
	_qte_n += 1
	Estado.tremor = 0.3
	Estado.tocar("pgw%d" % randi_range(0, 5), null, -10.0)

# ---------- 27ª leva: a cena do vô (sem controle) ----------
func _lanterna_piscando() -> void:
	if is_instance_valid(_lw):
		_lw.global_position = Vector3(lobo.x + 0.2, mundo.chao(lobo.x, lobo.z) + 2.6, lobo.z - 1.4)
	if is_instance_valid(_fundo):
		_fundo.global_position = Vector3(lobo.x, mundo.chao(lobo.x, lobo.z) + 1.2, lobo.z + 2.4)
	if _t < _prox:
		return
	if _lanterna_on:
		_lant(false)
		_prox = _t + randf_range(0.35, 0.9)
	else:
		_lant(true)
		_prox = _t + (randf_range(0.05, 0.1) if randf() < 0.35 else randf_range(0.18, 0.5))

func _lant(on: bool) -> void:
	_lanterna_on = on
	lobo.sombra(not on)
	if is_instance_valid(_lw):
		_lw.light_energy = 0.7 if on else 0.0
	_pisca = 0.12 if on else 0.0

func _cena_vo() -> void:
	var fx := jog.global_position.x
	jog.pode_mover = false
	jog.mult_vel = 1.0
	_hook = false
	lobo.modo = "manual"
	lobo.visivel = false   # ele some no milho por um instante
	# 28ª leva: ele ainda corre uns passos no pasto antes de tropeçar
	_mira = Vector3(fx + 0.2, 1.2, jog.global_position.z - 12)
	var z0 := jog.global_position.z
	await _anima(1.15, func(k):
		var x: float = fx + sin(k * 9) * 0.06
		var z: float = z0 - k * 4.2
		jog.global_position = Vector3(x, mundo.chao(x, z) + 0.02, z))
	Estado.tocar("impacto", null, -2.0)
	Estado.tremor = 0.9
	vermelho(0.18, 0.22)
	_mira = Vector3(jog.global_position.x, 0.0, jog.global_position.z - 3)
	z0 = jog.global_position.z
	await _anima(0.3, func(k):   # tropeça e cai de cara no chão
		jog.altura_olhos = lerpf(1.62, 0.3, k)
		jog.cam.rotation.z = k * 0.22
		var z: float = z0 - k * 1.2
		jog.global_position = Vector3(fx, mundo.chao(fx, z) + 0.02, z))
	pensar("AI...!", 1.2)
	# 69ª leva: a lanterna caiu junto e fica falhando: no escuro, só a silhueta preta e os olhos em brasa
	_lw = luz_temp(Vector3.ZERO, Color(0.75, 0.7, 0.8), 0.7, 6.0, 0.0)
	_fundo = luz_temp(Vector3.ZERO, Color(0.5, 0.55, 0.8), 0.35, 5.0, 0.0)
	_prox = _t + 0.5
	_pisca_vivo = true
	await esperar(0.5)
	_lant(false)
	pensar("A lanterna caiu... não apaga, não apaga...", 1.8)
	await esperar(0.4)
	var pz := jog.global_position.z
	# vira pra trás: o bicho passa a cerca e vem de quatro, rosnando
	lobo.por(fx + 0.6, 45.2, PI, "rasteja")
	lobo.sombra(not _lanterna_on)
	_mira = Vector3(fx + 0.4, 0.8, 44)
	_mira_vel = 5.0
	jog.cam.rotation.z = 0.1
	lobo.rosnar(1.2)
	Estado.tocar("coracao", null, -4.0)
	await lobo.ir(fx + 0.4, 43.0, 3.2, "rasteja")
	Estado.tocar("rasga_chiado", Vector3(fx, 0.5, 42.2), -8.0)
	_segue_lobo = true
	_mira_vel = 10.0
	# 29ª leva: passa o arame e dispara de quatro pra cima do Mateus
	lobo.rosnar(1.5)
	pensar("Não... não...!", 1.2)
	Estado.tocar("coracao", null, -2.0)
	await lobo.ir(fx + 0.2, pz + 3.0, 6.2, "crawl")
	Estado.tremor = 0.6
	fov_soco(0.22, 0.5)
	await lobo.ir(fx + 0.1, pz + 1.8, 4.8, "crawl")
	_segue_lobo = false
	# ele se ergue em cima do Mateus e levanta o braço pra dar a patada
	var cl := mundo.chao(lobo.x, lobo.z)
	_mira = Vector3(lobo.x, cl + 1.6, lobo.z)
	lobo.virar(fx, pz)
	lobo.pose = "rise"
	Estado.tocar("snarl%d" % randi_range(0, 2), Vector3(lobo.x, cl + 1.5, lobo.z), 0.0)
	await esperar(0.6)
	lobo.pose = "patada"
	_mira = Vector3(lobo.x, cl + 2.0, lobo.z)
	lobo.rugir(1.1)
	Estado.tremor = 0.7
	await esperar(0.7)
	pensar("Ele vai... ele vai me...", 1.6)
	lobo.rosnar(1.2)
	Estado.tocar("coracao", null, 0.0)
	Estado.tremor = 0.25
	await esperar(1.3)
	# olha pra frente: o vô com a espingarda já no ombro
	var vx := fx + 0.9
	var vz := pz - 5.5
	luz_temp(Vector3(vx + 0.3, mundo.chao(vx, vz) + 2.3, vz + 1.6), Color(1.0, 0.85, 0.65), 1.3, 6.0, 6.0)
	var vo := npc("vo")
	vo.por(vx, vz)
	vo.no.rotation.y = atan2(lobo.x - vx, lobo.z - vz)
	await _pose_atirando(vo)
	_mira = Vector3(vx, mundo.chao(vx, vz) + 1.4, vz)
	_mira_vel = 14.0
	pensar("VÔ: \"MATEUS! ABAIXA!\"", 2.2)
	await esperar(0.75)
	# o clarão do tiro mostra tudo
	_pisca_vivo = false
	_lant(true)
	lobo.sombra(false)
	for l in [_lw, _fundo]:
		if is_instance_valid(l):
			l.queue_free()
	Estado.tocar("tiro", Vector3(vx, 1.4, vz), 4.0)
	Estado.tremor = 1.4
	vermelho(0.1, 0.15)
	luz_temp(Vector3(vx, mundo.chao(vx, vz) + 1.4, vz + 0.8), Color(1.0, 0.85, 0.55), 6.0, 9.0, 0.09)
	_recuo(vo)
	lobo.rosnar(1.3)
	Estado.tocar("snarl%d" % randi_range(0, 2), Vector3(lobo.x, 1.5, lobo.z), 2.0, 1.3)
	await esperar(0.25)
	_mira = Vector3(lobo.x, mundo.chao(lobo.x, lobo.z) + 0.7, lobo.z)   # vira e vê o bicho fugindo
	lobo.pose = "crawl"
	lobo.modo = "flee"
	await esperar(1.0)
	_tira_arma(vo)
	vo.tocar("Parado")
	vo.olhar(jog.global_position)
	_mira = Vector3(0, 1.2, 4)
	_mira_vel = 4.0
	await _anima(0.7, func(k):   # levanta
		jog.altura_olhos = lerpf(0.3, 1.62, k)
		jog.cam.rotation.z = 0.1 * (1.0 - k))
	jog.cam.rotation.z = 0.0
	_mira = null
	_mira_vel = 8.0
	jog.pode_mover = true
	feito("CORRA! Fuja pelo labirinto de milho até a cerca")
	vo.olhar(jog.global_position)
	vo.tocar("Falando")

# ---------- o vô mirando (poseAtirando do navegador, simplificada) ----------
## Põe a espingarda no ombro direito e dobra os braços na direção do cano
func _pose_atirando(vo: NPC) -> void:
	vo.tocar("Parado", 0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	if vo.anim:
		vo.anim.pause()
	var sk := vo.no.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk:
		var base := vo.no.global_transform.basis
		# direções no espaço do modelo (+z = pra frente, -x = lado direito dele)
		for par in [["mixamorig_RightArm", "mixamorig_RightForeArm", Vector3(0.15, -0.55, 0.8)],
				["mixamorig_RightForeArm", "mixamorig_RightHand", Vector3(0.55, 0.25, 0.8)],
				["mixamorig_LeftArm", "mixamorig_LeftForeArm", Vector3(-0.35, -0.35, 0.9)],
				["mixamorig_LeftForeArm", "mixamorig_LeftHand", Vector3(-0.3, 0.12, 1.0)]]:
			var i := sk.find_bone(par[0])
			var c := sk.find_bone(par[1])
			if i < 0 or c < 0:
				continue
			# gira o osso pra que ele (do ombro até o filho) aponte pra direção pedida
			var alvo: Vector3 = (sk.global_transform.basis.inverse() * (base * (par[2] as Vector3))).normalized()
			var g := sk.get_bone_global_pose(i)
			var atual := (sk.get_bone_global_pose(c).origin - g.origin).normalized()
			g.basis = Basis(Quaternion(atual, alvo)) * g.basis
			sk.set_bone_global_pose(i, g)
	_arma = mundo.criar("espingarda_vo", Vector3.ZERO) as Node3D
	mundo.remove_child(_arma)
	vo.no.add_child(_arma)
	_arma.transform = Transform3D(Basis.from_euler(Vector3(0.04, 0.05, 0)), Vector3(-0.11, 1.37, 0.15))

## O tranco do tiro
func _recuo(vo: NPC) -> void:
	if not is_instance_valid(_arma):
		return
	var tw := create_tween()
	tw.tween_property(_arma, "rotation:x", -0.25, 0.05)
	tw.tween_property(_arma, "rotation:x", 0.04, 0.3)
	var tw2 := create_tween()
	tw2.tween_property(vo.no, "position", vo.no.position - vo.no.global_transform.basis.z * 0.08, 0.05)
	tw2.tween_property(vo.no, "position", vo.no.position, 0.3)

func _tira_arma(vo: NPC) -> void:
	if is_instance_valid(_arma):
		_arma.queue_free()
	_arma = null
	if vo.anim:
		vo.anim.play()

# ---------- robô de teste: corre seguindo o rastro ----------
func _bot(dt: float) -> void:
	if not _hook or not jog.pode_mover or _pontos.is_empty():
		return
	var p := _pp()
	var alvo: Vector2 = _pontos[0]
	if p.distance_to(alvo) < 0.3 and _pontos.size() > 1:
		alvo = _pontos[1]
	var v := 6.2 * jog.mult_vel
	var d := alvo - p
	if d.length() < 0.05:
		return
	var np := p + d.normalized() * minf(d.length(), v * dt)
	jog.global_position = Vector3(np.x, mundo.chao(np.x, np.y) + 0.05, np.y)
	jog.rotation.y = atan2(-d.x, -d.y)
