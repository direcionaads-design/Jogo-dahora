extends Node
class_name Fase
## Base de todas as fases. Traz os mesmos ajudantes do jogo do navegador, com os mesmos nomes
## sempre que dá, pra facilitar copiar as cenas de referencia/index.html:
##
##   navegador                          aqui
##   await say('Vó', '...')             await ui.falar("Vó", "...")
##   await thinkW('...', 3)             await pensar_w("...", 3)
##   await conversa([...])              await conversa([...])
##   const o = obj('...'); done(o)      obj("..."); feito("...")
##   await act('Pegar', x, z, {r: 2})   await act("Pegar", x, z, 2.0)
##   put(x, z, lx, lz)                  put(x, z, lx, lz)
##   place(N.vo, x, z, lx, lz)          npc("vo").por(x, z, Vector2(lx, lz))
##   walk(N.vo, [[x, z], ...], 1.2)     npc("vo").caminho([Vector2(x, z), ...], 1.2)
##   await fade(1, 0.9)                 await ui.fade(1, 0.9)
##   await card('Sexta', 'Fazenda', 3)  await ui.card("Sexta", "Fazenda", 3)
##   await wait(2)                      await esperar(2)
##   G.limite = LIMITES.fazenda         limite = LIMITES_FAZENDA

signal terminou   # a fase acabou (main.gd passa pra próxima)

var main: Node3D
var mundo: Mundo
var ui: Interface
var jog: Jogador

## Modelo de cada personagem (as chaves são os nomes curtos do navegador: N.vo, N.vovo...)
const MODELOS := {
	"vo": "vo_monteiro_hd", "vovo": "vo_graca_hd", "mae": "mae_hd", "pai": "pai_hd",
	"ana": "ana_hd", "lucas": "lucas_hd", "antonio": "antonio_hd", "roberto": "roberto_hd",
	"osmair": "osmair_hd", "juliano": "juliano", "billy": "billy", "lobo": "lobisomem_hd",
}
var _npcs := {}

# ---------- limites invisíveis (G.limite / LIMITES do navegador) ----------
static func LIMITE_FAZENDA(x: float, z: float) -> bool:   # terreiro, curral, paiol, galinheiro, fundos
	return x > -40 and x < 46 and z > -36 and z < 41
static func LIMITE_VENDINHA(x: float, z: float) -> bool:  # da fazenda até a vendinha, pela estrada
	return x > -16 and x < 42 and z > 18 and z < 70 and not (z > 42.5 and x < 10.5)
static func LIMITE_LEITE(x: float, z: float) -> bool:     # até o seu Antônio e a casa do Osmair
	return x > -42 and x < 44 and z > -124 and z < 14

var desvio := ""               # "final": a fase acabou num final (para tudo); "fRuim" etc.: outro caminho
var limite: Callable            # vazio = sem limite
var limite_msg := ""            # frase própria (senão: "Num dá pra ir pra lá agora. Tenho que ...")
var _ultimo_ok := Vector3.ZERO
var _limite_t := 0.0

func iniciar(m: Node3D) -> void:
	main = m
	mundo = m.mundo
	ui = m.ui
	jog = m.jogador

## Cada fase escreve a sua aqui (com await)
func rodar() -> void:
	pass

func _physics_process(dt: float) -> void:
	_limite_t = max(0.0, _limite_t - dt)
	if jog == null or not limite.is_valid():
		return
	var p := jog.global_position
	if limite.call(p.x, p.z):
		_ultimo_ok = p
	else:
		jog.global_position = _ultimo_ok
		jog.velocity = Vector3.ZERO
		if _limite_t <= 0.0:
			_limite_t = 3.5
			var msg := limite_msg
			if msg == "":
				var falta := ""
				for o in Estado.objetivos:
					if not o.feito:
						falta = o.txt
						break
				if falta != "":
					falta = falta.get_slice("(", 0).strip_edges()
					falta = falta.substr(0, 1).to_lower() + falta.substr(1)
				msg = "Num dá pra ir pra lá agora." + (" Tenho que " + falta + "." if falta != "" else "")
			ui.pensar(msg, 2.6)

# ---------- personagens ----------
## Pega (ou cria, escondido) o personagem: npc("vo"), npc("vovo"), npc("billy")...
func npc(nome: String) -> NPC:
	if not _npcs.has(nome):
		var n := mundo.criar(MODELOS.get(nome, nome), Vector3(0, -50, 0)) as Node3D
		n.visible = false
		_npcs[nome] = NPC.new(n, mundo)
		_npcs[nome].tocar("Parado_loop")
	return _npcs[nome]

func esconder(nomes: Array) -> void:
	for n in nomes:
		if _npcs.has(n):
			_npcs[n].no.visible = false

## Deixa o personagem todo preto (o vulto do Osmair) ou volta ao normal
func vulto(p: NPC, preto: bool) -> void:
	var mat: StandardMaterial3D = null
	if preto:
		mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.02, 0.02, 0.025)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mi: MeshInstance3D in p.no.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = mat

# ---------- finais ----------
## Os créditos de um final (creditos() do navegador): guarda o final visto e para as fases.
## Ex.: await creditos("Final 3 de 8: ficar em casa", "Existem outros finais...")
func creditos(final: String, dica: String) -> void:
	var m := RegEx.create_from_string("Final (\\d)").search(final)
	if m:
		var n := int(m.get_string(1))
		if not Estado.finais_vistos.has(n):
			Estado.finais_vistos.append(n)
		Estado.salvar()
	jog.pode_mover = false
	await ui.card("QUARESMA", final, 4.5)
	await ui.card("Obrigado por jogar", "%s  ·  Finais: %d/8  ·  Segredos: %d/6" % [dica, Estado.finais_vistos.size(), Estado.segredos.size()], 5.5)
	desvio = "final"

# ---------- falas ----------
func pensar_w(t: String, d := 3.0) -> void:
	await ui.pensar(t, d)

## Pensamento sem esperar (o think() do navegador)
func pensar(t: String, d := 3.0) -> void:
	ui.pensar(t, d)

## Escolha de fala com resposta: [["Pergunta", [["Quem", "Fala"], ...]], ...]
## Quem = "..." vira pensamento. Devolve o índice escolhido.
func conversa(ops: Array) -> int:
	var c: int = await ui.escolher(ops.map(func(o): return o[0]))
	for par in ops[c][1]:
		if par[0] == "...":
			await pensar_w(par[1], 2.4)
		else:
			await ui.falar(par[0], par[1])
	return c

# ---------- tarefas ----------
func obj(t: String) -> void:
	Estado.add_objetivo(t)

func feito(t: String) -> void:
	Estado.concluir(t)

# ---------- interação ----------
## Espera o jogador usar um ponto (o act() do navegador). y < 0: 1 m acima do chão.
func act(txt: String, x: float, z: float, r := 1.7, y := -1.0, rad := 0.4, segurar := 0.0) -> void:
	var it := opcao(txt, x, z, Callable(), r, y, rad, segurar)
	it.uma_vez = true
	await it.usado
	it.queue_free()

## Ponto de interação que fica (o opt() do navegador). Devolve o nó, pra tirar depois com queue_free().
func opcao(txt: String, x: float, z: float, acao: Callable, r := 1.7, y := -1.0, rad := 0.4, segurar := 0.0) -> Interagivel:
	var yy := y if y >= 0.0 else mundo.chao(x, z) + 1.0
	var it := Interagivel.criar(mundo, Vector3(x, yy, z), txt, acao, r, segurar)
	it.raio = rad
	return it

# ---------- jogador ----------
## Teletransporta o Mateus pra (x, z) olhando pra (lx, lz)
func put(x: float, z: float, lx: float, lz: float) -> void:
	jog.velocity = Vector3.ZERO
	jog.global_position = Vector3(x, mundo.chao(x, z) + 0.05, z)
	jog.rotation.y = atan2(-(lx - x), -(lz - z))
	jog.cam.rotation.x = 0.0
	_ultimo_ok = jog.global_position

func olhar(x: float, y: float, z: float, tempo := 0.6) -> void:
	jog.olhar_para(Vector3(x, y, z), tempo)
	await get_tree().create_timer(tempo).timeout

## Espera até a condição ser verdadeira (o until() do navegador)
func ate(cond: Callable) -> void:
	while not cond.call():
		await get_tree().process_frame

var _apertou := false

func _input(ev: InputEvent) -> void:
	if ev.is_action_pressed("usar"):
		_apertou = true

## Espera o jogador apertar E / clicar (minigames simples, comer...)
func apertar() -> void:
	_apertou = false
	await ate(func(): return _apertou)

func esperar(t: float) -> void:
	await get_tree().create_timer(t).timeout

func dist(x: float, z: float) -> float:
	return Vector2(jog.global_position.x - x, jog.global_position.z - z).length()

## Dentro de alguma casa? (isIndoor do navegador)
static func dentro(x: float, z: float) -> bool:
	return (x > -6.4 and x < 6.4 and z > -6.5 and z < 4) or (x > 24 and x < 37 and z > 56 and z < 64) \
		or (x > -31.5 and x < -23.5 and z > -112 and z < -104) or (x > 26 and x < 34 and z > -99 and z < -91) \
		or (x > -54.5 and x < -45.5 and z > -144.5 and z < -137.5)

# ---------- luzes de dentro (lights() do navegador) ----------
const LUZES := {
	"venda": [Vector3(30.5, 2.5, 60.0), Color(1.0, 0.85, 0.6), 9.0],
	"cozinha": [Vector3(-3.6, 2.3, -3.4), Color(1.0, 0.72, 0.36), 6.0],
	"sala": [Vector3(2.4, 2.3, 1.8), Color(1.0, 0.72, 0.36), 6.0],
	"quarto": [Vector3(4.0, 2.3, -3.2), Color(1.0, 0.72, 0.36), 5.0],
	"varanda": [Vector3(0.0, 2.4, 5.6), Color(1.0, 0.75, 0.42), 6.0],
	"fogao": [Vector3(-5.3, 0.9, -5.3), Color(1.0, 0.45, 0.15), 3.5],
	# a festa da capela (fase 4)
	"fogueira": [Vector3(0.0, 1.3, 154.0), Color(1.0, 0.5, 0.2), 16.0],
	"barraca1": [Vector3(-4.0, 1.9, 148.0), Color(1.0, 0.8, 0.45), 7.0],
	"barraca2": [Vector3(5.0, 1.9, 148.0), Color(1.0, 0.8, 0.45), 7.0],
	"capela": [Vector3(-9.0, 3.0, 158.5), Color(1.0, 0.85, 0.6), 6.0],
	# a fuga do milharal (fase 6): a casa acesa lá no fundo, o luar na cerca, o lampião e o poste
	"casaForte": [Vector3(0.5, 2.4, 8.4), Color(1.0, 0.75, 0.42), 11.0],
	"luaCerca": [Vector3(-2.6, 3.0, 43.5), Color(0.62, 0.7, 0.95), 9.0],
	"lampiao": [Vector3(-2.6, 1.3, 42.5), Color(1.0, 0.68, 0.3), 6.0],
	"poste": [Vector3(1.5, 6.0, 14.2), Color(1.0, 0.85, 0.55), 16.0],
}
var _luzes: Array[OmniLight3D] = []

func luzes(nomes: Array) -> void:
	for l in _luzes:
		l.queue_free()
	_luzes.clear()
	for n in nomes:
		var d: Array = LUZES[n]
		var l := OmniLight3D.new()
		l.light_color = d[1]
		l.omni_range = d[2]
		l.light_energy = 1.4
		l.shadow_enabled = false
		mundo.add_child(l)
		l.global_position = d[0]
		_luzes.append(l)

# ---------- sons ----------
var _radio: Node
## Radinho tocando baixinho num lugar (A.radioOn do navegador)
func radio(nome: String, pos: Vector3, vol_db := -14.0) -> void:
	radio_off()
	_radio = Estado.tocar(nome, pos, vol_db)

func radio_off() -> void:
	if is_instance_valid(_radio):
		_radio.queue_free()
	_radio = null

# ---------- modelos que já vêm no mapa ----------
## Acha um modelo que já veio no mapa (instancias.json) pela chave. n = qual deles (0 = o primeiro).
func instancia(k: String, n := 0) -> Node3D:
	for no in mundo.instancias:
		if no.get_meta("k", "") == k:
			if n == 0:
				return no
			n -= 1
	return null

## Todos os modelos do mapa com essa chave (ex.: as galinhas)
func instancias(k: String) -> Array:
	return mundo.instancias.filter(func(no): return no.get_meta("k", "") == k)

## Uma peça dentro do modelo (ex.: peca(poco, "Balde_poco"))
func peca(raiz: Node, nome: String) -> Node3D:
	return raiz.find_child(nome, true, false) as Node3D

# ---------- ajudantes pra montar coisas em código ----------
## Material simples de uma cor (rough = aspereza, metal = metálico)
func _mat(cor: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rough
	m.metallic = metal
	return m

## Texto centralizado na tela (minigames). y = altura na tela, de 0 (topo) a 1 (embaixo).
func _texto(pai: Control, txt: String, y: float, tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_right = 1.0
	l.anchor_top = y
	l.anchor_bottom = y
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	pai.add_child(l)
	return l

# ---------- o Billy ----------
## "Fazer carinho no Billy" (carinhoBilly do navegador). Devolve o ponto, pra tirar depois com queue_free().
func carinho_billy(billy: NPC) -> Interagivel:
	var acao := func(_j):
		Estado.tocar("latido_amigo", billy.no.global_position, -6.0)
		pensar(["O Billy abana o rabo todo.", "Bom garoto, Billy!", "Ele lambe sua mão."][randi() % 3], 2.2)
	var it := opcao("Fazer carinho no Billy", billy.no.global_position.x, billy.no.global_position.z, acao, 1.8, -1.0, 0.5)
	it.global_position = billy.no.global_position + Vector3(0, 0.4, 0)
	return it

# ---------- comer sentado ----------
## O comer() do navegador: senta, olha pro prato e cada clique ou E é uma mordida.
## cafe = true: entre as mordidas, um gole de café.
func comer(cadeira: Vector2, alvo: Vector2, n: int, cafe := false) -> void:
	jog.pode_mover = false
	put(cadeira.x, cadeira.y, alvo.x, alvo.y)
	jog.altura_olhos = 1.15   # sentado
	await olhar(alvo.x, 0.8, alvo.y, 0.5)
	for i in n:
		ui.dica("[E] ou clique: dar uma mordida (%d/%d)" % [i + 1, n])
		await apertar()
		Estado.tocar("comer", null, -4.0)
		await esperar(0.9)
		if cafe and i % 2 == 1:
			Estado.tocar("beber_cafe", null, -6.0)
			await esperar(0.8)
	ui.dica("")
	jog.altura_olhos = 1.62
	jog.pode_mover = true

# ---------- tela piscando (o piscar() do navegador) ----------
func piscar(ao_apagar: Callable = Callable()) -> void:
	await ui.fade(1, 0.05)
	await esperar(0.13)
	if ao_apagar.is_valid():
		ao_apagar.call()
	await ui.fade(0, 0.15)

# ---------- o vulto na mata (vultoMata / vultoAndando do navegador) ----------
## O Osmair todo de preto, parado ou andando lá longe entre as árvores.
## Se o Mateus olhar direto pra ele um tempinho, a tela pisca e ele some ("Deve ser impressão minha").
## cone = o quanto precisa mirar (rad); perto = chegou mais perto que isso, some sem ninguém ver.
var _vm := {}

func vulto_mata(x: float, z: float, alvo = null, cone := 0.0, perto := 14.0, t_ver := 0.22) -> void:
	var os := npc("osmair")
	os.por(x, z, alvo)
	vulto(os, true)
	os.tocar("Parado_loop")
	_vm = {"n": os, "cone": cone, "perto": perto, "t_ver": t_ver, "t": 0.0, "rota": [], "i": 1, "vel": 0.85}

## Um vulto que anda por uma rota (vai e volta)
func vulto_andando(rota: Array, vel := 0.85, cone := 0.0, perto := 14.0, t_ver := 0.22) -> void:
	vulto_mata(rota[0].x, rota[0].y, rota[1], cone, perto, t_ver)
	_vm.rota = rota
	_vm.vel = vel
	_vm.n.tocar("Andando_loop")

func vulto_some() -> void:
	if _vm.is_empty():
		return
	var os: NPC = _vm.n
	_vm = {}
	os.no.visible = false
	vulto(os, false)

func _process(dt: float) -> void:
	_vulto_tick(dt)

## (se uma fase tiver o próprio _process, chame _vulto_tick(dt) lá dentro)
func _vulto_tick(dt: float) -> void:
	if _vm.is_empty() or jog == null:
		return
	var os: NPC = _vm.n
	var p := os.no.global_position
	var rota: Array = _vm.rota
	if not rota.is_empty():   # anda até o próximo ponto; no fim da rota, volta
		var alvo: Vector2 = rota[_vm.i]
		var d2 := alvo - Vector2(p.x, p.z)
		if d2.length() < 0.1:
			_vm.i += 1
			if _vm.i >= rota.size():
				rota.reverse()
				_vm.i = 1
		else:
			var passo: Vector2 = d2.normalized() * min(d2.length(), _vm.vel * dt)
			os.no.global_position = Vector3(p.x + passo.x, mundo.chao(p.x + passo.x, p.z + passo.y), p.z + passo.y)
			os.no.rotation.y = atan2(d2.x, d2.y)
	var olho := jog.cam.global_position
	var alvo3 := p + Vector3(0, 1.4, 0)
	var d := Vector2(alvo3.x - olho.x, alvo3.z - olho.z).length()
	var frente := -jog.cam.global_transform.basis.z
	var ang := frente.angle_to((alvo3 - olho).normalized())
	var lim: float = max(_vm.cone if _vm.cone > 0 else 0.045, atan2(0.7, d))
	# regras extras (vulto na janela): "sai" = o Mateus entrou no cômodo, ele some sem ninguém ver;
	# "ve" = só conta se dá pra ver ele de onde o Mateus está (pela porta, pela janela)
	if _vm.has("sai") and _vm.sai.call():
		vulto_some()
		return
	var da_ver: bool = not _vm.has("ve") or _vm.ve.call()
	if d < 95.0 and ang < lim and not ui._caixa.visible and da_ver:
		_vm.t += dt
	else:
		_vm.t = max(0.0, _vm.t - dt)
	if d < _vm.perto:
		vulto_some()
	elif _vm.t > _vm.t_ver:   # viu: a tela pisca e ele some; o Mateus acha que foi impressão
		var n := os
		_vm = {}
		piscar(func():
			n.no.visible = false
			vulto(n, false))
		get_tree().create_timer(0.65).timeout.connect(func(): pensar("O que foi isso?... Deve ser impressão minha.", 3.2))

# ---------- pegadas do lobisomem ----------
## A foto da pegada (assets/img/pegada_e.png e pegada_d.png, com fundo transparente) deitada no chão.
## a = direção em que o bicho andava (0 = +z), s = tamanho. Devolve o nó.
func pegada(pai: Node3D, x: float, z: float, a: float, s := 1.0, direito := false) -> Node3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.44, 0.88) * s
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/img/pegada_%s.png" % ("d" if direito else "e"))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	mi.global_position = Vector3(x, mundo.chao(x, z) + 0.03, z)
	mi.rotation.y = atan2(-sin(a), -cos(a))   # os dedos (alto da imagem) pra frente
	return mi

## Um rastro de passos (o rastroPes do navegador): esquerdo, direito, esquerdo... andando na direção a
func rastro_pes(pai: Node3D, x0: float, z0: float, a: float, n: int, s := 1.0) -> void:
	var fx := sin(a)
	var fz := cos(a)
	for k in n:
		var lado := -1.0 if k % 2 else 1.0
		var d := k * 0.62 * s
		var l := lado * 0.19 * s
		pegada(pai, x0 + fx * d + fz * l, z0 + fz * d - fx * l, a + lado * 0.06, s * 0.95, k % 2 == 1)


# ---------- sustos (POST.red, G.fovPunch, P.look com hold, G.flicker) ----------
## Tela vermelha por um instante (o POST.red do navegador)
func vermelho(v: float, t := 0.25) -> void:
	Estado.tinta_vermelha = v
	get_tree().create_timer(t).timeout.connect(func(): Estado.tinta_vermelha = 0.0)

## A vista "fecha" no que o Mateus olha (G.fovPunch): amt 0,3 = 30% de zoom
func fov_soco(amt: float, d: float) -> void:
	var tw := create_tween()
	tw.tween_property(jog.cam, "fov", 70.0 * (1.0 - amt), d * 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(d * 0.3)
	tw.tween_property(jog.cam, "fov", 70.0, d * 0.5).set_trans(Tween.TRANS_SINE)

## Vira a cabeça aos poucos pra um ponto (chame todo quadro: o "P.look com hold")
func seguir_olhar(p: Vector3, dt: float, rapidez := 8.0) -> void:
	var d := p - jog.cam.global_position
	var yaw := atan2(-d.x, -d.z)
	var pitch := atan2(d.y, Vector2(d.x, d.z).length())
	var k := minf(1.0, dt * rapidez)
	jog.rotation.y = lerp_angle(jog.rotation.y, yaw, k)
	jog.cam.rotation.x = lerpf(jog.cam.rotation.x, pitch, k)

## Uma luz que aparece e some sozinha (as luzes de LIT.unshift do navegador)
func luz_temp(pos: Vector3, cor: Color, energia: float, alcance: float, tempo: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.light_energy = energia
	l.omni_range = alcance
	mundo.add_child(l)
	l.global_position = pos
	if tempo > 0:
		get_tree().create_timer(tempo).timeout.connect(func(): if is_instance_valid(l): l.queue_free())
	return l

# ---------- o vô mirando (poseAtirando do navegador, simplificada) ----------
var _arma: Node3D
## Põe a espingarda no ombro direito e dobra os braços na direção do cano
func pose_atirando(vo: NPC) -> void:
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
func recuo(vo: NPC) -> void:
	if not is_instance_valid(_arma):
		return
	var tw := create_tween()
	tw.tween_property(_arma, "rotation:x", -0.25, 0.05)
	tw.tween_property(_arma, "rotation:x", 0.04, 0.3)
	var tw2 := create_tween()
	tw2.tween_property(vo.no, "position", vo.no.position - vo.no.global_transform.basis.z * 0.08, 0.05)
	tw2.tween_property(vo.no, "position", vo.no.position, 0.3)

func tira_arma(vo: NPC) -> void:
	if is_instance_valid(_arma):
		_arma.queue_free()
	_arma = null
	if vo.anim:
		vo.anim.play()


## Ao sair da fase, tira os personagens que ela criou (cada fase cria os seus)
func _exit_tree() -> void:
	for k in _npcs:
		if is_instance_valid(_npcs[k].no):
			_npcs[k].no.queue_free()
	for l in _luzes:
		if is_instance_valid(l):
			l.queue_free()
	if is_instance_valid(_arma):
		_arma.queue_free()
