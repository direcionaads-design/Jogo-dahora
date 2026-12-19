extends Fase
## FASE 3A: o leite e a casa do seu Osmair (sábado, 14h00). Portada de f3a(), bolinhaBilly(),
## cenaPipa(), mgPipa() e corujaSusto() de referencia/index.html.
## Jogar a bolinha pro Billy (3 vezes) → o vô manda buscar leite no seu Antônio → o Lucas chama
## pra espiar a casa do seu Osmair → o susto na janela (a escolha "grosso"/"gentil" fica em Estado)
## → correr até o Lucas → 15h30: a pipa no morro (minigame) → a linha arrebenta e a pipa cai na
## tapera → a tábua solta, a lata e o diário do Osmair (4 páginas) → a rasga-mortalha.
##
## Simplificações (pra fazer depois): sem o placar com "refazer" no fim da pipa,
## sem os olhinhos amarelos do Osmair e sem o "zumbido" (drone) de tensão do navegador.

const ANTONIO := Vector2(30, -95)       # SPOT.antonio
const OSMAIR := Vector2(-27.5, -108)    # SPOT.osmair (a casa fica no alto do morro, 11 m acima da estrada)
const MORRO := Vector2(55, -44)         # SPOT.morroPipa
const TAPERA := Vector2(72, -62)        # SPOT.tapera
const VENTO := Vector2(0.62, -0.78)     # direção do vento na pipa (pro lado da tapera)

const DIARIO := [
	{"titulo": "12 de março de 1983",
		"texto": "A Zilda morreu hoje de madrugada.\n\nTrês dias de febre. Mandei chamar o doutor na cidade e ele chegou quando ela já tinha ido. Rezei as três noites inteirinhas. Rezei de joelho no chão.\n\nNinguém ouviu.\n\nO compadre Monteiro veio, ficou do meu lado o dia todo sem falar nada. Foi a única coisa boa que aconteceu hoje.\n\nNão vou mais na missa. Deus me tirou a única coisa que eu tinha.",
		"depois": [["Lucas", "A dona Zilda... era a mulher dele."], ["Mateus", "E o \"compadre Monteiro\"... é o meu vô."]]},
	{"titulo": "Fevereiro de 1984",
		"texto": "Passou um mascate aqui na porta, um homem de terno preto debaixo desse sol, sem uma gota de suor.\n\nMe ofereceu um livro velho, de capa vermelha. Disse que era \"pra quem não quer mais sentir dor\". Que com ele eu nunca mais ia sentir medo nem saudade.\n\nNão quis dinheiro. Disse que depois a gente acertava.\n\nO livro diz que tem que ser numa sexta-feira da quaresma. Tirar a roupa, virar do avesso e rolar na terra onde besta se deitou.\n\nSexta que vem eu vou.",
		"depois": [["Lucas", "Um livro de capa vermelha... igual o que a gente viu na mesa dele."], ["Mateus", "Mascate de terno preto que num sua... Isso parece história de assombração contada na fogueira, Lucas."]]},
	{"titulo": "Começo de março de 1984 — a primeira vez",
		"texto": "Fiz no matadouro velho, no salão onde o gado deitava antes de morrer.\n\nPrimeiro veio a dor. Os ossos estalando um por um, a pele rasgando, os dentes crescendo. Achei que ia morrer e quase fiquei contente.\n\nDepois não lembro de mais nada.\n\nAcordei pelado no meio do mato, com gosto de sangue na boca e uma galinha morta do meu lado.\n\nE o pior de tudo, Zilda: pela primeira vez desde que você foi embora, eu me senti forte. Eu não senti saudade. Eu não senti nada.",
		"depois": [["Lucas", "Mateus... isso é brincadeira, né? Ele inventou isso."], ["Mateus", "Claro que inventou. Gente num vira bicho, Lucas."], ["Mateus", "Ou ele tava brincando de escrever história de terror... ou ficou doido de tristeza depois que a mulher morreu."]]},
	{"titulo": "Fim de março de 1984",
		"texto": "Toda sexta agora. Não consigo parar. Cada vez a fome é maior: galinha, porco, bezerro.\n\nOntem o compadre Monteiro me acertou de chumbo no ombro, no pasto dele. Ele não sabe que era eu. Hoje veio aqui me contar, todo orgulhoso, que espantou o bicho. Eu fiquei de camisa fechada, com o ombro queimando, e servi café pra ele.\n\nTranquei o livro na outra casa. Não consigo queimar. Toda vez que eu tento, a mão não obedece.\n\nJá não lembro o que eu faço de noite. Se alguém achar isso: não fica na rua na sexta. E se um dia der coragem em alguém, as roupas. Desvira as roupas.",
		"depois": [["Lucas", "...O seu vô deu um tiro nele?!"], ["Mateus", "Meu vô atirou num bicho em oitenta e quatro, saiu até no jornal lá de casa. O seu Osmair pegou essa história e inventou o resto."], ["Lucas", "Cê acha?"], ["Mateus", "Acho. O homem morava sozinho nessa tapera, falando com as parede. Isso é coisa de doido, Lucas."]]},
]

var _coisas: Array[Node] = []    # o que a fase cria (some no fim)
var _hook := Callable()          # o G.hook do navegador: roda a cada quadro enquanto estiver ligado
var _lucas_parou := false

## Estrada de terra (roadX do navegador)
static func rx(z: float) -> float:
	return 16.0 + 3.0 * sin(z / 25.0)

## O caminho de terra da estrada até o pé do morro do Osmair (TRILHA_OSM sem a primeira e a última ponta)
static func trilha_osm() -> Array:
	return [Vector2(8, -104.6), Vector2(-1, -105.6), Vector2(-8, -106.6), Vector2(-15, -107.4), Vector2(-20, -107.9)]

func _process(dt: float) -> void:
	_vulto_tick(dt)
	if _hook.is_valid():
		_hook.call(dt)

func rodar() -> void:
	main.hora("tarde")
	jog.lanterna.visible = false
	await ui.card("Sábado, 14h00", "", 2.2)
	limite = LIMITE_LEITE
	Estado.musica("dia", -18.0)
	mundo.porta("casa", true, 0.0)
	var antonio := npc("antonio")
	antonio.por(ANTONIO.x - 5.4, ANTONIO.y - 0.6, Vector2(ANTONIO.x - 8, ANTONIO.y))
	var lucas := npc("lucas")
	lucas.por(ANTONIO.x - 5.3, ANTONIO.y + 1.6, Vector2(ANTONIO.x - 8, ANTONIO.y))
	var leite := _latao()
	# antes do leite, o Mateus brinca de jogar a bolinha pro Billy na frente da casa; aí o vô chega
	await bolinha_billy()
	var billy := npc("billy")
	var carinho := carinho_billy(billy)
	var vo := npc("vo")
	vo.tocar("Falando")
	await ui.falar("Vô", "Ô, Mateus! Cansou o cachorro, hein? Agora faz um favor pro seu vô. Vai lá no seu Antônio buscar o leite.")
	await ui.falar("Vô", "É só sair pela porteira e seguir a estrada pra esquerda. Tem até uma placa com uma vaca na beira da estrada. A casa dele é a de janela verde.")
	await conversa([
		["Pode deixar, vô.", [["Vô", "Bom menino."]]],
		["Qual é a casa de janela verde mesmo?", [["Vô", "A primeira depois da curva, sô. Tem um curral do lado e uma vaca malhada que muge pra todo mundo."]]],
		["Posso ir de bicicleta?", [["Vô", "Bicicleta? A última que tinha aqui virou ninho de rato. Vai a pé, que faz bem."]]],
	])
	vo.tocar("Parado")
	jog.pode_mover = true
	# ---------- o leite na casa do seu Antônio ----------
	obj("Buscar leite na casa do seu Antônio (siga a estrada)")
	await ate(func(): return dist(ANTONIO.x - 5.4, ANTONIO.y - 0.6) < 6.0)
	carinho.queue_free()
	esconder(["vo", "billy"])
	antonio.olhar(jog.global_position)
	lucas.olhar(jog.global_position)
	antonio.tocar("Falando")
	await ui.falar("Seu Antônio", "Ô, o neto do Monteiro! Veio buscar o leite? Já tá separadinho ali, ó.")
	await conversa([
		["Boa tarde, seu Antônio. Vim sim.", [["Seu Antônio", "Fala pro Monteiro que o leite hoje tá gordinho."]]],
		["Seu Antônio! O senhor tá igualzinho.", [["Seu Antônio", "Igualzinho mais velho, né, moço? (ele ri)"]]],
		["Quanto que é o leite?", [["Seu Antônio", "Que isso! Pro Monteiro é de graça. Ele me ajudou a levantar esse curral."]]],
	])
	antonio.tocar("Parado")
	var pl := leite.global_position
	await act("Pegar o latão de leite", pl.x, pl.z, 2.0, pl.y + 0.5, 0.35)
	leite.visible = false
	feito("Buscar leite na casa do seu Antônio (siga a estrada)")
	lucas.olhar(jog.global_position)
	lucas.tocar("Falando")
	await ui.falar("Lucas", "Mateus! Cê vai na festa hoje? Lá na capela de São José. Vai ter forró, pastelzinho, canjica...")
	await conversa([
		["Bora!", [["Lucas", "É isso! Passo lá na estrada umas oito horas."]]],
		["Meus avós num vão deixar...", [["Lucas", "Ah, cê dá um jeito. Passo lá na estrada umas oito horas."]]],
		["A Ana vai?", [["Lucas", "Ihhh! Vai, uai. Ela num perde um forró. Passo lá na estrada umas oito."]]],
	])
	lucas.tocar("Parado")
	antonio.tocar("Falando")
	await ui.falar("Seu Antônio", "Juízo vocês dois, hein. Vou ali terminar a ordenha.")
	_antonio_sai(antonio)
	lucas.tocar("Falando")
	await ui.falar("Lucas", "Ô, vem cá. Quero te mostrar um trem.")
	lucas.tocar("Parado")
	# ---------- seguir o Lucas até o alto do morro do seu Osmair ----------
	obj("Seguir o Lucas")
	var lw := Vector2(OSMAIR.x + 1, OSMAIR.y + 6.6)   # o Lucas para no topo, de frente pra janela
	var rota := [Vector2(rx(-98) - 0.5, -98), Vector2(rx(-103) - 2, -103)] + trilha_osm() + [Vector2(OSMAIR.x + 5.6, OSMAIR.y + 3), Vector2(OSMAIR.x + 5.7, OSMAIR.y + 5.9), lw]
	await lucas.caminho(rota, 2.3)
	await ate(func(): return dist(lw.x, lw.y) < 4.5)
	feito("Seguir o Lucas")
	lucas.no.rotation.y = PI
	lucas.tocar("Falando")
	await ui.falar("Lucas", "Aquela casa é do seu Osmair. Ele é bem estranho, quase nunca vejo ele, e tá sempre mal-humorado.")
	await ui.falar("Lucas", "Dizem que ele mexe com feitiço. Mas eu num acredito muito nessas coisas não.")
	await conversa([
		["Mas tem fumaça saindo da chaminé...", [["Lucas", "Pois é. Vamo espiar pela janela?"]]],
		["Feitiço? Que tipo de feitiço?", [["Lucas", "Sei lá, uai. Diz que ele fala sozinho de noite e acende vela pra todo lado. Vamo espiar pela janela?"]]],
		["Melhor a gente deixar o homem quieto...", [["Lucas", "Ih, tá com medo? É só uma olhadinha pela janela. Bora!"]]],
	])
	lucas.tocar("Parado")
	await a_janela(lucas)
	await correr_ate_o_lucas(lucas)
	await ui.fade(1, 1.2)
	await cena_pipa(lucas)
	# fim da fase
	esconder(["lucas", "antonio", "osmair", "billy", "vo"])
	for c in _coisas:
		if is_instance_valid(c):
			c.queue_free()
	_hook = Callable()

func _antonio_sai(antonio: NPC) -> void:
	await antonio.caminho([Vector2(ANTONIO.x - 5, ANTONIO.y - 5), Vector2(ANTONIO.x + 5, ANTONIO.y - 6)], 1.3)
	antonio.no.visible = false

## O latão de leite na varanda do seu Antônio (W.it.leite: cilindro de alumínio com a alça)
func _latao() -> Node3D:
	var p: Array = mundo.pontos["it"]["leite"]["p"]
	var r := Node3D.new()
	r.name = "LataoLeite"
	add_child(r)
	r.global_position = Vector3(p[0], mundo.chao(p[0], p[2]), p[2])
	var alu := _mat(Color(0.75, 0.77, 0.78), 0.35, 0.6)
	var corpo := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.13
	c.bottom_radius = 0.16
	c.height = 0.55
	corpo.mesh = c
	corpo.material_override = alu
	corpo.position.y = 0.275
	r.add_child(corpo)
	var gargalo := MeshInstance3D.new()
	var g := CylinderMesh.new()
	g.top_radius = 0.09
	g.bottom_radius = 0.09
	g.height = 0.12
	gargalo.mesh = g
	gargalo.material_override = alu
	gargalo.position.y = 0.61
	r.add_child(gargalo)
	var alca := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.3, 0.03, 0.03)
	alca.mesh = b
	alca.material_override = _mat(Color(0.54, 0.54, 0.54), 0.5, 0.5)
	alca.position.y = 0.615
	r.add_child(alca)
	_coisas.append(r)
	return r

# ------------------------------------------------------------------ a bolinha do Billy
func bolinha_billy() -> void:
	var billy := npc("billy")
	var bola := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.04
	sm.height = 0.08
	bola.mesh = sm
	bola.material_override = _mat(Color(0.78, 0.2, 0.16), 0.6)
	add_child(bola)
	_coisas.append(bola)
	bola.visible = false
	var leva := [false]
	var boca := func() -> Vector3:
		var a := billy.no.rotation.y
		return billy.no.global_position + Vector3(sin(a) * 0.36, 0.3, cos(a) * 0.36)
	_hook = func(_dt):
		if leva[0]:
			bola.global_position = boca.call()
	put(2.0, 9.0, 2.4, 12)
	billy.por(2.7, 10.4, Vector2(2.0, 9.0))
	billy.tocar("Parado")
	var lim0 := limite
	limite = func(x: float, z: float) -> bool: return x > -12 and x < 15 and z > -3 and z < 22
	limite_msg = "Calma... o Billy tá esperando eu jogar a bolinha pra ele."
	await ui.fade(0, 1)
	Estado.tocar("latido_amigo", billy.no.global_position, -4.0)
	await pensar_w("O Billy trouxe uma bolinha velha, toda babada... e tá me olhando com aquela cara.", 3)
	obj("Brincar com o Billy (jogar a bolinha)")
	for k in 3:
		bola.visible = false
		var pb := billy.no.global_position
		await act("Jogar a bolinha de novo" if k else "Jogar a bolinha", pb.x, pb.z, 3.2, pb.y + 0.4, 0.5)
		jog.pode_mover = false
		# a bolinha sai da mão do Mateus pra onde ele tá olhando
		var fx := -sin(jog.rotation.y)
		var fz := -cos(jog.rotation.y)
		var dd := randf_range(7.0, 9.5)
		var p := jog.global_position
		var lx := clampf(p.x + fx * dd, -4, 7)
		var lz := clampf(p.z + fz * dd, 10.5, 19.5)
		if Vector2(lx - 1.5, lz - 13.5).length() < 1.3:
			lx += 1.6   # não cai no pé do poste
		if Vector2(lx - 8.5, lz - 10).length() < 2.2:
			lx -= 2.4   # nem no flamboyant
		var x0 := p.x + fx * 0.4
		var z0 := p.z + fz * 0.4
		bola.visible = true
		Estado.tocar("latido_amigo", billy.no.global_position, -6.0)
		_billy_corre(billy, Vector2(lx, lz))
		var y0 := mundo.chao(lx, lz)
		var arco := func(u: float):
			bola.global_position = Vector3(lerpf(x0, lx, u), y0 + 1.3 + (0.04 - 1.3) * u + sin(u * PI) * 2.2, lerpf(z0, lz, u))
		await create_tween().tween_method(arco, 0.0, 1.0, 0.9).finished
		var quica := func(u: float):   # quica e rola um pouquinho
			bola.global_position = Vector3(lx + fx * 0.6 * u, y0 + 0.04 + sin(u * PI) * 0.25, lz + fz * 0.6 * u)
		await create_tween().tween_method(quica, 0.0, 1.0, 0.35).finished
		lx += fx * 0.6
		lz += fz * 0.6
		jog.pode_mover = true
		await ate(func(): return Vector2(billy.no.global_position.x - lx, billy.no.global_position.z - lz).length() < 1.2 and not billy.has_meta("correndo"))
		await billy.andar_ate(Vector3(lx, 0, lz), 3.0, "Andando_loop")
		leva[0] = true
		Estado.tocar("latido_amigo", billy.no.global_position, -8.0)
		var q := jog.global_position
		var vx := q.x + fx * 0.9
		var vz := q.z + fz * 0.9
		await billy.andar_ate(Vector3(vx, 0, vz), 4.6, "Correndo_loop")
		leva[0] = false
		billy.olhar(jog.global_position)
		billy.tocar("Parado")
		bola.global_position = Vector3(vx - fx * 0.25, mundo.chao(vx, vz) + 0.04, vz - fz * 0.25)
		pensar(["Bom garoto! Mais uma?", "Ele volta todo feliz, abanando o rabo.", "Esse cachorro num cansa nunca!"][k], 2.2)
	feito("Brincar com o Billy (jogar a bolinha)")
	_hook = Callable()
	limite = lim0
	limite_msg = ""
	# o vô sai pela porta e vem até o terreiro
	var vo := npc("vo")
	vo.por(0, 4.6, Vector2(1.5, 8))
	await vo.caminho([Vector2(0.4, 6.4), Vector2(1.6, 7.9)], 1.2)
	vo.olhar(jog.global_position)
	jog.pode_mover = false
	var pv := vo.no.global_position
	await olhar(pv.x, pv.y + 1.6, pv.z, 0.6)
	bola.visible = false

func _billy_corre(billy: NPC, alvo: Vector2) -> void:
	billy.set_meta("correndo", true)
	await esperar(0.25)
	await billy.andar_ate(Vector3(alvo.x, 0, alvo.y), 6.0, "Correndo_loop")
	billy.tocar("Parado")
	billy.remove_meta("correndo")

# ------------------------------------------------------------------ a janela do seu Osmair
func a_janela(lucas: NPC) -> void:
	var wx := OSMAIR.x - 2.2
	var wz := OSMAIR.y + 4.0
	var e := mundo.chao(wx, wz + 0.42)   # a casa fica no alto do morro
	# as velas de sempre lá dentro
	_vela(Vector3(OSMAIR.x - 2.2, e + 1.0, OSMAIR.y + 3.0), Color(0.7, 0.42, 0.16) * 1.4, 4.0)
	_vela(Vector3(OSMAIR.x + 0.1, e + 0.35, OSMAIR.y + 1.2), Color(0.5, 0.28, 0.1) * 1.4, 3.0)
	# o Osmair já está lá dentro, colado na parede, do lado da janela (escondido até o salto)
	var osm := npc("osmair")
	osm.por(wx + 1.15, wz - 0.42, Vector2(wx + 1.15, wz + 3))
	osm.no.visible = false
	# o Mateus tem que chegar BEM perto da janela (encostado no peitoril) pra conseguir ver alguma coisa
	obj("Chegar bem perto da janela")
	await act("Espiar pela janela", wx, wz, 0.95, e + 1.3, 0.5)
	feito("Chegar bem perto da janela")
	jog.pode_mover = false
	put(wx, wz + 0.42, wx, wz - 3)
	lucas.por(wx + 0.82, wz + 0.5, Vector2(wx + 0.82, wz - 2))
	await olhar(wx, e + 0.85, OSMAIR.y + 2.3, 1.4)
	await pensar_w("Um livro grosso, velho, de capa vermelha...", 3)
	await olhar(OSMAIR.x + 0.5, e + 1.4, OSMAIR.y - 0.6, 1.2)
	await pensar_w("Roupa pendurada... tudo escuro.", 2.6)
	await olhar(OSMAIR.x - 0.2, e, OSMAIR.y + 0.5, 1.2)
	Estado.musica("mus_tensao", -26.0)
	await pensar_w("E que marca é aquela no chão? Parece... pata.", 3)
	lucas.tocar("Falando")
	await ui.falar("Lucas", "(cochichando) E aí? Tá vendo alguma coisa?")
	lucas.tocar("Parado")
	await pensar_w("Peraí... tá muito escuro. Deixa eu chegar mais perto.", 2.4)
	# o Mateus encosta o rosto quase no vão da janela, olhando reto pra dentro
	var p0 := jog.global_position
	await create_tween().tween_property(jog, "global_position:z", wz + 0.22, 0.9).finished
	await olhar(wx, e + 1.45, wz - 1.2, 0.45)
	Estado.musica_volume(-80.0, 0.3)   # silêncio: o susto vem antes de dar tempo de imaginar
	await esperar(0.12)
	# SUSTO: ele salta de lado, de dentro da parede, e para cara a cara com o Mateus
	osm.no.visible = true
	var luz := _vela(Vector3(wx, e + 1.5, wz - 0.9), Color(0.55, 0.32, 0.12) * 1.6, 2.5)   # a vela que ele segura acende o rosto dele
	Estado.tocar("js_novo", null, 2.0)
	Estado.tremor = 1.3
	Estado.tinta_vermelha = 0.3
	var fov0 := jog.cam.fov
	jog.cam.fov = fov0 * 0.74
	create_tween().tween_property(jog.cam, "fov", fov0, 0.35)
	var o0 := osm.no.global_position
	var salto := func(u: float):
		osm.no.global_position = Vector3(lerpf(o0.x, wx, u), o0.y, lerpf(o0.z, wz - 0.3, u))
		osm.olhar(jog.global_position)
	await create_tween().tween_method(salto, 0.0, 1.0, 0.06).finished
	osm.tocar("Falando")
	mirar(Vector3(wx, e + 1.58, wz - 0.3))
	Estado.tocar("grito", Vector3(wx + 0.8, e + 1.2, wz + 0.5), -2.0)
	lucas.tocar("Assustado")
	# o Mateus pula pra trás de susto (e o Lucas cai pra trás também)
	create_tween().tween_property(jog, "global_position:z", jog.global_position.z + 0.45, 0.3)
	get_tree().create_timer(0.25).timeout.connect(func(): Estado.tinta_vermelha = 0.0)
	lucas.andar_ate(Vector3(wx + 1.3, 0, wz + 1.7), 3.2, "Assustado_loop")
	await pensar_w("AAAH!", 0.9)
	await olhar(wx, e + 1.58, wz - 0.3, 0.25)
	await ui.falar("Seu Osmair", "Saiam daí da minha casa, moleques!")
	var cg := await conversa([
		["(sair correndo)", []],
		["Desculpa, seu Osmair... A gente só tava curioso.", [["Seu Osmair", "...Curioso."], ["Seu Osmair", "Curiosidade já matou muita gente por aqui, menino. Vai embora."]]],
		["O senhor tá bem? O senhor parece doente.", [["Seu Osmair", "Doente...? ...Ninguém me pergunta isso faz muito tempo."], ["Seu Osmair", "Vai embora. Antes que escureça."]]],
		["Sai pra lá, seu velho estranho!", [["Seu Osmair", "...Velho estranho."], ["Seu Osmair", "Cê vai se arrepender de ter falado isso pra mim, menino."]]],
	])
	osm.tocar("Parado")
	# a escolha muda o fim: grosso = luta mais difícil (Final 6 possível); gentil = abre o Final 5
	Estado.grosso_osmair = cg == 3
	if cg == 3:
		Estado.gentil_osmair = false
		Estado.tremor = 0.4
		Estado.tocar("rosnado0", osm.no.global_position, -8.0)
		await pensar_w("(O olhar dele... gelou. E ele num piscou.)", 3)
	if cg == 1 or cg == 2:
		Estado.gentil_osmair = true
		await pensar_w("(Por um segundo, ele pareceu mais triste do que bravo.)", 3)
	Estado.salvar()
	luz.queue_free()
	lucas.tocar("Falando")
	await ui.falar("Lucas", "Corre, Mateus!")
	osm.no.visible = false

func _vela(p: Vector3, cor: Color, alcance: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = cor.clamp()
	l.light_energy = 1.3
	l.omni_range = alcance
	l.shadow_enabled = false
	mundo.add_child(l)
	l.global_position = p
	_coisas.append(l)
	return l

## Vira a câmera na hora (sem tween), pra seguir uma coisa que mexe a cada quadro
func mirar(alvo: Vector3) -> void:
	var d := alvo - jog.cam.global_position
	jog.rotation.y = atan2(-d.x, -d.z)
	jog.cam.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())

# ------------------------------------------------------------------ correr até o Lucas
func correr_ate_o_lucas(lucas: NPC) -> void:
	var lx := rx(-96) + 1
	var lz := -96.5   # o Lucas corre até a estrada e espera lá
	var volta := [Vector2(OSMAIR.x + 5.7, OSMAIR.y + 5.9), Vector2(OSMAIR.x + 5.6, OSMAIR.y + 3)]
	var tr := trilha_osm()
	tr.reverse()
	volta += tr + [Vector2(rx(-103) - 2, -103), Vector2(lx, lz)]
	_lucas_parou = false
	_lucas_corre(lucas, volta)
	Estado.musica("dia", -18.0)
	jog.pode_mover = true
	obj("Correr até o Lucas e conversar com ele")
	var lim0 := limite
	# depois do susto não dá pra voltar pra casa dos avós
	limite = func(x: float, z: float) -> bool: return x > -42 and x < 44 and z > -124 and z < -84
	limite_msg = "Tenho que conversar com o Lucas."
	# o ponto de conversa acompanha o Lucas; só dá pra conversar quando ele parar de correr
	var it := Interagivel.criar(lucas.no, lucas.no.global_position + Vector3(0, 1.3, 0), "Conversar com o Lucas", Callable(), 2.8)
	it.raio = 0.7
	it.uma_vez = true
	it.ativo = false
	await ate(func(): return _lucas_parou)
	it.ativo = true
	await it.usado
	it.queue_free()
	feito("Correr até o Lucas e conversar com ele")
	limite = lim0
	limite_msg = ""
	jog.pode_mover = false
	var pl := lucas.no.global_position
	await olhar(pl.x, pl.y + 1.5, pl.z, 0.5)
	await pensar_w("Que susto... E aqueles olhos? Por um segundo pareceram amarelos.", 3.2)
	lucas.olhar(jog.global_position)
	lucas.tocar("Falando")
	await ui.falar("Lucas", "Cê viu a cara dele?! Achei que ele ia pular a janela!")
	await conversa([
		["Cê viu os olhos dele? Ficaram amarelos!", [["Lucas", "Amarelo? Deve ser o reflexo do sol, uai."], ["Mateus", "...Deve ser."]]],
		["E aquele livro em cima da mesa?", [["Lucas", "Livro de feitiço, ué. Num falei? ...Tô brincando. Acho."]]],
		["Nunca mais eu chego perto daquela casa.", [["Lucas", "Nem eu. Mas que foi engraçado, foi!"]]],
	])
	await ui.falar("Lucas", "Leva o leite pro seu vô. E ó: três e meia bora soltar pipa lá no morro? Pra esquecer a cara daquele homem.")
	await conversa([
		["Bora! Faz anos que eu num solto pipa.", [["Lucas", "Então vai treinando! Te encontro lá no morro depois da porteira."]]],
		["Cê tem pipa sobrando?", [["Lucas", "Tenho uma que eu mesmo fiz. Vermelha e amarela, com rabiola e tudo!"]]],
		["Pipa? A gente num tá meio velho pra isso não?", [["Lucas", "Velho pra pipa? Ninguém é velho pra pipa, sô! Três e meia no morro."]]],
	])
	lucas.tocar("Parado")

func _lucas_corre(lucas: NPC, rota: Array) -> void:
	lucas.tocar("Correndo")
	for p in rota:
		await lucas.andar_ate(Vector3(p.x, 0, p.y), 5.2, "Correndo_loop")
	lucas.tocar("Parado")
	lucas.olhar(jog.global_position)
	_lucas_parou = true

# ------------------------------------------------------------------ 15h30: a pipa e a tapera
func cena_pipa(lucas: NPC) -> void:
	var tx := TAPERA.x
	var tz := TAPERA.y
	esconder(["osmair", "antonio"])
	# o morro da pipa e a tapera ficam fora do limite da estrada: aqui o limite é só esse pedaço do pasto
	limite = func(x: float, z: float) -> bool: return x > 42 and x < 88 and z > -78 and z < -32
	limite_msg = ""
	await ui.card("Sábado, 15h30", "No morro, depois da porteira", 2.4)
	put(MORRO.x, MORRO.y, MORRO.x + 10, MORRO.y - 12)
	jog.pode_mover = false
	lucas.por(MORRO.x + 1.3, MORRO.y + 0.6, Vector2(MORRO.x + 10, MORRO.y - 12))
	var tp := _tapera()
	var pipa := _pipa()
	await ui.fade(0, 1)
	lucas.tocar("Falando")
	await ui.falar("Lucas", "Pronto! Vento bom hoje. Eu seguro a rabiola, cê solta a linha. Devagarzinho, hein!")
	lucas.tocar("Parado")
	await mg_pipa(pipa)
	# a linha arrebenta e a pipa vai cair lá na tapera
	await ui.falar("Lucas", "Olha que bonito! Tá lá em cima! Mais um pouquinho de linha...")
	Estado.tocar("rasga_chiado", null, -14.0, 2.2)
	Estado.tremor = 0.3
	await pensar_w("A LINHA ARREBENTOU!", 1.2)
	for n in pipa["linha"]:
		n.visible = false
	var k: Node3D = pipa["no"]
	var kp0 := k.global_position
	var ty := mundo.chao(tx, tz)
	var t0 := [0.0]
	_hook = func(dt):
		t0[0] += dt
		var u: float = min(1.0, t0[0] / 4.2)
		var t: float = t0[0]
		k.global_position = Vector3(lerpf(kp0.x, tx + 0.6, u) + sin(t * 5) * 0.6 * (1 - u), lerpf(kp0.y, ty + 0.3, u * u), lerpf(kp0.z, tz - 0.4, u))
		k.rotation = Vector3(sin(t * 7) * 0.6, t * 2.5, cos(t * 6) * 0.5)
	olhar(tx, ty + 4, tz, 1.5)   # a vista acompanha a pipa caindo pro lado da tapera
	await esperar(4.2)
	_hook = Callable()
	k.global_position = Vector3(tx + 0.5, ty + 0.06, tz - 0.3)
	k.rotation = Vector3(-PI / 2 + 0.2, 0.6, 0)
	lucas.tocar("Falando")
	await ui.falar("Lucas", "Ah, não! Caiu bem lá na tapera...")
	await conversa([
		["Tapera? Que lugar é aquele?", [["Lucas", "Era a casa do seu Osmair. Ele morava lá com a mulher dele, a dona Zilda."], ["Lucas", "Depois que ela morreu ele largou tudo e foi pra casa de lá. Ninguém entra aí desde então."]]],
		["Bora buscar, ué.", [["Lucas", "Cê sabe de quem era essa casa? Do seu Osmair. Ele morava aí com a dona Zilda, antes dela morrer."], ["Lucas", "Desde então ninguém entra. Minha mãe fala que dá azar."]]],
		["Deixa pra lá, cê faz outra pipa.", [["Lucas", "Deixar pra lá?! Levei a semana inteira pra fazer essa! Bora lá."], ["Lucas", "...Só que aquela tapera era do seu Osmair, do tempo que a mulher dele era viva."]]],
	])
	await ui.falar("Lucas", "Vai na frente, que cê é mais corajoso. Eu vou atrás.")
	await ui.falar("Lucas", "E olha onde pisa, viu? Nesse matão aí é certeza de ter cobra. Jararaca adora tapera velha.")
	await conversa([
		["Cobra? Valeu pelo aviso, hein...", [["Lucas", "Ué, tô só avisando. Pisa firme que ela foge."]]],
		["Cê tá querendo me assustar, né?", [["Lucas", "Tô não, sô. Meu pai matou uma ali perto mês passado."]]],
		["(olhar pro chão e ir devagar)", [["Lucas", "Isso. Devagarinho."]]],
	])
	lucas.tocar("Parado")
	_lucas_vai(lucas, [Vector2(tx + 0.2, tz + 4.2), Vector2(tx - 0.9, tz + 3.0)], 1.2)   # ele fica na porta, do lado de fora
	jog.pode_mover = true
	obj("Buscar a pipa na tapera")
	await act("Pegar a pipa", tx + 0.5, tz - 0.3, 1.4, ty + 0.2, 0.4)
	feito("Buscar a pipa na tapera")
	k.visible = false
	await lucas.caminho([Vector2(tx, tz + 2.9), Vector2(tx, tz + 1.5), Vector2(tx - 0.6, tz + 1.2)], 1.3)   # entra pela porta
	lucas.olhar(jog.global_position)
	lucas.tocar("Falando")
	await ui.falar("Lucas", "Achou! Tá inteirinha. Agora bora sair daqui que esse lugar me dá arrepio.")
	lucas.tocar("Parado")
	# ele pisa na tábua solta
	Estado.tocar("porta_range", Vector3(tx + 0.4, ty, tz - 0.9), -6.0, 1.4)
	Estado.tremor = 0.15
	await pensar_w("Essa tábua do chão tá solta... e tem alguma coisa embaixo dela.", 2.8)
	obj("Levantar a tábua solta")
	await act("Levantar a tábua", tx + 0.4, tz - 0.6, 1.3, ty + 0.2, 0.4)
	feito("Levantar a tábua solta")
	var tabua: Node3D = tp["tabua"]
	var levanta := func(u: float):
		tabua.global_position = Vector3(tx + 0.4 + u * 0.45, ty + u * 0.08, tz - 0.9)
		tabua.rotation = Vector3(0, 0.3 * u, -0.25 * u)
	await create_tween().tween_method(levanta, 0.0, 1.0, 0.6).finished
	await pensar_w("Uma lata de biscoito, toda enferrujada...", 2.4)
	obj("Abrir a lata")
	await act("Abrir a lata", tx + 0.4, tz - 0.6, 1.3, ty + 0.1, 0.3)
	feito("Abrir a lata")
	jog.pode_mover = false
	tp["lata"].visible = false
	lucas.tocar("Falando")
	await ui.falar("Lucas", "Que que tem aí? Dinheiro? Fala que é dinheiro!")
	lucas.tocar("Parado")
	await pensar_w("Um caderninho de capa dura... \"Osmair Ferreira\". É um diário.", 3)
	# música de suspense baixinha enquanto leem o diário, crescendo página a página
	Estado.musica("mus_escuro", -30.0)
	for i in DIARIO.size():
		Estado.musica_volume(-30.0 + i * 4.0, 3.0)
		var pg: Dictionary = DIARIO[i]
		await ui.mostrar_papel(pg["titulo"], pg["texto"], "Diário do Osmair — página %d de %d" % [i + 1, DIARIO.size()], load("res://assets/img/diario_%d.jpg" % (i + 1)))
		for f in pg["depois"]:
			await ui.falar(f[0], f[1])
	Estado.diario_lido = true
	Estado.musica_volume(-80.0, 4.0)
	# saindo da tapera: a rasga-mortalha
	await ui.falar("Lucas", "Bora embora. Agora.")
	_lucas_vai(lucas, [Vector2(tx, tz + 1.5), Vector2(tx, tz + 2.9), Vector2(tx + 1.3, tz + 3.8)], 1.6)   # sai pela porta também
	jog.pode_mover = true
	obj("Sair da tapera")
	await ate(func(): return jog.global_position.z > tz + 2.3)
	feito("Sair da tapera")
	jog.pode_mover = false
	await coruja_susto(tx, tz, lucas)
	var lz := maxf(jog.global_position.z + 0.6, tz + 3.0)
	lucas.por(jog.global_position.x + 1.2, lz, Vector2(jog.global_position.x, jog.global_position.z))
	lucas.tocar("Assustado")
	await ui.falar("Lucas", "Uma rasga-mortalha... Cê ouviu o grito dela? Parece pano rasgando.")
	lucas.tocar("Falando")
	await ui.falar("Lucas", "Minha vó fala que quando ela grita em cima da gente, alguém vai morrer...")
	await conversa([
		["Isso é só uma coruja, Lucas.", [["Lucas", "...É. Só uma coruja. Bora embora."]]],
		["Para com isso, que eu já tô arrepiado.", [["Lucas", "Eu também. Bora, bora."]]],
		["E o diário? A gente conta pra alguém?", [["Lucas", "Contar o quê? Que a gente entrou na casa do seu Osmair? Cê tá doido? Esconde isso."]]],
	])
	await ui.falar("Lucas", "Te vejo de noite, oito horas, na estrada. E num fala disso pra ninguém!")
	lucas.tocar("Parado")
	await pensar_w("Coitado do seu Osmair. Perdeu a mulher e ficou escrevendo maluquice pra preencher a cabeça.", 3.6)
	await pensar_w("Lobisomem... Ninguém vira bicho. Isso é coisa de gente doida.", 3)
	await ui.fade(1, 1.4)

func _lucas_vai(lucas: NPC, rota: Array, vel: float) -> void:
	await lucas.caminho(rota, vel)
	lucas.olhar(jog.global_position)

## A tábua solta do assoalho da tapera, o vão escuro e a lata de biscoito com o diário.
## A tábua veio "assada" na malha do mundo: separa ela (e joga fora) e faz uma nova que mexe.
func _tapera() -> Dictionary:
	var tx := TAPERA.x
	var tz := TAPERA.y
	if not has_meta("tabua_separada") and not mundo.has_meta("tabua_tapera"):
		var velha := mundo.separar("tabua_tapera", Vector3(tx + 0.22, -0.2, tz - 1.36), Vector3(tx + 0.58, 0.12, tz - 0.44), Vector3(tx + 0.4, 0, tz - 0.9))
		if velha:
			velha.queue_free()
		mundo.set_meta("tabua_tapera", true)
	var ty := 0.0
	var buraco := _caixa(Vector3(0.32, 0.03, 0.9), Color(0.055, 0.047, 0.04), Vector3(tx + 0.4, ty - 0.005, tz - 0.9))
	var tabua := Node3D.new()
	add_child(tabua)
	tabua.global_position = Vector3(tx + 0.4, ty, tz - 0.9)
	var tb := _caixa(Vector3(0.32, 0.04, 0.9), Color(0.42, 0.32, 0.23), Vector3.ZERO, tabua)
	tb.position = Vector3(0, 0.02, 0)
	var prego := _caixa(Vector3(0.04, 0.01, 0.04), Color(0.16, 0.16, 0.16), Vector3.ZERO, tabua)
	prego.position = Vector3(0, 0.045, -0.3)
	# a lata já está lá, enfiada no vão (só a tampa aparece quando a tábua sai)
	var lata := Node3D.new()
	add_child(lata)
	lata.global_position = Vector3(tx + 0.4, ty - 0.085, tz - 0.75)
	var corpo := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.13
	c.bottom_radius = 0.13
	c.height = 0.1
	corpo.mesh = c
	corpo.material_override = _mat(Color(0.54, 0.35, 0.23), 0.75, 0.3)
	corpo.position.y = 0.05
	lata.add_child(corpo)
	var tampa := MeshInstance3D.new()
	var ct := CylinderMesh.new()
	ct.top_radius = 0.135
	ct.bottom_radius = 0.135
	ct.height = 0.02
	tampa.mesh = ct
	tampa.material_override = _mat(Color(0.42, 0.29, 0.23), 0.8, 0.3)
	tampa.position.y = 0.11
	lata.add_child(tampa)
	_coisas.append_array([buraco, tabua, lata])
	return {"tabua": tabua, "lata": lata}

func _caixa(tam: Vector3, cor: Color, pos: Vector3, pai: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = _mat(cor, 0.9)
	if pai:
		pai.add_child(mi)
	else:
		add_child(mi)
		mi.global_position = pos
	return mi

## A pipa (losango vermelho e amarelo com rabiola) e os 16 pontinhos da linha
func _pipa() -> Dictionary:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verm := Color(0.84, 0.19, 0.16)
	var amar := Color(0.95, 0.76, 0.18)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, cor: Color):
		for v in [a, b, c]:
			st.set_color(cor)
			st.add_vertex(v)
	tri.call(Vector3(0, 0.5, 0), Vector3(-0.35, 0, 0), Vector3(0, -0.55, 0), verm)
	tri.call(Vector3(0, 0.5, 0), Vector3(0, -0.55, 0), Vector3(0.35, 0, 0), amar)
	for k in 6:   # a rabiola
		var x := ((k % 2) - 0.5) * 0.08
		var y := -0.6 - k * 0.18
		var cor := verm if k % 2 else Color(0.23, 0.54, 0.84)
		tri.call(Vector3(x - 0.05, y + 0.025, 0), Vector3(x + 0.05, y + 0.025, 0), Vector3(x - 0.05, y - 0.025, 0), cor)
		tri.call(Vector3(x + 0.05, y + 0.025, 0), Vector3(x + 0.05, y - 0.025, 0), Vector3(x - 0.05, y - 0.025, 0), cor)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED   # dos dois lados
	mi.material_override = m
	add_child(mi)
	mi.visible = false
	var linha: Array[Node3D] = []
	var mb := _mat(Color(0.94, 0.94, 0.94))
	mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in 16:
		var n := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.012, 0.012, 0.012)
		n.mesh = b
		n.material_override = mb
		add_child(n)
		n.visible = false
		linha.append(n)
	_coisas.append(mi)
	_coisas.append_array(linha)
	return {"no": mi, "linha": linha}

# ------------------------------------------------------------------ minigame da pipa
## Segurar puxa a linha (a pipa sobe, mas a linha estica); soltar dá linha (ela afrouxa e desce).
## Tem que manter a linha esticada na medida certa (faixa verde) até a pipa chegar lá em cima.
func mg_pipa(pipa: Dictionary) -> void:
	jog.pode_mover = false
	var caixa := Control.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(caixa)
	_texto(caixa, "Segure o botão do mouse ou E pra puxar a linha, solte pra dar linha. Fique no verde!", 0.09, 17, Color.WHITE)
	var fb := _texto(caixa, "", 0.135, 15, Color(0.95, 0.76, 0.18))
	var cont := _texto(caixa, "", 0.9, 14, Color.WHITE)
	# a coluna da linha (direita): faixa verde, perigo vermelho em cima e o marcador branco
	var col := _coluna(caixa, 0.86, 26)
	var zona := ColorRect.new()
	zona.color = Color(0.25, 0.68, 0.29)
	col.add_child(zona)
	var perigo := ColorRect.new()
	perigo.color = Color(0.69, 0.19, 0.16)
	col.add_child(perigo)
	var mk := ColorRect.new()
	mk.color = Color.WHITE
	col.add_child(mk)
	# a altura da pipa (esquerda)
	var alt := _coluna(caixa, 0.12, 14)
	var alt_f := ColorRect.new()
	alt_f.color = Color(0.9, 0.55, 0.2)
	alt.add_child(alt_f)
	var no: Node3D = pipa["no"]
	var linha: Array = pipa["linha"]
	no.visible = true
	for n in linha:
		n.visible = true
	var t := 0.5
	var a := 0.12
	var erros := 0
	var marcos := 0
	var z0 := 0.4
	var z1 := 0.68
	var alvo_z := 0.4
	var rajada := 0.0
	var aviso := 0.0
	var tempo := 0.0
	var chao_m := mundo.chao(MORRO.x, MORRO.y)
	var bot := Estado.has_meta("bot")
	while a < 1.0:
		await get_tree().process_frame
		var dt_total := get_process_delta_time()
		var segura := Input.is_action_pressed("usar") or Input.is_action_pressed("pular_fala")
		# a lógica em passinhos de no máximo 1/60 s (com o tempo acelerado o marcador não pula a faixa)
		var passos := int(ceil(dt_total / (1.0 / 60.0)))
		var dt := dt_total / passos
		for _i in passos:
			tempo += dt
			if bot:
				segura = t < (z0 + z1) * 0.5   # o robô de teste mira no meio da faixa
			# a faixa verde passeia devagar; de vez em quando vem uma rajada de vento que estica a linha
			if absf(alvo_z - z0) < 0.01:
				alvo_z = randf_range(0.3, 0.55)
			z0 += signf(alvo_z - z0) * minf(absf(alvo_z - z0), dt * 0.05)
			z1 = z0 + maxf(0.2, 0.28 - marcos * 0.015)
			if rajada <= 0.0 and randf() < dt * 0.25:
				rajada = randf_range(0.6, 1.2)
				fb.text = "Rajada de vento!"
			if rajada > 0.0:
				rajada -= dt
				t += dt * 0.22
			t = clampf(t + (0.5 if segura else -0.42) * dt, 0.0, 1.0)
			if t >= z0 and t <= z1:
				a += dt * 0.055
			else:
				a -= dt * (0.045 if t < z0 else 0.01)
			a = clampf(a, 0.05, 1.0)
			if t > 0.93 and tempo > aviso:
				erros += 1
				aviso = tempo + 1.2
				t = 0.62
				fb.text = "A linha quase arrebentou! Dá linha!"
				Estado.tremor = 0.3
			if a <= 0.06 and tempo > aviso:
				erros += 1
				aviso = tempo + 1.2
				a = 0.2
				t = 0.5
				fb.text = "A pipa embicou e quase caiu! Puxa!"
			var m := int(floor(a * 5 + 0.0001))
			if m > marcos and m <= 5:
				marcos = m
				if m < 5:
					fb.text = ["", "Subiu!", "Isso, segura ela!", "Tá lá em cima!", "Quase no céu!"][m]
		# as barras
		var h := col.size.y
		zona.position = Vector2(0, (1.0 - z1) * h)
		zona.size = Vector2(col.size.x, (z1 - z0) * h)
		perigo.size = Vector2(col.size.x, 0.07 * h)
		mk.position = Vector2(-4, (1.0 - t) * h - 2)
		mk.size = Vector2(col.size.x + 8, 4)
		alt_f.position = Vector2(0, (1.0 - a) * alt.size.y)
		alt_f.size = Vector2(alt.size.x, a * alt.size.y)
		cont.text = "Altura da pipa %d%%" % roundi(a * 100)
		# a pipa no céu, balançando com o vento, e a linha do Mateus até ela
		var dd := 8.0 + a * 34.0
		var hh := 3.0 + a * 22.0 + sin(tempo * 0.9) * 0.6
		var sx := sin(tempo * 1.3) * 1.2 * (1.2 - t)
		var kp := Vector3(MORRO.x + VENTO.x * dd - VENTO.y * sx, chao_m + hh, MORRO.y + VENTO.y * dd + VENTO.x * sx)
		no.global_position = kp
		no.rotation = Vector3(sin(tempo * 2.1) * 0.25 - 0.3, atan2(-VENTO.x, -VENTO.y), sin(tempo * 1.7) * 0.35 * (1.1 - t))
		var jp := jog.global_position
		var h0 := Vector3(jp.x + 0.3, jp.y + jog.altura_olhos - 0.35, jp.z - 0.2)
		var sag := (1.0 - t) * 2.5
		for k in linha.size():
			var u := float(k + 1) / (linha.size() + 1)
			linha[k].global_position = h0.lerp(kp, u) - Vector3(0, sin(u * PI) * sag, 0)
		mirar(kp)
	caixa.queue_free()
	print("PIPA: erros ", erros)

## Uma coluna vertical de barra (fundo escuro com borda clara), no x da tela (0 a 1)
func _coluna(pai: Control, x: float, largura: int) -> Control:
	var borda := ColorRect.new()
	borda.color = Color(0.91, 0.86, 0.75)
	borda.anchor_left = x
	borda.anchor_right = x
	borda.anchor_top = 0.22
	borda.anchor_bottom = 0.68
	borda.offset_left = -largura / 2.0 - 2
	borda.offset_right = largura / 2.0 + 2
	pai.add_child(borda)
	var fundo := ColorRect.new()
	fundo.color = Color(0.08, 0.06, 0.05)
	fundo.clip_contents = true
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.offset_left = 2
	fundo.offset_top = 2
	fundo.offset_right = -2
	fundo.offset_bottom = -2
	borda.add_child(fundo)
	return fundo

# ------------------------------------------------------------------ a rasga-mortalha
## Pousada no toco da árvore seca do terreiro, de costas; gira a cabeça devagar... e se joga
## na cara do Mateus gritando. Ele cai de costas, olhando pro céu, com penas pra todo lado.
func coruja_susto(tx: float, tz: float, _lucas: NPC) -> void:
	var ax := tx - 4.2
	var az := tz + 6.0
	var ob := Vector3(ax, mundo.chao(ax, az) + 3.46, az)
	var c := mundo.criar("coruja_nova", ob)
	_coisas.append(c)
	c.scale = Vector3.ONE * 1.7
	var cab := c.find_child("cabeca", true, false) as Node3D
	var asas := [[c.find_child("asaE", true, false), -1.0], [c.find_child("asaD", true, false), 1.0]]
	var jp := jog.global_position
	c.rotation.y = atan2(jp.x - ob.x, jp.z - ob.z) + PI   # pousada de costas pra eles
	Estado.musica_volume(-80.0, 0.3)
	await esperar(0.5)
	Estado.tocar("rasga_chiado", ob, -8.0)
	pensar("...Que barulho é esse? Parece alguém chiando.", 2)
	await olhar(ob.x, ob.y + 0.25, ob.z, 1.1)   # a câmera vai até o galho seco
	var fov0 := jog.cam.fov
	create_tween().tween_property(jog.cam, "fov", fov0 * 0.55, 1.6).set_trans(Tween.TRANS_SINE)   # a vista fecha nela
	# a cabeça gira 180 graus, até encarar o Mateus (o corpo continua de costas), com uns trancos de coruja
	var gira := func(k: float):
		var e := k * k * (3 - 2 * k)
		var tranco := floorf(e * 5) / 5 * 0.6 + e * 0.4
		if cab:
			cab.rotation.y = PI * tranco
	await create_tween().tween_method(gira, 0.0, 1.0, 1.2).finished
	Estado.tocar("coracao", null, -6.0)
	Estado.tremor = 0.12
	Estado.tocar("rasga_chiado", ob, -4.0)
	await ui.falar("Lucas", "(sussurrando) Num olha no olho dela não...")
	await esperar(0.25)
	# o bote: ela abre as asas de uma vez, grita e vem reto na cara dele
	Estado.tocar("rasga_grito", ob, 2.0)
	Estado.tocar("js_novo", null, -2.0)
	jp = jog.global_position
	var ex := jp.x
	var ey := jp.y + jog.altura_olhos
	var ez := jp.z
	c.rotation.y = atan2(ex - ob.x, ez - ob.z)
	if cab:
		cab.rotation.y = 0
	var dx := ob.x - ex
	var dz := ob.z - ez
	var dd := Vector2(dx, dz).length()
	var alvo := Vector3(ex + dx / dd * 0.28, ey - 0.02, ez + dz / dd * 0.28)
	jog.cam.fov = fov0
	var bate := func(abre: float):   # as asas: abrem pra fora e batem
		for w in asas:
			if w[0]:
				var l: float = w[1]
				var flap := sin(Time.get_ticks_msec() / 1000.0 * 14) * 0.75 * abre
				(w[0] as Node3D).rotation = Vector3(-0.35 * abre, -l * 1.25 * abre, -l * flap + l * 0.15 * abre)
	var tv := [0.0]
	_hook = func(dt):
		tv[0] += dt
		var u: float = min(1.0, tv[0] / 0.42)
		var e := u * u
		c.global_position = Vector3(lerpf(ob.x, alvo.x, e), lerpf(ob.y, alvo.y, e) - sin(u * PI) * 0.6, lerpf(ob.z, alvo.z, e))
		c.rotation.x = -0.35 * sin(u * PI) + 0.25 * u
		bate.call(min(1.0, u * 4))
		mirar(c.global_position + Vector3(0, 0.25, 0))
	await esperar(0.42)
	# impacto: as asas tampam a tela, penas pra todo lado, e o Mateus cai de costas
	Estado.tocar("impacto", null, -4.0)
	Estado.tremor = 1.5
	Estado.tinta_vermelha = 0.32
	var flash := ColorRect.new()
	flash.color = Color(0.95, 0.9, 0.8, 0.97)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(flash)
	var tw := create_tween()
	tw.tween_interval(0.14)
	tw.tween_property(flash, "modulate:a", 0.0, 0.45)
	tw.tween_callback(flash.queue_free)
	var penas := _penas(Vector3(ex, ey, ez))
	var saida := Vector3(ex - dx / dd * 6, ey + 4, ez - dz / dd * 6)
	var t1 := [0.0]
	_hook = func(dt):
		t1[0] += dt
		var u: float = min(1.0, t1[0] / 1.0)
		if c.visible:
			c.global_position = (alvo + Vector3(0, 0.3, 0)).lerp(saida, u)
			c.rotation = Vector3(-0.3, atan2(saida.x - alvo.x, saida.z - alvo.z), 0)
			bate.call(1.0)
			if u >= 1.0:
				c.visible = false
		for p in penas:
			var v: Vector3 = p.get_meta("v")
			v.y = maxf(-0.35, v.y - dt * 2.2)
			v.x *= 0.97
			v.z *= 0.97
			p.set_meta("v", v)
			var ph: float = p.get_meta("ph")
			p.global_position += Vector3(v.x + sin(t1[0] * 3 + ph) * 0.3, v.y, v.z) * dt
			p.rotation.z += dt * 2
			p.rotation.x = sin(t1[0] * 4 + ph) * 0.6
			var cy: float = p.get_meta("chao")
			if p.global_position.y < cy:
				p.global_position.y = cy
	# cai de costas, olhando pro céu, ela passando por cima
	var altura0 := jog.altura_olhos
	olhar(saida.x, saida.y + 3, saida.z, 0.35)
	var cai := create_tween().set_parallel()
	cai.tween_property(jog, "altura_olhos", 0.35, 0.35)
	cai.tween_property(jog.cam, "rotation:z", 0.18, 0.35)
	await cai.finished
	get_tree().create_timer(0.25).timeout.connect(func(): Estado.tinta_vermelha = 0.0)
	await pensar_w("AAAH! Sai! SAI!", 1.3)
	await esperar(0.8)
	await pensar_w("...Ela foi embora?", 1.6)
	# levanta devagar
	var sobe := create_tween().set_parallel()
	sobe.tween_property(jog, "altura_olhos", altura0, 0.9)
	sobe.tween_property(jog.cam, "rotation:z", 0.0, 0.9)
	await sobe.finished
	get_tree().create_timer(6.0).timeout.connect(func():
		_hook = Callable()
		for p in penas:
			if is_instance_valid(p):
				p.queue_free())

## 14 penas soltas (brancas com uma faixinha dourada), espalhadas na cara do Mateus
func _penas(centro: Vector3) -> Array:
	var r := []
	var m := _mat(Color(0.96, 0.93, 0.89))
	for k in 14:
		var n := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.05, 0.004, 0.022)
		n.mesh = b
		n.material_override = m
		add_child(n)
		n.global_position = centro + Vector3(randf_range(-0.3, 0.3), randf_range(-0.12, 0.28), randf_range(-0.3, 0.3))
		n.rotation = Vector3(randf() * 6, randf() * 6, randf() * 6)
		n.set_meta("v", Vector3(randf_range(-0.8, 0.8), randf() * 1.2, randf_range(-0.8, 0.8)))
		n.set_meta("ph", float(k))
		n.set_meta("chao", mundo.chao(n.global_position.x, n.global_position.z) + 0.02)
		r.append(n)
	return r
