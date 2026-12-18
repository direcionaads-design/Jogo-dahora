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
