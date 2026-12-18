extends Fase
## FASE 0: a chegada (sexta-feira, 16h). Portada da função f0() de referencia/index.html.
## Relato do Mateus → chegada de carro com os pais → avós e Billy → Vendinha do Jegue
## (compras, Ana, seu Juliano, cartazes, vulto no milharal) → volta, receita do bolinho
## com a vó, comer → noite: celular sem sinal, lenda da vó, rádio chiando, céu, dormir.
##
## Simplificações em relação ao navegador (pra fazer depois):
## - receita do bolinho e o comer sem os objetos na mesa (tigela, ovos, farinha...)
## - sem o vulto na janela durante a receita, sem o segredo do caderno de fiado
## - a casa não fecha as janelas de noite (elas vêm "assadas" no modelo)

const VEND := Vector2(26.4, 58.3)          # balcão (onde paga)
const JUL := Vector2(29.2, 62.55)          # JULIANO_PE: o seu Juliano anotando
const VO_FOGAO := Vector2(-5.175, -5.093)  # onde a vó fica no fogão
const VO_SOFA := Vector2(4.125, 0.55)      # onde o vô senta no sofá

var carro: Node3D

func rodar() -> void:
	Estado.gentil_osmair = false
	Estado.grosso_osmair = false
	Estado.medalha_billy = false
	Estado.pau_pego = false
	# 48ª leva: o Mateus conta o relato antes de tudo começar
	Estado.musica("mus_menu", -12.0)
	await ui.relato([
		["Meu nome é Mateus.", 2.2],
		["Na época, eu tinha dezessete anos.", 2.6],
		["Isso que eu vou contar aconteceu no sul de Minas, num fim de semana que eu passei na casa dos meus avós.", 4],
		["Era quaresma. Pra mim, isso só queria dizer ficar uns dias sem comer carne.", 3.6],
		["Minha vó vivia falando que na quaresma tem coisa que anda solta por aí, depois que escurece. Eu ria dela.", 4.2],
		["Eu num acreditava em nada disso.", 2.8],
		["Foi naquele fim de semana que eu aprendi que nunca se deve desrespeitar a quaresma.", 4],
	])
	Estado.musica("dia", -16.0)
	main.hora("tarde")
	await ui.card("Sexta-feira, 16h00", "Fazenda dos avós, sul de Minas", 3)
	limite = LIMITE_FAZENDA
	await chegada()
	await vendinha()
	await volta_fazenda()
	await noite()
	terminou.emit()

# ------------------------------------------------------------------ chegada
func chegada() -> void:
	carro = _instancia("carro_pais")
	if carro:
		carro.visible = true
		carro.global_position = mundo.no_chao(10.5, 4.2)
		carro.rotation.y = -PI / 2
	var mae := npc("mae")
	var pai := npc("pai")
	var vovo := npc("vovo")
	var vo := npc("vo")
	var p_vovo := mundo.H(-0.4, 5.6)
	var p_vo := mundo.H(1.6, 5.5)
	mae.por(9.6, 6.3, Vector2(8.3, 6.6))
	pai.por(11.6, 6.4, Vector2(8.3, 6.6))
	vovo.por(p_vovo.x, p_vovo.y, Vector2(8.3, 6.6))
	vo.por(p_vo.x, p_vo.y, Vector2(8.3, 6.6))
	put(8.3, 6.6, 0, 5.4)
	jog.pode_mover = false
	await ui.fade(0, 1.2)
	mae.tocar("Falando_loop")
	await ui.falar("Mãe", "Chegamos! Ó, juízo, viu, Mateus? Obedece seu vô e sua vó.")
	await conversa([
		["Pode deixar, mãe. É só o fim de semana.", [["Mãe", "É só o fim de semana, mas o juízo vale o fim de semana inteiro, viu?"]]],
		["Mãe, eu já tenho dezessete anos...", [["Mãe", "E vai ter dezessete anos de castigo se eu souber de bagunça."]]],
		["Cês num vão ficar nem pra jantar?", [["Mãe", "Bem que eu queria, filho. Mas seu pai pega cedo amanhã."]]],
	])
	mae.tocar("Parado_loop")
	pai.tocar("Falando_loop")
	await ui.falar("Pai", "Domingo de tarde a gente volta pra te buscar. E larga um pouco esse celular, que aqui nem sinal pega.")
	await conversa([
		["Nem sinal? Sério, pai?", [["Pai", "Sério. Só lá em cima do morro, e olhe lá. Vai te fazer bem."]]],
		["Melhor. Ninguém me perturba.", [["Pai", "Isso! Aproveita seus avós, que eles tão com saudade."]]],
		["Tá. Mas se eu morrer de tédio a culpa é sua.", [["Pai", "Ninguém morre de tédio na roça. No máximo de tanto comer."]]],
	])
	pai.tocar("Parado_loop")
	# a vó passa por dentro da varanda, sem atravessar a coluna
	await vovo.caminho([Vector2(1.0, 6.05), Vector2(4.6, 6.1), Vector2(6.05, 6.25), Vector2(6.6, 6.7)], 1.3)
	vovo.olhar(jog.global_position)
	vovo.tocar("Falando_loop")
	await ui.falar("Vó", "Ô, meu neto! Que saudade, menino! Vem cá dar um abraço na sua vó.")
	vovo.tocar("Parado_loop")
	vo.olhar(jog.global_position)
	vo.tocar("Falando_loop")
	await ui.falar("Vô", "Ô moço, cê cresceu demais, sô. Daqui a pouco tá mais alto que eu.")
	vo.tocar("Parado_loop")
	await conversa([
		["Bença, vô. Bença, vó.", [["Vô", "Deus te abençoe, meu filho."], ["Vó", "Deus abençoe, meu anjo."]]],
		["Também, vô, faz dois anos que eu num venho.", [["Vô", "Pois é, sô. Dois anos... Sua vó contava os dia na folhinha."]]],
		["O senhor que encolheu, vô.", [["Vô", "Olha o respeito, moleque! ...Mas é capaz, viu? A idade pesa."]]],
	])
	# o Billy vem correndo do galinheiro fazer festa
	var billy := npc("billy")
	billy.por(-6, 9, Vector2(5.6, 7.8))
	_billy_chega(billy)
	await ui.falar("Vó", "Ó o Billy! Até ele tava com saudade de você.")
	await ui.falar("Mateus", "Billy! E aí, garoto? Cê ficou gordo, hein!")
	var carinho := _carinho_billy(billy)
	vovo.tocar("Falando_loop")
	await ui.falar("Vó", "Ô Mateus, cê chegou na hora certa. Eu ia fazer bolinho de chuva procê, mas acabou o trigo.")
	await ui.falar("Vó", "Dá um pulo na Vendinha do Jegue pra mim? Traz trigo, ovos, café e fermento. É só subir a estrada, uns cinco minutinhos.")
	vovo.tocar("Parado_loop")
	await conversa([
		["Tá bom, vó. Já volto.", [["Vó", "Esse é meu neto!"]]],
		["Mas eu acabei de chegar, vó...", [["Vó", "E as perna ainda tão boa, né? Anda, que é pertinho."]]],
		["A Vendinha do Jegue ainda existe?", [["Vó", "Existe, uai! Agora quem fica no balcão é a Ana. Cê lembra dela? Brincava com você quando era pititico."], ["Mateus", "Lembro... mais ou menos."]]],
	])
	await ui.falar("Mãe", "Olha aí, mal chegou e já tá trabalhando! Tchau, gente! Bença, mãe. Bença, pai.")
	await ui.falar("Vó", "Deus abençoe. Vão com Deus, e devagar nessa estrada.")
	esconder(["mae", "pai"])
	if carro:
		Estado.tocar("porta_fecha", carro.global_position, -4.0)
		_carro_vai_embora()
	jog.pode_mover = true
	# os avós entram: a vó vai pro fogão, o vô pro sofá
	var cam_vovo := [mundo.H(0, 5.2), mundo.H(0, 2.5), mundo.H(0.15, 1.6), mundo.H(0.15, 0.2), mundo.H(-0.7, -0.9), mundo.H(-1.3, -1.35), mundo.H(-2.2, -2.0), VO_FOGAO]
	vovo.caminho(cam_vovo, 1.3)
	_vo_vai_pro_sofa(vo)
	await esperar(2.2)
	carinho.queue_free()
	await ui.fade(1, 0.9)
	esconder(["vovo", "vo", "billy"])

func _billy_chega(billy: NPC) -> void:
	await billy.andar_ate(Vector3(5.6, 0, 7.8), 5.0, "Correndo")
	billy.olhar(jog.global_position)
	billy.tocar("Parado")
	Estado.tocar("latido_amigo", billy.no.global_position, -4.0)

func _carinho_billy(billy: NPC) -> Interagivel:
	var acao := func(_j):
		Estado.tocar("latido_amigo", billy.no.global_position, -6.0)
		pensar("Bom garoto, Billy...", 2.0)
	var it := opcao("Fazer carinho no Billy", billy.no.global_position.x, billy.no.global_position.z, acao, 1.8, -1.0, 0.5)
	it.global_position = billy.no.global_position + Vector3(0, 0.4, 0)
	return it

func _carro_vai_embora() -> void:
	var rota := [Vector2(13.5, 3.5), Vector2(_estrada_x(-4), -4), Vector2(_estrada_x(-40), -40), Vector2(_estrada_x(-90), -90)]
	for p in rota:
		var alvo := mundo.no_chao(p.x, p.y)
		var d := alvo - carro.global_position
		carro.rotation.y = atan2(d.x, d.z) + PI   # a frente do carro é o -z do modelo
		var tw := create_tween()
		tw.tween_property(carro, "global_position", alvo, Vector2(d.x, d.z).length() / 7.0)
		await tw.finished
	carro.visible = false

## Estrada de terra: x ≈ 16 + 3·sen(z/25) (roadX do navegador)
static func _estrada_x(z: float) -> float:
	return 16.0 + 3.0 * sin(z / 25.0)

func _vo_vai_pro_sofa(vo: NPC) -> void:
	var s := mundo.HS(3.3, 2.3)
	await vo.caminho([mundo.H(0.4, 5.2), mundo.H(0.4, 2.6), s, Vector2(VO_SOFA.x, VO_SOFA.y + 0.5), VO_SOFA], 1.1)
	_vo_sentado(vo)

func _vo_sentado(vo: NPC) -> void:
	vo.por(VO_SOFA.x, VO_SOFA.y)
	vo.no.rotation.y = 0.0   # o sofá fica encostado na parede de trás e olha pra +z
	vo.tocar("Sentado_loop")

## Acha um modelo que já veio no mapa (instancias.json) pela chave
func _instancia(k: String) -> Node3D:
	for n in mundo.instancias:
		if n.get_meta("k", "") == k:
			return n
	return null

# ------------------------------------------------------------------ vendinha
func vendinha() -> void:
	ui.card("Vendinha do Jegue", "Sexta-feira, 16h20", 2.4)
	await esperar(3.6)
	limite = LIMITE_VENDINHA
	luzes(["venda"])
	var itens := _itens_vendinha()
	var ana := npc("ana")
	ana.por(26.4, 56.95, Vector2(26.4, 60))
	var jul := npc("juliano")
	jul.por(JUL.x, JUL.y, Vector2(JUL.x, JUL.y + 1))
	var fala_jul := _juliano(jul)
	radio("radio_franguinho", Vector3(27.6, 1.2, 57.2), -18.0)
	put(24.9, 60.4, 30, 60.2)
	await ui.fade(0, 1.1)
	await pensar_w("Mal cheguei e já tão me colocando pra trabalhar...", 3)
	ana.tocar("Falando_loop")
	await ui.falar("Ana", "Boa tarde! Pode olhar à vontade, viu?")
	ana.tocar("Parado_loop")
	var lista := [
		["trigo", "Achar o trigo", "Pegar o trigo", "Trigo. Esse saco aqui serve."],
		["ovos", "Achar os ovos", "Pegar os ovos", "Uma dúzia de ovos. Cuidado pra num quebrar..."],
		["cafe", "Achar o café", "Pegar o café", "Café. A vó gosta desse aqui."],
		["fermento", "Achar o fermento", "Pegar o fermento", "Fermento em pó. Pro bolinho crescer."],
	]
	var faltam := [lista.size()]
	for l in lista:
		_pega_item(l, itens[l[0]], faltam)
	await ate(func(): return faltam[0] == 0)
	obj("Pagar no balcão")
	await act("Pagar as compras", VEND.x, VEND.y, 1.9)
	feito("Pagar no balcão")
	fala_jul.queue_free()
	jog.pode_mover = false
	await olhar(26.4, 1.5, 56.95, 0.5)
	ana.olhar(jog.global_position)
	ana.tocar("Falando_loop")
	await ui.falar("Ana", "Mateus?! Nossa, quanto tempo! Cê tá na casa dos seus avós?")
	await ui.falar("Mateus", "Tô sim. Cheguei agora há pouco... e minha vó já me mandou fazer compra.")
	await pensar_w("(É a Ana. Ela tá ainda mais bonita...)", 2.6)
	await ui.falar("Ana", "Ô, cê tá sabendo da festa de sábado? Lá na capela de São José. Vai ter forró, fogueira, pastelzinho...")
	await conversa([
		["Tô sabendo, sim. Eu vou!", [["Ana", "Oba! Espero que cê vá mesmo, hein. Cê tá me devendo uma dança."]]],
		["Se você for, eu vou.", [["Ana", "Ah, é? Então tá combinado. Mas cê tá me devendo uma dança, hein!"]]],
		["Festa? Num sei se meus avós vão deixar...", [["Ana", "Ah, dá um jeito! Cê tá me devendo uma dança desde a quinta série."]]],
	])
	await ui.falar("Ana", "E aí, cê vai ficar até quando?")
	await conversa([
		["Só até domingo.", [["Ana", "Que pena. Mas dá tempo de muita coisa, viu?"]]],
		["Depende... tem algum motivo pra eu ficar mais?", [["Ana", "Hmm... o pastel de milho da festa é um bom motivo. (ela ri)"]]],
		["Até meus pais voltarem. Domingo de tarde.", [["Ana", "Então aproveita a roça. Aqui o tempo passa diferente."]]],
	])
	await ui.falar("Ana", "Trigo, ovos, café e fermento... vinte e dois e cinquenta.")
	await conversa([
		["Toma. Pode ficar com o troco.", [["Ana", "Olha só, chique! Brigada, Mateus."]]],
		["Vinte e dois e cinquenta? Na cidade é mais barato.", [["Ana", "Então volta pra cidade pra comprar, uai! (ela ri)"], ["Mateus", "Tá bom, tá bom. Toma."]]],
		["Põe na conta da minha vó?", [["Ana", "Olha o cartaz atrás de mim: \"fiado só amanhã\". ...Brincadeira, eu anoto pra Dona Graça."]]],
	])
	ana.tocar("Parado_loop")
	await pensar_w("(Mateus pega as compras e sai meio sem graça)", 2.2)
	jog.pode_mover = true
	obj("Voltar pra casa")
	mundo.porta("vendinha", true)
	await ate(func(): return jog.global_position.x < 23.6)
	await pensar_w("Uns cartazes pregados na parede...", 2.2)
	obj("Olhar os cartazes")
	await act("Olhar os cartazes", 22.9, 61.9, 4.2, 1.5, 1.6)
	feito("Olhar os cartazes")
	jog.pode_mover = false
	await olhar(23.88, 1.5, 61.9, 0.8)
	radio_off()
	await pensar_w("DESAPARECIDO... Seu José Carlos, 54 anos. Uma moça de 19. Mais um, de 37...", 4)
	await pensar_w("O que será que aconteceu com essas pessoas?", 3)
	# alguém observando de longe, entre os pés de milho
	var osm := npc("osmair")
	osm.por(6.0, 58.0, Vector2(jog.global_position.x, jog.global_position.z))
	vulto(osm, true)
	await esperar(1.2)
	await pensar_w("...", 1.2)
	Estado.tocar("coracao", null, -6.0)
	var fov0 := jog.cam.fov
	jog.olhar_para(Vector3(6.0, mundo.chao(6.0, 58.0) + 1.5, 58.0), 1.3)
	create_tween().tween_property(jog.cam, "fov", fov0 * 0.6, 1.6).set_trans(Tween.TRANS_SINE)
	await esperar(1.5)
	await pensar_w("Tem alguém ali dentro do milharal... parado no meio do milho. Olhando pra mim.", 3)
	await esperar(0.6)
	await ui.fade(1, 0.08)   # pisca o olho...
	osm.no.visible = false
	vulto(osm, false)
	await esperar(0.15)
	await ui.fade(0, 0.25)
	await esperar(0.3)
	await pensar_w("...Sumiu.", 2)
	create_tween().tween_property(jog.cam, "fov", fov0, 0.8)
	jog.pode_mover = true
	feito("Voltar pra casa")
	await ui.fade(1, 1)
	esconder(["ana", "juliano"])
	luzes([])
	mundo.porta("vendinha", false, 0.01)
	for k in itens:
		itens[k].queue_free()

func _pega_item(l: Array, no: Node3D, faltam: Array) -> void:
	obj(l[1])
	await act(l[2], no.global_position.x, no.global_position.z, 1.9, no.global_position.y + 0.1, 0.4)
	no.visible = false
	feito(l[1])
	pensar(l[3], 2.4)
	faltam[0] -= 1

## Os quatro itens da lista da vó nas prateleiras (posições do W.it do navegador)
func _itens_vendinha() -> Dictionary:
	var it: Dictionary = mundo.pontos["it"]
	var r := {}
	r["trigo"] = _copias(it["trigo"], "farinha_trigo", 1.25, [[-0.17, 0, 0, 0.1], [0, 0, 0.02, -0.05], [0.17, 0, -0.01, 0.12]])
	r["ovos"] = _copias(it["ovos"], "caixa_ovos", 1.0, [[0, 0, -0.03, 0], [0.02, 0.072, -0.03, 0.06]])
	r["cafe"] = _copias(it["cafe"], "cafe_morro_alto", 1.25, [[-0.15, 0, 0, 0.08], [0, 0, 0.01, -0.06], [0.15, 0, 0, 0.1]])
	# fermento: três latinhas brancas de tampa vermelha (feitas em código, como no navegador)
	var f := Node3D.new()
	mundo.add_child(f)
	f.global_position = Vector3(it["fermento"]["p"][0], it["fermento"]["p"][1], it["fermento"]["p"][2])
	f.rotation.y = it["fermento"]["ry"]
	for k in 3:
		var lata := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.058
		c.bottom_radius = 0.058
		c.height = 0.14
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.94, 0.9)
		c.material = m
		lata.mesh = c
		lata.position = Vector3((k - 1) * 0.135, 0.07, 0)
		var tampa := MeshInstance3D.new()
		var ct := CylinderMesh.new()
		ct.top_radius = 0.061
		ct.bottom_radius = 0.061
		ct.height = 0.03
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.77, 0.1, 0.12)
		ct.material = mt
		tampa.mesh = ct
		tampa.position = Vector3(0, 0.08, 0)
		lata.add_child(tampa)
		f.add_child(lata)
	r["fermento"] = f
	return r

func _copias(d: Dictionary, k: String, s: float, copias: Array) -> Node3D:
	var raiz := Node3D.new()
	mundo.add_child(raiz)
	raiz.global_position = Vector3(d["p"][0], d["p"][1], d["p"][2])
	raiz.rotation.y = d["ry"]
	for c in copias:
		var n := mundo.criar(k, Vector3.ZERO)
		n.reparent(raiz, false)
		n.position = Vector3(c[0], c[1], c[2])
		n.rotation.y = c[3]
		n.scale = Vector3(s, s, s)
	return raiz

## Seu Juliano de pé, anotando o que falta; dá pra conversar com ele
func _juliano(jul: NPC) -> Interagivel:
	var vezes := [0]
	var acao := func(_j):
		if not jog.pode_mover:
			return
		jog.pode_mover = false
		jul.olhar(jog.global_position)
		jul.tocar("Falando")
		await olhar(JUL.x, 1.55, JUL.y, 0.4)
		if vezes[0] == 0:
			await ui.falar("Seu Juliano", "Ô, mas olha quem tá aqui! É o neto da Dona Graça? É o Mateus?!")
			await ui.falar("Seu Juliano", "Nossa Senhora, como cê cresceu, menino! Da última vez cê batia aqui no meu balcão. Tá um homem feito!")
			await conversa([
				["Oi, seu Juliano! Quanto tempo!", [["Seu Juliano", "Tempo demais, sô! Cê sumiu daqui."]]],
				["O senhor num mudou nada.", [["Seu Juliano", "Mentira boa essa, viu? Mas eu aceito."]]],
				["Cresci nada, o senhor que encolheu.", [["Seu Juliano", "Hahaha! Esse aí é neto do Monteiro mesmo, tem a língua dele!"]]],
			])
			await ui.falar("Seu Juliano", "E essa lista de compras aí?")
			await conversa([
				["Trigo, ovo, fermento e café. É pra vó.", [["Seu Juliano", "Trigo, ovo e fermento... Ah, já sei! É bolinho de chuva da Dona Graça, né?"], ["Seu Juliano", "Fala pra ela guardar um pra mim, que eu passo lá."]]],
				["Olha aí, seu Juliano. (mostrar a lista)", [["Seu Juliano", "Deixa eu ver... trigo, ovo, fermento e café. Tem tudo aí nas prateleira, é só procurar."], ["Seu Juliano", "Isso aí é bolinho de chuva da Dona Graça, aposto! Toda vez é assim, num falha."]]],
				["Coisa da vó. Nem sei pra que é.", [["Seu Juliano", "Lê aí pra mim que eu te falo."], ["...", "Trigo, ovo, fermento e café."], ["Seu Juliano", "Ô, menino! Isso aí é bolinho de chuva! Melhor bolinho dessa região."]]],
			])
			await ui.falar("Seu Juliano", "Pode pegar aí, que eu vou terminando de anotar o que tá faltando aqui.")
		else:
			await ui.falar("Seu Juliano", "Achou tudo? Qualquer coisa me chama, que eu tô aqui conferindo as prateleira.")
		vezes[0] += 1
		jul.no.rotation.y = 0.0   # volta a anotar, de frente pra prateleira
		jul.tocar("Parado")
		jog.pode_mover = true
	return opcao("Conversar com o seu Juliano", JUL.x, JUL.y, acao, 1.9, 1.2, 0.5)

# ------------------------------------------------------------------ de volta à fazenda
func volta_fazenda() -> void:
	ui.card("De volta à fazenda", "", 1.8)
	await esperar(2.9)
	limite = LIMITE_FAZENDA
	var vovo := npc("vovo")
	var vo := npc("vo")
	vovo.por(VO_FOGAO.x, VO_FOGAO.y, Vector2(-5.375, -5.773))
	_vo_sentado(vo)
	var billy := npc("billy")
	billy.por(4.4, 6.2)
	billy.no.rotation.y = -1.2
	billy.tocar("Deitado")
	var carinho := _carinho_billy(billy)
	put(0.3, 8.4, 0, 4)
	await ui.fade(0, 1)
	obj("Levar as compras pra vó (cozinha)")
	# 37ª leva: dá pra parar e conversar com o vô no sofá antes de entregar as compras
	var acao_vo := func(_j):
		jog.pode_mover = false
		vo.tocar("Falando")
		await ui.falar("Vô", "Ô, voltou! Leva logo essas compra pra sua vó, que ela tá doidinha pra fazer o bolinho.")
		await conversa([
			["Vô, cê conhece aquele pessoal dos cartazes da vendinha?", [["Vô", "...Conheço uns. Gente daqui da região mesmo."], ["Vô", "Sumiram de uns tempo pra cá. Uns dizem que foram pra cidade, outros... Deixa isso pra lá, menino."]]],
			["Vô, que jegue é aquele amarrado na porta da vendinha?", [["Vô", "Aquele é o Teimoso, do dono da venda. Tem mais idade que você!"], ["Vô", "Num chega perto do rabo dele não, que ele dá coice."]]],
			["Tá cansado, vô?", [["Vô", "Cansado nada. Tô só esperando o cheiro do bolinho chegar aqui na sala."]]],
		])
		vo.tocar("Sentado_loop")
		jog.pode_mover = true
	var conversa_vo := opcao("Conversar com o vô", VO_SOFA.x, VO_SOFA.y, acao_vo, 2.2, 1.0, 0.5)
	conversa_vo.uma_vez = true
	var entrega := mundo.HM(-2.9, -1.3)
	await act("Entregar as compras", entrega.x, entrega.y, 2.0)
	feito("Levar as compras pra vó (cozinha)")
	if is_instance_valid(conversa_vo):
		conversa_vo.queue_free()
	carinho.queue_free()
	await receita_bolinho()
	await ui.card("Meia hora depois", "", 1.8)
	var lugar := mundo.HM(-1.9, 0.6)
	var mesa: Array = mundo.pontos["it"]["bolinhos"]["p"]
	put(lugar.x, lugar.y, mesa[0], mesa[2])
	var travessa := _travessa_bolinhos()
	await ui.fade(0, 0.8)
	obj("Sentar e comer bolinho de chuva na cozinha")
	var cadeira := mundo.HM(-2.6, -0.45)
	await act("Sentar pra comer", cadeira.x, cadeira.y, 1.9)
	await comer(cadeira, mundo.HM(-2.6, -1.2), 4)
	feito("Sentar e comer bolinho de chuva na cozinha")
	travessa.queue_free()
	await pensar_w("Quentinho, com canela e açúcar. Igualzinho quando eu era pequeno.", 3.2)
	vovo.olhar(jog.global_position)
	vovo.tocar("Falando")
	await ui.falar("Vó", "Gostou? Come mais, que tem bastante. Só num enche demais não, que hoje a janta é sem carne.")
	await ui.falar("Vó", "Sexta-feira da quaresma, sabe como é.")
	await conversa([
		["Sem carne de novo, vó?", [["Vó", "Na quaresma é assim, meu filho. A gente respeita. Tem coisa que anda solta nesse tempo."]]],
		["Tá bom, vó.", [["Vó", "Bom menino. Na quaresma a gente respeita."]]],
		["Que coisa anda solta na quaresma, vó?", [["Vó", "...Coisa que num é de Deus, meu filho. Depois eu te conto. De dia."]]],
	])
	vovo.tocar("Parado")

func _travessa_bolinhos() -> Node3D:
	var p: Array = mundo.pontos["it"]["bolinhos"]["p"]
	var n := mundo.criar("lanche_vo_graca", Vector3(p[0], p[1], p[2]))
	n.scale = Vector3(1.2, 1.2, 1.2)
	for nome in ["Xicara_de_cafe", "Prato_pao_de_queijo", "Bolinho_solto"]:
		var c := n.find_child(nome, true, false) as Node3D
		if c:
			c.visible = false
	return n

## Receita do bolinho com a vó (receitaBolinho do navegador), por enquanto sem os objetos na mesa:
## o Mateus fica de pé na frente da mesa e segue os passos que a vó fala.
func receita_bolinho() -> void:
	var vovo := npc("vovo")
	jog.pode_mover = false
	vovo.olhar(jog.global_position)
	vovo.tocar("Falando")
	await ui.falar("Vó", "Brigada, meu filho! Mas hoje cê num vai só comer não. Hoje cê vai aprender.")
	await ui.falar("Vó", "Essa receita é da família. Minha mãe me ensinou, a mãe dela ensinou ela... e agora chegou a sua vez.")
	await conversa([
		["Eu? Cozinhar, vó?", [["Vó", "Ué, e num tem mão? Homem que num sabe fazer um bolinho morre de fome, sô."]]],
		["Tá bom, vó. Me ensina.", [["Vó", "Isso! Assim que eu gosto."]]],
		["E se eu errar tudo?", [["Vó", "Errar faz parte. Só num pode é desistir. E eu tô aqui do lado."]]],
	])
	await ui.falar("Vó", "Vem cá, fica aqui na frente da mesa. Separei tudo aí do lado da tigela.")
	var mesa := mundo.ponto("mesa")
	await ui.fade(1, 0.5)
	put(mesa.x, mesa.y + 0.95, mesa.x, mesa.y)
	vovo.por(mesa.x - 1.25, mesa.y + 0.55, Vector2(mesa.x, mesa.y + 0.95))
	jog.pode_mover = true
	jog.mult_vel = 0.0   # fica parado na frente da mesa, mas pode olhar em volta
	await ui.fade(0, 0.5)
	await olhar(mesa.x, 0.8, mesa.y + 0.15, 0.6)
	obj("Fazer o bolinho de chuva com a vó")
	var y_mesa := mundo.chao(mesa.x, mesa.y) + 0.85
	var passos := [
		["Primeiro: quebra dois ovo dentro da tigela.", "Quebrar os ovos", 0.0],
		["Agora o açúcar. Quatro colher, cheinha.", "Pôr o açúcar", 0.0],
		["Uma xícara de leite. Pode despejar.", "Despejar o leite", 0.0],
		["Mexe bem, até misturar tudo.", "Mexer", 1.8],
		["Agora a farinha de trigo. Duas xícara. Vai pondo aos pouquinho, pra num empelotar.", "Pôr a farinha", 0.0],
	]
	for p in passos:
		await ui.falar("Vó", p[0])
		await act(p[1], mesa.x, mesa.y, 1.7, y_mesa, 0.35, p[2])
	# o fermento ficou na mesinha debaixo da janela dos fundos da cozinha
	await ui.falar("Vó", "Falta o fermento... Ih, deixei lá na mesinha, debaixo da janela. Vai lá buscar pra mim, meu filho.")
	jog.mult_vel = 1.0
	jog.sem_correr = true
	obj("Pegar o fermento (mesinha debaixo da janela)")
	var jan: Dictionary = mundo.pontos["janelas"][3]   # cozT: janela dos fundos da cozinha
	await act("Pegar o fermento", jan["x"], jan["z"] + 0.45, 1.7, 0.8)
	feito("Pegar o fermento (mesinha debaixo da janela)")
	pensar("Achei. Pronto.", 1.4)
	obj("Voltar pra mesa")
	await ate(func(): return dist(mesa.x, mesa.y + 0.95) < 0.9)
	feito("Voltar pra mesa")
	jog.mult_vel = 0.0
	await ui.falar("Vó", "Isso. Agora uma colher de fermento. Rasinha, hein? Fermento é o último, que é pra massa crescer na hora de fritar.")
	await act("Pôr o fermento", mesa.x, mesa.y, 1.7, y_mesa, 0.35)
	await ui.falar("Vó", "Agora mexe devagarinho, até virar uma massa lisinha, que cai da colher.")
	await act("Mexer a massa", mesa.x, mesa.y, 1.7, y_mesa, 0.35, 2.4)
	feito("Fazer o bolinho de chuva com a vó")
	await ui.falar("Vó", "Ó que beleza! Ficou no ponto. Cê tem mão boa pra cozinha, menino.")
	await ui.falar("Vó", "Agora deixa que eu frito. Óleo quente num é coisa de menino. E no fim passa no açúcar com canela, que é o segredo.")
	vovo.por(VO_FOGAO.x, VO_FOGAO.y, Vector2(-5.375, -5.773))
	vovo.tocar("Parado")
	await pensar_w("O cheiro já tá subindo... igualzinho quando eu era pequeno.", 3)
	jog.mult_vel = 1.0
	jog.sem_correr = false

## Comer sentado (o comer() do navegador): cada clique ou E é uma mordida
func comer(cadeira: Vector2, alvo: Vector2, n: int) -> void:
	jog.pode_mover = false
	put(cadeira.x, cadeira.y, alvo.x, alvo.y)
	jog.altura_olhos = 1.15   # sentado
	await olhar(alvo.x, 0.8, alvo.y, 0.5)
	for i in n:
		ui.dica("[E] ou clique: dar uma mordida (%d/%d)" % [i + 1, n])
		await apertar()
		Estado.tocar("comer", null, -4.0)
		await esperar(0.9)
	ui.dica("")
	jog.altura_olhos = 1.62
	jog.pode_mover = true

# ------------------------------------------------------------------ a noite
func noite() -> void:
	await ui.card("Mais tarde", "", 2)
	main.hora("noite")
	jog.lanterna.visible = false
	luzes(["cozinha", "sala", "varanda", "fogao", "quarto"])
	var vo := npc("vo")
	var p_vo := mundo.H(-3.8, 5.3)
	vo.por(p_vo.x, p_vo.y, Vector2(-3.8, 8))
	vo.tocar("Parado")
	var vovo := npc("vovo")
	vovo.por(VO_FOGAO.x, VO_FOGAO.y, Vector2(-5.375, -5.773))
	var radio_casa: Array = mundo.pontos["radio_casa"]
	radio("radio_travessia", Vector3(radio_casa[0], 1.75, radio_casa[1]), -20.0)
	await celular_sem_sinal()
	obj("Conversar com a vó (cozinha)")
	await act("Conversar com a vó", VO_FOGAO.x, VO_FOGAO.y, 2.0, 1.3)
	feito("Conversar com a vó (cozinha)")
	jog.pode_mover = false
	vovo.olhar(jog.global_position)
	await olhar(VO_FOGAO.x, 1.45, VO_FOGAO.y, 0.6)
	await ui.falar("Mateus", "Vó, ainda tá cedo pra dormir. Conta uma história? Daquelas que a senhora contava quando eu era pequeno.")
	vovo.tocar("Falando")
	await ui.falar("Vó", "História de assombração, cê quer dizer? Hum... E qual que cê quer ouvir?")
	var lenda: int = await ui.escolher(["A da mula sem cabeça", "A do corpo seco", "A da mulher de branco", "A do lobisomem que pede licença"])
	Estado.lenda = lenda   # a fase 2 usa (a vó revela que o Tião era o pai dela)
	var falas: Dictionary = JSON.parse_string(FileAccess.open("res://dados/falas.json", FileAccess.READ).get_as_text())
	var LL: Array = falas["lendas"][lenda]
	Estado.musica("mus_escuro", -34.0)
	for i in LL.size():
		Estado.musica_volume(lerpf(-34.0, -12.0, float(i + 1) / LL.size()))
		await ui.falar("Vó", LL[i])
	# o deboche... e o rádio começa a chiar sozinho
	vovo.tocar("Parado")
	await ui.falar("Mateus", "Ah, vó... Essas história aí é pra assustar criancinha. Pra menino num sair de casa de noite.")
	Estado.tocar("mus_tensao", null, -10.0)
	await esperar(1.4)
	_radio_chia()
	Estado.tremor = 0.4
	await esperar(0.5)
	await olhar(radio_casa[0], 1.75, radio_casa[1], 0.5)
	await pensar_w("...", 1.6)
	await esperar(1.2)
	radio_off()
	Estado.musica("noite", -18.0)
	await olhar(VO_FOGAO.x, 1.45, VO_FOGAO.y, 0.6)
	await ui.falar("Vó", "...")
	await conversa([
		["É o rádio velho, vó. Deve ser a pilha acabando.", [["Vó", "Pilha, né? ...Pode ser."]]],
		["Interferência. Deve ter caído um raio longe.", [["Vó", "Num tem uma nuvem no céu, Mateus."], ["Mateus", "Então é antena. Rádio velho é assim mesmo."]]],
		["Para de me olhar assim, vó. Foi coincidência.", [["Vó", "Coincidência... Seu bisavô também falava isso."]]],
	])
	await ui.falar("Vó", "Vai lá fora tomar um ar com seu vô, vai. Mas num demora não.")
	jog.pode_mover = true
	obj("Ver o céu lá fora, no terreiro")
	# basta sair da varanda pro terreiro
	var no_terreiro := func() -> bool:
		var pp := jog.global_position
		return not dentro(pp.x, pp.z) and pp.z > 6.7 and dist(0.5, 9.5) < 7
	await ate(no_terreiro)
	feito("Ver o céu lá fora, no terreiro")
	jog.pode_mover = false
	var p := jog.global_position
	await olhar(p.x - 4, 30, p.z + 20, 1.6)
	await pensar_w("Lá na cidade nem dá pra ver estrela assim.", 3.5)
	jog.pode_mover = true
	vo.olhar(jog.global_position)
	vo.tocar("Falando")
	await ui.falar("Vô", "Bonito, né? Aqui a noite é assim, só grilo e estrela. Aproveita, que amanhã cedo cê vai me ajudar na lida.")
	await ui.falar("Mateus", "Cedo quanto, vô?")
	await ui.falar("Vô", "Quando o galo cantar, uai.")
	await conversa([
		["Galo canta às cinco, vô!", [["Vô", "Então às cinco cê tá de pé. Boa noite, moço."]]],
		["Fechado, vô. Boa noite.", [["Vô", "Boa noite. E reza antes de dormir, viu?"]]],
		["Vô, que barulho é esse lá pro lado do mato?", [["Vô", "...Bicho do mato, uai. Vai dormir, que é tarde."]]],
	])
	vo.tocar("Parado")
	obj("Ir dormir (cama no quarto)")
	var cama := mundo.ponto("camaMateus")
	await act("Deitar na cama", cama.x, cama.y - 0.1, 1.9, 0.7, 0.6)
	feito("Ir dormir (cama no quarto)")
	await ui.fade(1, 1.5)
	luzes([])
	esconder(["vo", "vovo", "billy"])

## O rádio chia sozinho, aos trancos, e apaga (A.radioChiar)
func _radio_chia() -> void:
	if not is_instance_valid(_radio):
		return
	var r := _radio as AudioStreamPlayer3D
	for i in 10:
		if not is_instance_valid(r):
			return
		r.volume_db = randf_range(-30.0, -6.0)
		r.pitch_scale = randf_range(0.7, 1.3)
		await esperar(randf_range(0.12, 0.35))

## O Mateus no quarto tentando achar sinal (celularSemSinal do navegador)
func celular_sem_sinal() -> void:
	var q := mundo.ponto("quartoMeio")
	var cama := mundo.ponto("camaMateus")
	var comoda := mundo.ponto("comodaMateus")
	var jan: Dictionary = mundo.pontos["janelas"][6]   # quaL: janela do lado do quarto
	put(q.x, q.y, cama.x, cama.y)
	jog.pode_mover = true
	await ui.fade(0, 1)
	await pensar_w("Nem um tracinho de sinal... Em casa eu taria jogando com o pessoal agora.", 3.2)
	var conta := [0]
	var tarefa := ["Procurar sinal no celular pelo quarto (0/3)"]
	obj(tarefa[0])
	var marca := func():
		conta[0] += 1
		var novo := "Procurar sinal no celular pelo quarto (%d/3)" % conta[0]
		for o in Estado.objetivos:
			if o.txt == tarefa[0]:
				o.txt = novo
		tarefa[0] = novo
		Estado.objetivo_mudou.emit(Estado.objetivos)
	var lugares := [
		["Erguer o celular em cima da cama", cama, 0.7, ["Em cima da cama... nada. Nem subindo."]],
		["Encostar o celular na janela", Vector2(jan["x"] - 0.3, jan["z"]), 1.3, ["Um tracinho! Vai, vai, vai...", "...Sumiu. Claro."]],
		["Procurar sinal perto da cômoda", comoda, 0.9, ["Aqui também não. Essa roça é um buraco negro."]],
	]
	for l in lugares:
		_procura_sinal(l, marca)
	await ate(func(): return conta[0] >= 3)
	feito(tarefa[0])
	await pensar_w("Sem sinal, sem internet, sem nada. Esse fim de semana vai ser comprido...", 3.2)
	await pensar_w("Vou ver o que a vó tá fazendo lá na cozinha. Quem sabe ela tem alguma história pra contar.", 3.2)

func _procura_sinal(l: Array, marca: Callable) -> void:
	await act(l[0], l[1].x, l[1].y, 1.8, l[2], 0.4, 1.4)
	for t in l[3]:
		await pensar_w(t, 2.2)
	marca.call()
