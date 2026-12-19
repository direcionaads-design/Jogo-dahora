extends Fase
## FASE 5: o milharal (sábado, 23h40). Portada de f5() de referencia/index.html.
##
## O Mateus espera o Lucas na beira do milharal → barulho, o rugido e o grito do Lucas (só se ouve)
## → entra pela trilha de milho pisado (as pistas: folhas amassadas, pegadas, baba)
## → acha o Lucas caído; a lanterna falha... e quando volta, tem uma coisa em cima dele
## → o bicho levanta, ruge e dá o bote (erra por pouco). A fase 6 (a fuga) começa daí.
##
## Simplificações: sem os grilos/vento/galhos feitos no código do navegador (usamos passos no mato
## no lugar dos galhos quebrando) e sem a animação das mãos batendo na lanterna.

var lobo: Lobo
var _mira = null          # Vector3: a cabeça fica presa olhando pra lá (P.look com hold)
var _pisca := 0.0         # G.flicker: a lanterna falhando
var _lanterna_on := true
var _pistas: Array[Node] = []
var _enfeites: Array[Node] = []

func _process(dt: float) -> void:
	if _mira != null:
		seguir_olhar(_mira, dt, 7.0)
	# lanterna falhando
	_pisca = maxf(0.0, _pisca - dt * 0.35)
	if _lanterna_on:
		jog.lanterna.visible = true
		jog.lanterna.light_energy = 2.2 * (0.1 if randf() < _pisca * 0.45 else 1.0)
	else:
		jog.lanterna.visible = false

func rodar() -> void:
	Labirinto.gerar()
	main.hora("madrugada")
	await ui.card("Sábado, 23h40", "", 1.8)
	var lucas := npc("lucas")
	put(13.4, 72.5, 5, 73)
	_lanterna_on = true
	# pistas ao longo da trilha de milho pisado do labirinto
	var pp := [Labirinto.trilha_em(0.1), Labirinto.trilha_em(0.36), Labirinto.trilha_em(0.6), Labirinto.trilha_em(0.83)]
	_folhas(pp[1])
	var p2: Vector2 = pp[2]
	var p1: Vector2 = pp[1]
	var a := atan2(p2.x - p1.x, p2.y - p1.y)
	var pes := Node3D.new()
	mundo.add_child(pes)
	_enfeites.append(pes)
	rastro_pes(pes, p2.x - sin(a) * 1.2, p2.y - cos(a) * 1.2, a, 5, 1.6)
	_saliva(pp[3])
	# o Lucas caído (sem sangue) e o bicho debruçado em cima dele, escondido até a lanterna voltar
	lucas.por(-9.0, 78.2)
	lucas.no.rotation.y = 1.2
	lucas.tocar("Desmaiado")
	lobo = Lobo.criar(self, mundo, jog)
	lobo.por(-10.1, 78.45, PI / 2, "sniff")
	lobo.visivel = false
	await ui.fade(0, 1)
	pensar("(Lanterna do celular ligada)", 2.5)
	obj("Esperar o Lucas")
	await esperar(3)
	pensar("Anda logo, Lucas...", 2.5)
	await esperar(5)
	Estado.tocar("pgw%d" % randi_range(0, 5), Vector3(2, 1, 82), -4.0)   # (galho quebrando no milharal)
	await esperar(2)
	Estado.musica("mus_tensao", -12.0)
	await pensar_w("Que cheiro é esse? Parece... carniça.", 3.4)
	Estado.tocar("pgw%d" % randi_range(0, 5), Vector3(9, 1, 62), -5.0)
	await esperar(1.5)
	await ui.falar("Mateus", "Lucas? Cê tá aí?")
	await esperar(2.2)
	# o ataque ao Lucas: só se ouve
	Estado.tocar("rugido0", Vector3(-8, 1.5, 80), 3.0)
	await esperar(0.55)
	Estado.tocar("grito", Vector3(-8, 1.5, 79), 2.0)
	Estado.tremor = 0.4
	await esperar(1.2)
	Estado.tocar("impacto", Vector3(-8, 0.5, 79), -2.0)
	Estado.tocar("rosnado1", Vector3(-9, 1, 80), -3.0)
	await esperar(1.6)
	Estado.musica("")
	await ui.falar("Mateus", "LUCAS!")
	feito("Esperar o Lucas")

	obj("Entrar no milharal pela trilha de milho pisado")
	_pista("Olhar as folhas amassadas", pp[1], "Tudo amassado, como se alguma coisa grande tivesse passado arrastando.")
	_pista("Olhar as marcas no chão", pp[2], "Marcas de pata. Iguais às da cerca do vô.")
	_pista("Olhar a mancha escura", pp[3], "Uma baba escura, grossa... ainda molhada.", true)
	var mp := Labirinto.mpath()
	var m1: Vector2 = mp[1]
	await ate(func(): return Labirinto.cel(jog.global_position.x, jog.global_position.z) >= 0 or dist(m1.x, m1.y) < 2)
	feito("Entrar no milharal pela trilha de milho pisado")
	pensar("Tem um rastro de milho pisado. Vou seguir.", 3)
	obj("Seguir o rastro até o Lucas")
	await ate(func(): return dist(-9, 78.2) < 4.0)
	for it in _pistas:
		if is_instance_valid(it):
			it.queue_free()
	_pistas.clear()
	feito("Seguir o rastro até o Lucas")

	# a lanterna falha bem na hora... e quando volta, ilumina o bicho em cima do Lucas
	jog.pode_mover = false
	jog.velocity = Vector3.ZERO
	lobo.rosnar(0.3)
	_pisca = 0.8
	await esperar(0.8)
	_lanterna_on = false
	Estado.tocar("chave", null, -10.0)
	await esperar(0.4)
	lobo.rosnar(0.35)
	await ui.falar("Mateus", "Porcaria, logo agora?")
	for k in 2:   # o Mateus bate na lanterna
		Estado.tocar("bater", null, -10.0)
		Estado.tremor = 0.25
		await esperar(0.45)
	_pisca = 0.35
	_lanterna_on = true
	await esperar(0.15)
	_lanterna_on = false
	await esperar(0.35)
	Estado.tocar("bater", null, -8.0)
	Estado.tremor = 0.3
	await esperar(0.25)
	lobo.visivel = true
	lobo.pose = "sniff"
	_lanterna_on = true
	_pisca = 0.15
	await olhar(lobo.x, mundo.chao(lobo.x, lobo.z) + 0.75, lobo.z, 0.2)
	Estado.tocar("js_novo", null, -4.0)
	Estado.tremor = 0.6
	vermelho(0.12, 0.5)
	await esperar(0.5)
	pensar("Tem uma coisa em cima do Lucas!", 1.6)
	# ele te vê: levanta de cima do Lucas, fica de pé (bem mais alto que o Mateus) e ruge
	var px := jog.global_position.x
	var pz := jog.global_position.z
	lobo.virar(px, pz)
	var chao_l := mundo.chao(lobo.x, lobo.z)
	await olhar(lobo.x, chao_l + 0.8, lobo.z, 0.35)
	lobo.pose = "rise"
	lobo.rosnar(1.1)
	fov_soco(0.3, 1.4)
	await olhar(lobo.x, chao_l + 2.15, lobo.z, 0.6)
	lobo.pose = "roar"
	Estado.tocar("impacto", null, -3.0)
	lobo.rugir(1.3)
	Estado.tremor = 0.7
	vermelho(0.12, 0.45)
	pensar("Ele me viu.", 1.1)
	await esperar(0.9)
	# o bote: ele tenta te atacar e erra por pouco
	var f := Vector2(px - lobo.x, pz - lobo.z)
	var d := f.length()
	f /= d
	lobo.rosnar(1.4)
	_mira = null
	await lobo.ir(px - f.x * 1.1, pz - f.y * 1.1, 11, "lunge")
	Estado.tremor = 1.3
	vermelho(0.25, 0.25)
	Estado.tocar("impacto", null, 0.0)
	var tw := create_tween()   # o Mateus se abaixa (P.duckT) e é jogado pra trás
	tw.tween_property(jog, "altura_olhos", 1.15, 0.12)
	tw.parallel().tween_property(jog, "global_position", jog.global_position + Vector3(f.x, 0, f.y) * 0.9, 0.18)
	await esperar(0.25)
	await lobo.ir(lobo.x - f.x * 2.8, lobo.z - f.y * 2.8, 6, "crawl")
	lobo.virar(jog.global_position.x, jog.global_position.z)
	lobo.pose = "crawl"
	create_tween().tween_property(jog, "altura_olhos", 1.62, 0.3)
	# a fase 6 começa daqui, com o bicho onde ele está
	Estado.set_meta("cont5", Vector2(lobo.x, lobo.z))
	for n in _enfeites:
		if is_instance_valid(n):
			n.queue_free()

## Uma pista na trilha: olhar = um pensamento (pista() do navegador)
func _pista(txt: String, p: Vector2, pens: String, coracao := false) -> void:
	var it := opcao(txt, p.x, p.y, func(_j):
		if coracao:
			Estado.tocar("coracao", null, -6.0)
		pensar(pens, 3.2), 2.4, mundo.chao(p.x, p.y) + 0.15, 0.6)
	_pistas.append(it)

## Folhas de milho amassadas no chão (W.it.folhas)
func _folhas(p: Vector2) -> void:
	var raiz := Node3D.new()
	mundo.add_child(raiz)
	_enfeites.append(raiz)
	var y := mundo.chao(p.x, p.y) + 0.05
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 14:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(rng.randf_range(0.08, 0.14), rng.randf_range(0.5, 0.9))
		m.mesh = q
		m.material_override = _mat(Color(0.42, 0.45, 0.22).lerp(Color(0.5, 0.4, 0.22), rng.randf()), 0.95)
		(m.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		raiz.add_child(m)
		m.position = Vector3(p.x + rng.randf_range(-0.7, 0.7), y + i * 0.002, p.y + rng.randf_range(-0.7, 0.7))
		m.rotation = Vector3(-PI / 2 + rng.randf_range(-0.15, 0.15), rng.randf() * TAU, 0)

## A baba escura, grossa e molhada (W.it.saliva)
func _saliva(p: Vector2) -> void:
	var raiz := Node3D.new()
	mundo.add_child(raiz)
	_enfeites.append(raiz)
	var y := mundo.chao(p.x, p.y) + 0.04
	for i in 5:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		var r := 0.22 - i * 0.03
		c.top_radius = r
		c.bottom_radius = r
		c.height = 0.01
		m.mesh = c
		m.material_override = _mat(Color(0.08, 0.06, 0.04), 0.12, 0.1)
		raiz.add_child(m)
		m.position = Vector3(p.x + [0.0, 0.18, -0.15, 0.25, -0.05][i], y + i * 0.003, p.y + [0.0, 0.1, 0.12, -0.14, -0.2][i])
