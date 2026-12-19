extends Fase
## FASE 8: a casa do seu Osmair (domingo, 1h20), a casa do seu Roberto e a estrada do matadouro.
## Portada de f8(), f8Roberto(), vacaNoMato() e ataqueVaca() de referencia/index.html.
##
## A casa do Osmair, vazia: a mesa (a vela quente, a marca do livro na poeira), o retrato de casamento
## e a gaveta (o caderno dele) → descer o morro com o vô → a casa do Roberto: o bezerro, as galinhas,
## a porta arrancada → lá dentro: o Roberto atrás do sofá, a gravação da câmera no monitor, a munição
## debaixo da cama → a estrada do matadouro com o vô → a vaca no mato → o bicho mata a vaca e pega o vô.
##
## A gravação da câmera do Roberto é renderizada de verdade, do beiral (um SubViewport com outra câmera):
## o bicho e as galinhas da gravação ficam na camada 12 (só essa câmera vê), e o vô e as galinhas
## mortas de hoje na camada 13 (só a câmera do Mateus vê). Depois um shader deixa com cara de infravermelho.
##
## Simplificações: a porta inteira não aparece na gravação (só as pancadas, que estouram a imagem);
## o Roberto morto é o modelo dele deitado, sem os arranhões na camisa.

const OSM := Vector2(-27.5, -108)       # SPOT.osmair (a casa fica no alto do morro)
const Y_OSM := 11.07                    # o piso de tábuas da casa do Osmair
const ROB := Vector2(-50, -141)         # SPOT.roberto
const FX := -45.5                       # a frente (porta) da casa do Roberto: x = cx + 4,5
const MATAD := Vector2(-108, -121)      # SPOT.matadouro
const VO8 := Vector2(-88, -138.4)       # onde o vô cai (a fase 9A começa daqui)
const REC_L := 21.0                     # duração da gravação da câmera (s)
const CAM_REC := 1 << 11                # camada 12: só a câmera do Roberto vê
const SO_HOJE := 1 << 12                # camada 13: só a câmera do Mateus vê

var _hook: Callable                     # roda todo quadro (o G.hook do navegador)
var _rota: Array = []                   # o caminho do vô (N.voGun.path)
var _rota_vel := 2.0
var _rota_pausa := 7.0                  # o vô espera se o Mateus ficar mais longe que isso
var _vo_andando := false
var _lampada: OmniLight3D
var _pisca := 0.0
var _galho := 3.0
var _galho_on := false
# a gravação
var _sv: SubViewport
var _tela: MeshInstance3D
var _rec_t := 0.0
var _rec_on := false
var _rec_lobo: Node3D
var _rec_anim: AnimationPlayer
var _rec_gal: Array = []
var _rec_txt: Label
var _rec_rec: Label
var _rec_sem: ColorRect
var _cam_rec: Camera3D
var _mugidos := {}
var _cart: Node3D                       # a caixa de cartucho debaixo da cama
var _tranca := false
var _extras: Array[Node] = []           # coisas criadas aqui (somem no fim da fase)

# =====================================================================
func rodar() -> void:
	main.hora("madrugada")
	jog.cam.cull_mask &= ~CAM_REC
	await ui.card("Domingo, 1h20", "A casa do seu Osmair", 2.4)
	Estado.musica("mus_caixinha", -14.0)
	await _osmair()
	await _roberto()
	jog.pode_mover = true

func _process(dt: float) -> void:
	_vulto_tick(dt)
	if _hook.is_valid():
		_hook.call(dt)
	_anda_tick(dt)
	if _lampada:   # a lâmpada da varanda do Roberto piscando, falhando
		_pisca -= dt
		if _pisca < 0:
			_pisca = randf_range(0.05, 0.6)
			_lampada.light_energy = 1.2 if randf() > 0.3 else 0.06
	if _galho_on:   # galhos estalando no mato, em volta
		_galho -= dt
		if _galho < 0:
			_galho = randf_range(4, 8)
			var a := randf() * TAU
			Estado.tocar("pgw%d" % randi_range(0, 5), jog.global_position + Vector3(cos(a) * 14, 0.5, sin(a) * 14), -8.0)
	if _sv:
		_rec_tick(dt)

func _exit_tree() -> void:
	super()
	jog.cam.cull_mask |= CAM_REC
	for n in _extras:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(_lampada):
		_lampada.queue_free()

# ---------- o vô andando por um caminho, esperando o Mateus (N.voGun.path / paused) ----------
func _anda_vo(pts: Array, vel: float, pausa: float) -> void:
	_rota = pts.duplicate()
	_rota_vel = vel
	_rota_pausa = pausa

func _anda_tick(dt: float) -> void:
	var vo: NPC = _npcs.get("vo")
	if vo == null:
		return
	if _rota.is_empty():
		if _vo_andando:
			_vo_andando = false
			vo.tocar("Parado")
		return
	var q := vo.no.global_position
	if dist(q.x, q.z) > _rota_pausa:   # o Mateus ficou pra trás: espera
		if _vo_andando:
			_vo_andando = false
			vo.tocar("Parado")
			vo.olhar(jog.global_position)
		return
	var alvo: Vector2 = _rota[0]
	var d := alvo - Vector2(q.x, q.z)
	var passo := _rota_vel * dt
	if d.length() <= passo:
		_rota.pop_front()
		vo.no.global_position = Vector3(alvo.x, mundo.chao(alvo.x, alvo.y), alvo.y)
		return
	var n := Vector2(q.x, q.z) + d.normalized() * passo
	vo.no.global_position = Vector3(n.x, mundo.chao(n.x, n.y), n.y)
	vo.no.rotation.y = lerp_angle(vo.no.rotation.y, atan2(d.x, d.y), minf(1.0, dt * 8.0))
	if not _vo_andando:
		_vo_andando = true
		vo.tocar("Correndo" if _rota_vel > 2.2 else "Andando", 0.22, 0.9 if _rota_vel > 2.2 else 1.25)

## O robô de teste vai atrás do vô (o G.goal do navegador)
func _bot_atras_vo() -> void:
	if not Estado.has_meta("bot"):
		return
	var q := npc("vo").no.global_position
	var p := Vector2(q.x + 1.6, q.z - 1.2)
	if dist(p.x, p.y) > 3.0:
		jog.global_position = Vector3(p.x, mundo.chao(p.x, p.y) + 0.05, p.y)

func _bot_vai(x: float, z: float) -> void:
	if Estado.has_meta("bot"):
		jog.global_position = Vector3(x, mundo.chao(x, z) + 0.05, z)

## Põe uma camada de render em todos os pedaços visíveis de um nó
func _camada(raiz: Node, bits: int) -> void:
	if raiz is VisualInstance3D:
		(raiz as VisualInstance3D).layers = bits
	for c in raiz.get_children():
		_camada(c, bits)

# =====================================================================
# CORTE 1: a casa do Osmair, vazia
func _osmair() -> void:
	var ox := OSM.x
	var oz := OSM.y
	mundo.porta("osmair", true, 0.0)
	luzes([])
	var velas := [luz_temp(Vector3(ox - 2.2, Y_OSM + 1.0, oz + 3.0), Color(1.0, 0.6, 0.23), 1.4, 5.0, 0.0),
		luz_temp(Vector3(ox + 0.1, Y_OSM + 0.35, oz + 1.2), Color(1.0, 0.56, 0.2), 1.0, 4.0, 0.0)]
	# o livro vermelho sumiu: só ficou a marca dele na poeira
	var livro := instancia("livro_maligno")
	var lp := Vector3(-29.75, Y_OSM - 0.3, -104.98)
	if livro:
		lp = livro.global_position
		livro.visible = false
	var marca := Node3D.new()
	mundo.add_child(marca)
	marca.global_position = lp + Vector3(0, 0.004, 0)
	marca.rotation.y = 0.3
	for par in [[Vector3(0.72, 0.004, 0.58), Color(0.54, 0.51, 0.45), 0.0], [Vector3(0.42, 0.004, 0.32), Color(0.23, 0.15, 0.09), 0.004]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = par[0]
		m.mesh = b
		m.material_override = _mat(par[1], 0.95)
		marca.add_child(m)
		m.position.y = par[2]
	# o retrato de casamento na parede
	var retrato := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.68, 0.77)
	retrato.mesh = q
	var mr := StandardMaterial3D.new()
	mr.albedo_texture = load("res://assets/img/retrato_osmair.jpg")
	mr.albedo_color = Color(0.8, 0.8, 0.8)
	retrato.material_override = mr
	mundo.add_child(retrato)
	retrato.global_position = Vector3(ox + 1.4, Y_OSM + 1.26, oz - 3.43)
	var vo := npc("vo")
	_camada(vo.no, 1 | SO_HOJE)
	vo.por(ox + 6.2, oz + 1.2, Vector2(ox + 4, oz - 0.5))
	vo.tocar("Parado")
	put(ox + 6.6, oz - 0.6, ox + 4, oz - 0.5)
	jog.lanterna.visible = true
	await ui.fade(0, 1.2)
	Estado.tocar("porta_range", Vector3(ox + 4.05, Y_OSM + 1, oz - 0.5), -4.0)
	await ui.falar("Vô", "A porta tá aberta... Osmair? Ô, Osmair!")
	await esperar(0.8)
	Estado.tocar("pgw2", Vector3(ox - 8, Y_OSM, oz + 6), -10.0)
	await esperar(0.6)
	await ui.falar("Vô", "Ninguém. Entra, olha e sai. Eu fico aqui na porta vigiando.")
	get_tree().create_timer(2.5).timeout.connect(func():
		if is_instance_valid(retrato) and retrato.visible:
			pensar("A mesa... aquele quadro na parede... a gaveta. Bora olhar tudo.", 3.2))
	var mesa := Vector2(ox - 2.2, oz + 3.05)
	var falta := {"n": 3}
	var titulo := "Procurar pistas na casa do seu Osmair (3)"
	obj(titulo)
	var um := func():
		Estado.renomear_objetivo("Procurar pistas na casa do seu Osmair (%d)" % falta.n, "Procurar pistas na casa do seu Osmair (%d)" % (falta.n - 1))
		falta.n -= 1
	var pistas := func(qual: int) -> void:
		match qual:
			0:
				await act("Olhar a mesa", mesa.x, mesa.y, 2.3, Y_OSM + 0.85, 0.35)
				await pensar_w("A vela ainda tá quente. Ele saiu faz pouco tempo.", 2.8)
				await pensar_w("E o livro vermelho sumiu. Só ficou a marca dele na poeira.", 3.0)
			1:
				await act("Olhar o retrato na parede", ox + 1.4, oz - 3.3, 3.2, Y_OSM + 1.3, 0.45)
				await pensar_w("Um retrato de casamento. \"Osmair e Zilda, 1979\". Ele tá sorrindo... parece outra pessoa.", 3.6)
			2:
				await act("Abrir a gaveta da mesa", mesa.x + 0.3, mesa.y - 0.2, 2.3, Y_OSM + 0.7, 0.3, 0.6)
				Estado.tocar("chave", null, -12.0)
				var pode := jog.pode_mover
				jog.pode_mover = false
				await ui.mostrar_papel("O caderno do seu Osmair", "Achado na gaveta da mesa, escrito a caneta preta, com a letra tremida.\n\nFala da roda no matadouro velho, das peças de roupa do avesso espalhadas pelas salas, do Lucas... e do seu Roberto, o único com munição pra parar ele.", "Diário do seu Osmair", load("res://assets/img/caderno_osmair.jpg"))
				jog.pode_mover = pode
		um.call()
	for k in 3:
		pistas.call(k)
	await ate(func(): return falta.n <= 0)
	feito("Procurar pistas na casa do seu Osmair (0)")
	jog.pode_mover = false
	await pensar_w("O matadouro velho... O Lucas tá lá. Ele vai usar o Lucas!", 3.0)
	await pensar_w("E o seu Roberto... Ele ia na casa do seu Roberto antes. Por causa da munição.", 3.2)
	vo.por(ox + 3.2, oz + 0.6, Vector2(jog.global_position.x, jog.global_position.z))
	vo.no.global_position.y = Y_OSM
	await olhar(vo.no.global_position.x, Y_OSM + 1.5, vo.no.global_position.z, 0.6)
	await ui.falar("Mateus", "Vô! Tá escrito aqui! Ele levou o Lucas pro matadouro velho. O Lucas é o sacrifício!")
	await diz(vo, "Vô", "...Deixa eu ver isso. Meu Deus do céu, Osmair. O que cê fez com a sua alma...")
	await ui.falar("Mateus", "E olha aqui, vô: ele escreveu que ia na casa do seu Roberto dar um jeito nele. Por causa dos cartucho.")
	await diz(vo, "Vô", "O Roberto... Ele é o único por aqui que tem munição. O Osmair sabe disso.")
	await diz(vo, "Vô", "Então a gente vai pra lá agora. Ver se o Roberto tá bem, e pegar os cartucho antes que seja tarde.")
	await conversa([
		["As roupas dele tão lá dentro, vô. Cinco peças. A gente desvira e acabou.", [["Vô", "Se fosse fácil assim... Mas é isso. É o único jeito."]]],
		["O senhor sabia que era ele, num sabia?", [["Vô", "Desconfiava, Mateus. E Deus me perdoe, mas preferi num saber."]]],
		["Vamo agora, vô! Num dá tempo de pegar munição!", [["Vô", "Dá sim. A casa do Roberto fica no caminho. Com três tiro a gente num chega nem na porta do matadouro."]]],
	])
	await diz(vo, "Vô", "Vamo. A casa do Roberto é logo ali embaixo, descendo o morro.")
	# sem corte: os dois saem da casa do Osmair e descem o morro a pé até a casa do Roberto
	jog.pode_mover = true
	Estado.musica("mus_vento", -10.0)
	obj("Descer o morro com o vô até a casa do seu Roberto")
	_anda_vo([Vector2(ox + 3.6, oz - 0.5), Vector2(ox + 5.3, oz - 0.5), Vector2(ox + 5.4, oz - 4.6), Vector2(ox + 4.2, oz - 13),
		Vector2(ox + 2, oz - 23), Vector2(ox - 0.5, oz - 33), Vector2(ox - 1, oz - 43.5), Vector2(-35.2, -153.6)], 2.0, 7.0)
	# sem passar na frente do vô: o Mateus não entra no terreiro do Roberto antes dele
	limite = func(x: float, z: float) -> bool:
		var q2 := npc("vo").no.global_position
		return Vector2(x - ROB.x - 1.5, z - ROB.y).length() > 9.5 or Vector2(q2.x - ROB.x - 1.5, q2.z - ROB.y).length() < 8.5
	limite_msg = "Tenho que esperar meu vô ir comigo."
	_galho_on = true
	var fecha := func():   # longe da casa do Osmair: ela volta a ficar fechada
		retrato.queue_free()
		marca.queue_free()
		mundo.porta("osmair", false, 0.0)
		for l in velas:
			if is_instance_valid(l):
				l.queue_free()
	var fechou := {"v": false}
	_hook = func(_dt: float):
		if not fechou.v and dist(ox, oz) > 9:
			fechou.v = true
			fecha.call()
		_bot_atras_vo()
	await ate(func(): return npc("vo").no.global_position.z < oz - 20)
	await diz(vo, "Vô", "Cuidado aí, que o morro é escorregadio. Desce de lado.")
	await ate(func(): return _rota.is_empty() and dist(-35.2, -153.6) < 7)
	if not fechou.v:
		fecha.call()
	_hook = Callable()
	feito("Descer o morro com o vô até a casa do seu Roberto")
	jog.pode_mover = false

func diz(p: NPC, nome: String, txt: String) -> void:
	p.tocar("Falando")
	await ui.falar(nome, txt)
	p.tocar("Parado")

# =====================================================================
# CORTE 2: a casa do seu Roberto (e a estrada até o matadouro)
func _roberto() -> void:
	var rx := ROB.x
	var rz := ROB.y
	var porta := Vector2(FX, rz)
	var varanda := Vector2(FX + 1.7, rz)
	var vo := npc("vo")
	_lampada = luz_temp(Vector3(rx + 5.4, 2.2, rz), Color(1.0, 0.78, 0.42), 1.2, 9.0, 0.0)
	var luz_tela := luz_temp(Vector3(rx + 0.65, 1.15, rz - 2.6), Color(0.32, 0.42, 0.55), 0.8, 3.0, 0.0)
	_extras.append(luz_tela)
	_rec_cria()
	vo.por(-35.2, -153.6, Vector2(-44, -150.5))
	await olhar(-44, 1.6, -150.5, 0.9)
	await diz(vo, "Vô", "Ali. A casa do Roberto. A luz da varanda tá acesa... Roberto! Ô, Roberto!")
	await esperar(1.2)
	await pensar_w("Ninguém responde. Só a lâmpada piscando.", 2.6)
	jog.pode_mover = true
	var chegou := {"v": false}
	limite = func(x: float, z: float) -> bool:
		var q2 := npc("vo").no.global_position
		return Vector2(x - rx - 1.5, z - rz).length() > 9.5 or chegou.v or Vector2(q2.x - rx - 1.5, q2.z - rz).length() < 8.5
	var alvo_vo := Vector2(varanda.x + 2.8, rz - 1.6)
	_anda_vo([Vector2(-44, -150.4), Vector2(-42.6, -145.4), alvo_vo], 2.4, 99.0)
	_hook = func(_dt: float):
		if _rota.is_empty():
			chegou.v = true
	obj("Chegar na casa do seu Roberto")
	await ate(func():
		if chegou.v:
			_bot_vai(varanda.x + 2.2, rz - 0.8)
		var q2 := vo.no.global_position
		return dist(varanda.x + 2.2, rz - 0.6) < 5 and Vector2(q2.x, q2.z).distance_to(alvo_vo) < 2.5)
	feito("Chegar na casa do seu Roberto")
	_hook = Callable()
	limite = Callable()
	await diz(vo, "Vô", "Que cheiro de carniça... Ô, Mateus, olha isso aqui no terreiro.")
	# três tarefas; a porta fica bloqueada até olhar as três
	mundo.solido(944, true)
	_tranca = true
	var avisou := {"t": 0.0}
	_hook = func(dt: float):
		avisou.t -= dt
		if _tranca and avisou.t <= 0 and dist(porta.x + 0.5, porta.y) < 0.9:
			avisou.t = 6.0
			pensar("Antes de entrar... deixa eu ver o que aconteceu aqui fora.", 2.6)
	var bez := Vector2(FX + 5.5, rz - 6)
	var falta := {"n": 3}
	var olha := func(k: int) -> void:
		match k:
			0:
				obj("Olhar o bezerro morto (beira da estrada)")
				await act("Olhar o bezerro morto", bez.x, bez.y, 4.5, 0.4, 0.8)
				await pensar_w("Um bezerro... rasgado igualzinho o do seu Antônio.", 3.0)
				feito("Olhar o bezerro morto (beira da estrada)")
			1:
				obj("Olhar as galinhas mortas (terreiro)")
				await act("Olhar as galinhas mortas", -43.3, -139.5, 3.5, 0.2, 0.6)
				await pensar_w("As galinhas dele, todas mortas. Pena pra todo lado.", 3.0)
				feito("Olhar as galinhas mortas (terreiro)")
			2:
				obj("Olhar a porta arrancada")
				await act("Olhar a porta arrancada", porta.x + 0.3, porta.y, 3.0, 1.2, 0.6)
				await pensar_w("A porta foi arrancada... Olha essas marcas de unha na madeira.", 3.2)
				feito("Olhar a porta arrancada")
		falta.n -= 1
	for k in 3:
		olha.call(k)
	await ate(func(): return falta.n <= 0)
	mundo.solido(944, false)
	_tranca = false
	_hook = Callable()
	await diz(vo, "Vô", "Fica atrás de mim. E se eu mandar correr, cê corre.")
	_anda_vo([Vector2(porta.x + 0.9, rz), Vector2(porta.x - 0.7, rz), Vector2(porta.x - 0.9, rz - 0.95)], 1.1, 99.0)
	obj("Entrar na casa do seu Roberto")
	await ate(func():
		_bot_vai(porta.x - 0.8, rz - 0.3)
		var p := jog.global_position
		return p.x < porta.x - 0.4 and absf(p.z - rz) < 3.4)
	feito("Entrar na casa do seu Roberto")
	Estado.musica("mus_casa", -10.0)
	get_tree().create_timer(5.5).timeout.connect(func():   # o telefone do Roberto toca... e ninguém vai atender
		if is_inside_tree():
			_telefone_toca(Vector3(rx - 0.6, 0.8, rz - 2.15), 3))
	await pensar_w("Tudo revirado. E esse rastro escuro no chão... vai até atrás do sofá.", 3.2)
	obj("Procurar a munição do seu Roberto")
	# a caixa de cartucho fica escondida debaixo da cama do quarto
	for c in instancias("cartucho"):
		c.visible = false
	_cart = _caixa_cartucho(Vector3(rx - 2.62, 0.03, rz - 2.0), 0.7)
	var dica := {"on": true}
	get_tree().create_timer(45.0).timeout.connect(func():
		if is_inside_tree() and dica.on:
			pensar("Munição... O seu Roberto guardava as coisa dele no quarto. Será que tá lá?", 3.2))
	var sofa := Vector2(rx + 0.6, rz + 2.4)
	var ex := rx + 1.0
	var ez := rz - 3.5 + 0.32
	var tela := Vector2(ex - 0.35, ez + 0.2)
	var feitos := {"n": 0}
	var acha := func(k: int) -> void:
		match k:
			0:
				await act("Olhar atrás do sofá", sofa.x, sofa.y + 0.3, 2.2, 0.4, 0.4)
				await _corpo_roberto(vo)
			1:
				await act("Olhar o monitor", tela.x, tela.y + 0.4, 2.3, 0.95, 0.3)
				await _gravacao(tela)
			2:
				await act("Olhar debaixo da cama", rx - 2.62, rz - 2.0, 2.3, 0.12, 0.45)
				jog.pode_mover = false
				await olhar(rx - 2.62, 0.06, rz - 2.0, 0.6)
				await pensar_w("Debaixo da cama... tem uma caixa.", 2.0)
				_cart.visible = false
				dica.on = false
				Estado.tocar("chave", null, -10.0)
				await pensar_w("Uma caixa de cartucho, quase cheia.", 2.4)
				jog.pode_mover = true
		feitos.n += 1
	for k in 3:
		acha.call(k)
	await ate(func(): return feitos.n >= 3)
	feito("Procurar a munição do seu Roberto")
	_rec_desliga()
	# o vô fica vigiando na porta; o Mateus vai até lá entregar a munição
	var pv := Vector2(porta.x - 0.9, rz - 0.95)
	vo.por(pv.x, pv.y, _pp())
	obj("Levar a munição pro vô (na porta)")
	await ate(func():
		_bot_vai(pv.x - 1.2, pv.y + 0.4)
		return dist(pv.x, pv.y) < 2.0)
	feito("Levar a munição pro vô (na porta)")
	jog.pode_mover = false
	vo.olhar(jog.global_position)
	await olhar(pv.x, 1.5, pv.y, 0.5)
	await ui.falar("Mateus", "Achei os cartuchos, vô...")
	Estado.tocar("chave", null, -8.0, 0.7)
	await esperar(0.25)
	Estado.tocar("chave", null, -8.0, 0.55)
	await diz(vo, "Vô", "Doze tiro. Agora sim. Agora a gente tem uma chance.")
	await esperar(0.6)
	Estado.tocar("uivo", Vector3(MATAD.x, 4, MATAD.y), 6.0)
	await esperar(2.4)
	await diz(vo, "Vô", "...Veio lá do matadouro. Vamo, antes que seja tarde.")
	Estado.musica("mus_vento", -10.0)
	jog.pode_mover = true
	if is_instance_valid(_lampada):
		_lampada.queue_free()
	_lampada = null
	luz_tela.visible = false
	await _estrada(porta, varanda)

func _pp() -> Vector2:
	return Vector2(jog.global_position.x, jog.global_position.z)

## O telefone do Roberto tocando (A.telToca)
func _telefone_toca(p: Vector3, vezes: int) -> void:
	for k in vezes:
		if not is_inside_tree():
			return
		Estado.tocar("tel_toca", p, -4.0)
		await esperar(3.0)

## A caixinha verde de cartuchos, com uns cartuchos soltos do lado
func _caixa_cartucho(p: Vector3, ry: float) -> Node3D:
	var raiz := Node3D.new()
	mundo.add_child(raiz)
	raiz.global_position = p
	raiz.rotation.y = ry
	var cx := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.2, 0.09, 0.12)
	cx.mesh = b
	cx.material_override = _mat(Color(0.16, 0.35, 0.16), 0.8)
	raiz.add_child(cx)
	cx.position.y = 0.045
	for k in 3:
		var c := mundo.criar("cartucho", Vector3.ZERO) as Node3D
		if c:
			c.reparent(raiz, false)
			c.position = Vector3(0.16 + k * 0.05, 0.01, 0.02 - (k % 2) * 0.05)
			c.rotation.z = PI / 2
	_extras.append(raiz)
	return raiz

# ---------- atrás do sofá ----------
func _corpo_roberto(vo: NPC) -> void:
	var rx := ROB.x
	var rz := ROB.y
	jog.pode_mover = false
	# o Roberto: o modelo dele já fica no mapa, deitado atrás do sofá
	var rob := instancia("roberto_hd")
	if rob:
		rob.visible = true
		var ap := rob.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap and ap.has_animation("Desmaiado"):
			ap.play("Desmaiado", 0.0)
			ap.seek(0.9, true)
			ap.pause()
	await ui.fade(0.6, 0.25)
	put(rx - 0.9, rz + 2.85, rx + 0.6, rz + 2.8)
	jog.cam.rotation.x = -0.5
	ui.fade(0, 0.3)
	await olhar(rx + 0.6, 0.05, rz + 2.8, 0.8)
	Estado.tocar("coracao", null, -6.0)
	Estado.musica("mus_golpe", -6.0)
	await pensar_w("É ele... Todo arranhado. Marca de unha no peito, no braço..." if rob else "Uma bota... e uma mão.", 2.6)
	jog.pode_mover = true
	await ui.falar("Mateus", "Vô... É o seu Roberto.")
	await diz(vo, "Vô", "Num olha, menino. Num olha. ...Descansa em paz, Roberto. Que Deus te receba.")
	# o Mateus sente a morte do seu Roberto
	jog.pode_mover = false
	await ui.falar("Mateus", "(a voz falhando) Ontem ele tava lá na varanda, vô... mostrando o vídeo da câmera dele...")
	await ui.falar("Mateus", "Ele num merecia isso. Ninguém merece morrer assim, sozinho...")
	await diz(vo, "Vô", "Eu sei, meu filho. Eu sei. A gente chora ele depois, com calma.")
	await diz(vo, "Vô", "Agora enxuga esse olho. Se a gente num achar a munição dele, o Lucas vai ser o próximo.")
	jog.pode_mover = true

# ---------- o monitor: a gravação de ontem ----------
func _gravacao(tela: Vector2) -> void:
	jog.pode_mover = false
	_rec_t = 0.0
	_rec_on = true
	await olhar(tela.x, 0.98, tela.y, 0.8)
	await pensar_w("A câmera dele... O gravador ainda tá passando a gravação de ontem.", 3.0)
	var tv := func(t: float) -> void:
		await ate(func(): return _rec_t > t)
	await tv.call(3.6)
	Estado.tocar("coracao", null, -10.0)
	await pensar_w("Ali... vindo de quatro pelo terreiro. As galinhas...", 2.2)
	await tv.call(8.1)
	await pensar_w("Ele ficou de pé... na porta. Olhou pra câmera?!", 2.0)
	await tv.call(9.2)
	Estado.tremor = 0.3
	await tv.call(11.0)
	await pensar_w("Ele arrombou a porta... e entrou.", 2.2)
	await tv.call(14.6)
	Estado.tocar("coracao", null, -4.0)
	await pensar_w("Saiu... Tá vindo... tá vindo pra câmera...", 2.0)
	await tv.call(17.6)
	Estado.tremor = 0.45
	Estado.tocar("js_novo", null, -10.0)
	await tv.call(18.7)
	await pensar_w("...E aí cortou. Sem sinal.", 2.4)
	jog.pode_mover = true

# ---------- a gravação de verdade: a cena renderizada da câmera do beiral (cctv3D/recPose) ----------
const IR_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform sampler2D tela : source_color, filter_linear;
uniform float chiado = 0.0;
uniform float pan = 0.0;
uniform float semente = 0.0;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + semente) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	if (chiado > 0.5 && mod(floor(uv.y * 18.0), 2.0) > 0.5) uv.x += (rnd(vec2(floor(uv.y * 18.0), 1.0)) - 0.5) * 0.1;
	vec3 c = texture(tela, uv).rgb;
	float v = dot(c, vec3(0.3, 0.59, 0.11));
	v = pow(v, 0.75) * 1.06;
	vec2 d = UV - 0.5;
	v *= 1.0 - dot(d, d) * 1.3;
	float r = rnd(floor(UV * vec2(192.0, 144.0)));
	v = v * (1.0 - chiado) + r * chiado + (r - 0.5) * 0.13 + pan;
	if (mod(floor(UV.y * 144.0), 3.0) < 1.0) v *= 0.86;
	ALBEDO = vec3(v * 0.86, v, v * 0.84);
}
"""

func _rec_cria() -> void:
	var rx := ROB.x
	var rz := ROB.y
	_sv = SubViewport.new()
	_sv.size = Vector2i(192, 144)
	_sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sv)
	_cam_rec = Camera3D.new()
	_cam_rec.cull_mask = 0xFFFFF & ~SO_HOJE
	_cam_rec.fov = 70.0
	var env := Environment.new()   # a luz "infravermelha": tudo cinza, sem céu, sem neblina
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.7)
	env.ambient_light_energy = 0.9
	_cam_rec.environment = env
	_sv.add_child(_cam_rec)
	var cp := Vector3(FX + 2.7, 2.7, rz - 4.0)
	_cam_rec.global_position = cp
	_cam_rec.look_at(Vector3(FX + 0.6, 0.4, rz + 1.6))
	_cam_rec.current = true
	# o texto da câmera
	_rec_txt = _rec_label(Vector2(4, 1), "CAM 01")
	var hora := _rec_label(Vector2(110, 1), "")
	hora.name = "hora"
	_rec_rec = _rec_label(Vector2(4, 128), "● REC")
	_rec_rec.add_theme_color_override("font_color", Color(0.9, 0.15, 0.15))
	_rec_label(Vector2(170, 128), "IR")
	_rec_sem = ColorRect.new()
	_rec_sem.color = Color.BLACK
	_rec_sem.size = Vector2(192, 144)
	_rec_sem.visible = false
	_sv.add_child(_rec_sem)
	var sem := Label.new()
	sem.text = "SEM SINAL"
	sem.add_theme_font_size_override("font_size", 16)
	sem.size = Vector2(192, 144)
	sem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sem.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rec_sem.add_child(sem)
	# a tela do monitor de tubo
	var ex := rx + 1.0
	var ez := rz - 3.5 + 0.32
	_tela = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.36, 0.27)
	_tela.mesh = q
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = IR_SHADER
	sm.shader = sh
	sm.set_shader_parameter("tela", _sv.get_texture())
	_tela.material_override = sm
	_tela.layers = 1 | SO_HOJE
	mundo.add_child(_tela)
	_tela.global_position = Vector3(ex - 0.35, 0.99, ez + 0.19)   # (no navegador o quadro é medido do pé: 0,855 + metade da altura)
	_extras.append(_tela)
	# o bicho da gravação (só essa câmera vê)
	_rec_lobo = mundo.criar("lobisomem_hd", Vector3(0, -50, 0)) as Node3D
	_camada(_rec_lobo, CAM_REC)
	_rec_anim = _rec_lobo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_extras.append(_rec_lobo)
	# as galinhas vivas da gravação
	var gps := [Vector2(-43.0, -139.2), Vector2(-43.8, -138.4), Vector2(-42.4, -140.1), Vector2(-44.2, -139.9), Vector2(-42.9, -137.9)]
	for k in gps.size():
		var g := mundo.criar("galinha", Vector3(gps[k].x, 0, gps[k].y), k * 1.3) as Node3D
		g.scale = Vector3.ONE * 1.2
		_camada(g, CAM_REC)
		var ga := g.find_child("AnimationPlayer", true, false) as AnimationPlayer
		_rec_gal.append({"n": g, "a": ga, "p0": gps[k], "k": k})
		_extras.append(g)
	# as galinhas mortas de hoje não aparecem na gravação
	for g in instancias("galinha"):
		var gp := (g as Node3D).global_position
		if Vector2(gp.x, gp.z).distance_to(ROB) < 15:
			_camada(g, 1 | SO_HOJE)
	_rec_pose(0.0, 0.0)

func _rec_label(p: Vector2, t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.position = p
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color(0.91, 0.93, 0.9))
	_sv.add_child(l)
	return l

func _rec_desliga() -> void:
	_rec_on = false
	if _sv:
		_sv.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _rec_tick(dt: float) -> void:
	var perto := dist(_tela.global_position.x, _tela.global_position.z) < 7.0 and jog.global_position.x < FX
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if perto else SubViewport.UPDATE_DISABLED
	if not perto:
		return
	_rec_t += dt
	var T := fmod(_rec_t, REC_L)
	_rec_pose(T, dt)
	var sm := _tela.material_override as ShaderMaterial
	var chiado := 0.0
	if (T > 12.2 and T < 12.9) or T > 17.9:
		chiado = 0.85
	elif T > 17.5:
		chiado = 0.35
	var pan := 0.0
	for t in [9.2, 9.8, 10.4, 10.8]:
		if T >= t + 0.25 and T < t + 0.37:
			pan = 0.27
	sm.set_shader_parameter("chiado", chiado)
	sm.set_shader_parameter("pan", pan)
	sm.set_shader_parameter("semente", randf() * 100.0)
	(_sv.get_node("hora") as Label).text = "SAB 23:47:%02d" % ((31 + int(T)) % 60)
	_rec_rec.visible = int(_rec_t * 2) % 2 == 1
	_rec_sem.visible = T >= 18.3
	if T >= 18.3 and T < 18.6:
		sm.set_shader_parameter("chiado", 1.0)
		_rec_sem.visible = false

func _ss(T: float, a: float, b: float) -> float:
	return clampf((T - a) / (b - a), 0.0, 1.0)

func _ranim(nome: String, vel := 1.0, uma_vez := false) -> void:
	if _rec_anim == null or not _rec_anim.has_animation(nome):
		return
	if _rec_anim.assigned_animation != nome:
		_rec_anim.play(nome, 0.15, vel)
		if uma_vez:
			_rec_anim.get_animation(nome).loop_mode = Animation.LOOP_NONE
	_rec_anim.speed_scale = 1.0

## Linha do tempo da gravação (s): 0-3 galinhas ciscando · 3 o bicho chega de quatro pela esquerda e espanta
## as galinhas · 6 vai até a porta · 8 fica de pé · 8,6 olha pra câmera · 9,2/9,8/10,4 três pancadas ·
## 10,8 a porta voa · 11-12 entra · 12,2 chiado · 14,5 sai e vem até debaixo da câmera · 16,6 encara · 17,5 pula nela
func _rec_pose(T: float, _dt: float) -> void:
	var rz := ROB.y
	var cp := _cam_rec.global_position
	var P0 := Vector2(-37.0, -136.2)
	var P1 := Vector2(-42.6, -139.0)
	var P2 := Vector2(FX + 0.75, rz + 0.1)
	var P3 := Vector2(FX - 1.2, rz + 0.05)
	var P4 := Vector2(FX + 0.9, rz - 2.5)
	var pos = null
	var yaw := 0.0
	var ys := 0.0
	if T < 3:
		pos = null
	elif T < 5.2:
		pos = P0.lerp(P1, _ss(T, 3, 5.2))
		yaw = atan2(P1.x - P0.x, P1.y - P0.y)
		_ranim("Correndo", 0.75)
	elif T < 6:
		pos = P1
		yaw = atan2(P1.x - P0.x, P1.y - P0.y) + sin(T * 3) * 0.3
		_ranim("Farejando")
	elif T < 8:
		pos = P1.lerp(P2, _ss(T, 6, 8))
		yaw = atan2(P2.x - P1.x, P2.y - P1.y)
		_ranim("Correndo", 0.45)
	elif T < 11:
		pos = P2
		yaw = -PI / 2
		if T < 8.6:
			_ranim("Levantar", 1.0, true)
		elif T < 9.1:
			_ranim("Parado")
			yaw = atan2(cp.x - P2.x, cp.z - P2.y)   # olha pra câmera
		elif T < 10.8:
			_ranim("Atacar", 1.6)
		else:
			_ranim("Ficar_de_quatro", 1.0, true)
	elif T < 12.2:
		pos = P2.lerp(P3, _ss(T, 11, 12.2))
		yaw = -PI / 2
		_ranim("Correndo", 0.5)
	elif T < 14.5:
		pos = null
	elif T < 16.5:
		pos = P3.lerp(P4, _ss(T, 14.5, 16.5))
		yaw = atan2(P4.x - P3.x, P4.y - P3.y)
		_ranim("Andando", 0.9)
	elif T < 17.5:
		pos = P4
		yaw = atan2(cp.x - P4.x, cp.z - P4.y)
		_ranim("Parado")
	elif T < 18.3:
		var u := _ss(T, 17.5, 18.0)
		pos = P4.lerp(Vector2(cp.x + 0.1, cp.z + 0.9), u)
		ys = u * 1.1
		yaw = atan2(cp.x - P4.x, cp.z - P4.y)
		_ranim("Atacar")
	_rec_lobo.visible = pos != null
	if pos != null:
		var pv: Vector2 = pos
		_rec_lobo.global_position = Vector3(pv.x, mundo.chao(pv.x, pv.y) + ys, pv.y)
		_rec_lobo.rotation.y = yaw
	# as galinhas: ciscando; quando o bicho chega, correm pra longe (duas somem: ele pegou)
	for c in _rec_gal:
		var k: int = c.k
		var p0: Vector2 = c.p0
		var fuga := _ss(T, 3.5 + k * 0.08, 5.0)
		var sumiu := (k == 1 or k == 3) and T > 4.7
		var a := atan2(p0.x - P0.x, p0.y - P0.y) + (k - 2) * 0.5
		var d := fuga * 7.0
		var g: Node3D = c.n
		g.visible = not sumiu and not (fuga >= 1.0)
		var gx := p0.x + sin(a) * d
		var gz := p0.y + cos(a) * d
		g.global_position = Vector3(gx, mundo.chao(gx, gz) + (absf(sin(T * 14 + k)) * 0.15 if fuga > 0 and fuga < 1 else 0.0), gz)
		var ga: AnimationPlayer = c.a
		if ga:
			var nome := "Correndo" if fuga > 0 else "Bicando"
			if ga.assigned_animation != nome and ga.has_animation(nome):
				ga.play(nome)
		if fuga > 0:
			g.rotation.y = a

# =====================================================================
# a estrada do matadouro
func _estrada(porta: Vector2, varanda: Vector2) -> void:
	var rz := ROB.y
	var vo := npc("vo")
	obj("Seguir o vô pela estrada do matadouro")
	# parede invisível: o Mateus não pode passar na frente do vô (nem chegar no matadouro antes da hora)
	limite = func(x: float, z: float) -> bool:
		return x > npc("vo").no.global_position.x - 2.5 or x > -46 or (absf(x - ROB.x) < 4.6 and absf(z - ROB.y) < 3.6)
	limite_msg = "Tenho que ficar perto do meu vô. Sozinho eu num vou."
	_anda_vo([Vector2(porta.x - 0.6, rz), Vector2(porta.x + 1.5, rz), Vector2(varanda.x + 1.9, rz), Vector2(varanda.x + 2.6, rz - 2.5),
		Vector2(-44, -149.5), Vector2(-51, -147.8), Vector2(-58, -145.4), Vector2(-68, -141.5), Vector2(-78, -139.4), Vector2(-84.5, -138.7), VO8], 2.0, 6.5)
	_hook = func(_dt: float): _bot_atras_vo()
	await ate(func(): return vo.no.global_position.x < -48)
	await conversa([
		["Vô... o senhor já viu um desses antes?", [["Vô", "Vi uma vez, moço. Faz quarenta anos. Nunca contei nem pra sua vó."]]],
		["O senhor acha que o Lucas ainda tá vivo?", [["Vô", "Acho. O caderno fala da roda e da hora certa. Ele tá guardando o menino pra isso."]]],
		["(ficar quieto e andar)", []],
	])
	var foto := "foto" in Estado.segredos
	if foto or "jornal" in Estado.segredos:
		await conversa([
			["Vô... eu vi uma foto no paiol. O senhor e o seu Osmair, novinhos." if foto else "Vô, eu achei aquele jornal de 84. Era o senhor, né? O J. Monteiro.", [
				["Vô", "...Era. Quaresma de oitenta e quatro. Eu atirei no bicho e ninguém acreditou. Só o Osmair."],
				["Vô", "Ele era meu compadre, Mateus. A gente caçava junto. Depois a Zilda morreu de febre... e ele foi se fechando."],
				["Vô", "Falava que nunca mais queria sentir medo de nada. Foi buscar consolo onde num devia."]]],
			["(deixar pra perguntar depois)", []],
		])
	await ate(func(): return vo.no.global_position.x < -56)
	var lua := luz_temp(Vector3(MATAD.x + 4, 10, MATAD.y - 13), Color(0.75, 0.8, 1.0), 2.5, 40.0, 9.0)   # a lua saindo de trás da nuvem
	jog.pode_mover = false
	await olhar(MATAD.x, 5, MATAD.y - 13, 1.1)
	await pensar_w("Lá está. O matadouro velho... o telhado caído, aqueles arcos escuros.", 3.2)
	await diz(vo, "Vô", "Faz trinta anos que ninguém mata boi ali. Agora mata outra coisa.")
	jog.pode_mover = true
	feito("Seguir o vô pela estrada do matadouro")
	await ate(func(): return _rota.is_empty())
	_hook = Callable()
	limite = Callable()
	_galho_on = false
	await ate(func():
		_bot_vai(VO8.x + 1.9, VO8.y + 1.4)
		return dist(VO8.x + 1.9, VO8.y + 1.4) < 2.6)
	if is_instance_valid(lua):
		lua.queue_free()
	# tensão: barulho no mato... sai só uma vaca... e o bicho pega a vaca e depois o vô
	Estado.musica("mus_tensao", -8.0)
	var vaca := await _vaca_no_mato(vo)
	await _ataque_vaca(vo, vaca)
	await ui.falar("Vô", "CORRE, MATEUS! ACHA AS ROUPAS E SALVA O LUCAS!")

func VO(dx: float, dz: float) -> Vector2:   # posições da cena da vaca, medidas a partir de onde o vô cai
	return VO8 + Vector2(dx, dz)

# ---------- o mugido (feito em código, como o A.moo do navegador) ----------
func _mugido(pos: Vector2, forte := 1.0, dor := false) -> void:
	var chave := "dor" if dor else "moo"
	if not _mugidos.has(chave):
		_mugidos[chave] = _gera_mugido(dor)
	var p := AudioStreamPlayer3D.new()
	p.stream = _mugidos[chave]
	p.volume_db = linear_to_db(forte) - 2.0
	p.unit_size = 8.0
	p.pitch_scale = randf_range(0.94, 1.06)
	mundo.add_child(p)
	p.global_position = Vector3(pos.x, mundo.chao(pos.x, pos.y) + 1.2, pos.y)
	p.finished.connect(p.queue_free)
	p.play()

func _gera_mugido(dor: bool) -> AudioStreamWAV:
	var taxa := 22050
	var dur := 1.5 if not dor else 1.1
	var n := int(taxa * dur)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	var fase_a := 0.0
	var f0 := 150.0 if dor else 118.0
	var f1 := 128.0 if dor else 92.0
	var ant := 0.0
	for i in n:
		var t := float(i) / taxa
		var u := t / dur
		var f := lerpf(f0, f1, u) * (1.0 + 0.02 * sin(t * (38.0 if dor else 9.0)))
		fase_a += f / taxa
		var s := 0.0
		for h in range(1, 11):   # um "serrote" com um formante perto dos 550 Hz (a boca da vaca)
			var fh := f * h
			var peso := (1.0 / h) * (0.4 + 1.6 * exp(-pow((fh - 550.0) / 260.0, 2.0)))
			s += sin(TAU * fase_a * h) * peso
		var env := minf(1.0, t / 0.14) * minf(1.0, (dur - t) / 0.45)
		s = s * env * 0.32
		ant = ant * 0.55 + s * 0.45   # um filtro passa-baixa simples
		var v := clampi(int(ant * 32767.0), -32768, 32767)
		dados.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = taxa
	w.stereo = false
	w.data = dados
	return w

# ---------- cena de tensão: mato mexendo, todo mundo olhando fixo... e sai uma vaca desgarrada ----------
func _vaca_no_mato(vo: NPC) -> Node3D:
	var b := VO(-6.4, -5.9)   # a moita de onde vem o barulho
	jog.pode_mover = false
	var pp := VO(2.1, -0.4)
	put(pp.x, pp.y, b.x, b.y)   # do lado do vô, pra enxergar a trilha à frente
	var fol := func(v: float):
		Estado.tocar("pgw%d" % randi_range(0, 5), Vector3(b.x, 0.5, b.y), linear_to_db(0.6 * v) - 2.0)
	fol.call(0.6)
	await esperar(0.8)
	var q := vo.no.global_position
	vo.por(q.x, q.z, b)
	await diz(vo, "Vô", "Psiu! ...Tá ouvindo isso?")
	await olhar(b.x, 0.9, b.y, 0.9)
	Estado.tremor = 0.15
	var hb := {"t": 0.0, "t0": Time.get_ticks_msec() / 1000.0}
	_hook = func(dt: float):   # o coração batendo cada vez mais rápido
		hb.t -= dt
		if hb.t <= 0:
			var k := minf(1.0, (Time.get_ticks_msec() / 1000.0 - hb.t0) / 6.0)
			Estado.tocar("coracao", null, -14.0 + k * 6.0)
			hb.t = lerpf(0.9, 0.45, k)
	for k in 4:
		fol.call(0.6 + k * 0.2)
		await esperar(randf_range(0.7, 1.1))
	await pensar_w("Tem alguma coisa vindo... Vindo pra cá.", 2.4)
	await diz(vo, "Vô", "Fica atrás de mim, Mateus. Num se mexe.")
	Estado.tocar("chave", null, -8.0, 0.6)   # o vô engatilha a espingarda
	await esperar(0.4)
	for k in 3:
		fol.call(1.2)
		await esperar(0.5)
	# sai a vaca
	var vaca := mundo.criar("vaca_nelore", Vector3(b.x + 0.6, mundo.chao(b.x + 0.6, b.y - 0.8), b.y - 0.8)) as Node3D
	_extras.append(vaca)
	var va := vaca.find_child("AnimationPlayer", true, false) as AnimationPlayer
	vaca.set_meta("ap", va)
	if va:
		va.play("Andando")
	fol.call(1.3)
	_mugido(b, 1.0)
	Estado.tremor = 0.4
	var vai := func(alvo: Vector2, vel: float) -> void:
		while true:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			var p := Vector2(vaca.global_position.x, vaca.global_position.z)
			var d := alvo - p
			seguir_olhar(vaca.global_position + Vector3(0, 0.9, 0), dt, 5.0)
			if d.length() < 0.15:
				return
			vaca.rotation.y = atan2(d.x, d.y)
			var n := p + d.normalized() * minf(d.length(), vel * dt)
			vaca.global_position = Vector3(n.x, mundo.chao(n.x, n.y), n.y)
	await vai.call(VO(-4.9, -4.2), 1.1)
	await vai.call(VO(-3.4, -2.6), 1.0)
	if va:
		va.play("Parado", 0.3)
	_hook = Callable()
	await ui.falar("Mateus", "Uma... vaca?")
	Estado.tocar("respira", null, -8.0)
	await esperar(0.4)
	await diz(vo, "Vô", "Ô, diacho... É a branquinha do Antônio, desgarrada. Quase que eu atiro na coitada.")
	await conversa([
		["Que susto, vô... Meu coração quase saiu pela boca.", [["Vô", "O meu também, menino. O meu também."]]],
		["(soltar o ar devagar)", [["Vô", "Respira, menino. Respira."]]],
		["Ela tá longe do pasto, vô. Por que será?", [["Vô", "...Bicho foge quando sente coisa ruim por perto."]]],
	])
	_mugido(VO(-3.4, -2.6), 0.8)
	# a vaca fica ali, pastando de novo, como se nada fosse
	if va:
		va.play("Pastando", 0.4)
	vaca.rotation.y = atan2(VO8.x - vaca.global_position.x, VO8.y - vaca.global_position.z)
	await esperar(1.2)
	return vaca

# ---------- o lobisomem surge atrás da vaca, mata a coitada e só então vai pra cima do vô ----------
func _ataque_vaca(vo: NPC, vaca: Node3D) -> void:
	var lobo := Lobo.criar(self, mundo, jog)
	var cp := Vector2(vaca.global_position.x, vaca.global_position.z)
	var va: AnimationPlayer = vaca.get_meta("ap")
	# de onde ele vem: do mato fechado, lá atrás e do lado da vaca
	var u := (cp - _pp()).normalized()
	var s := Vector2(-u.y, u.x)
	var o := cp + u * 9 + s * 6
	jog.pode_mover = false
	Estado.tocar("pgw3", Vector3(o.x, 0.5, o.y), 0.0)
	await esperar(0.9)
	if va:
		va.play("Assustada", 0.2)
	_mugido(cp, 1.1)
	await esperar(0.5)
	# ele sai correndo do mato, de quatro, direto pra cima da vaca
	var luz := luz_temp(Vector3(cp.x - 0.4, 2.8, cp.y - 0.6), Color(0.75, 0.72, 0.85), 3.2, 11.0, 0.0)   # luar forte em cima da cena
	lobo.por(o.x, o.y, 0.0, "crawl")
	lobo.virar(cp.x, cp.y)
	for k in 3:
		Estado.tocar("pgw%d" % randi_range(0, 5), Vector3(o.x - u.x * k * 2, 0.5, o.y - u.y * k * 2), 2.0)
		await esperar(0.22)
	lobo.rosnar(1.2)
	var f := cp + u * 2.3 + s * 1.2
	_hook = func(dt: float): seguir_olhar(Vector3(lobo.x, 0.9, lobo.z), dt, 10.0)
	await lobo.ir(f.x, f.y, 9.5, "crawl")
	_hook = Callable()
	# JUMPSCARE: o bote em cima da vaca
	await olhar(cp.x, 1.1, cp.y, 0.06)
	Estado.tocar("js_novo", null, 0.0)
	Estado.tocar("ataque%d" % randi_range(0, 2), Vector3(cp.x, 1, cp.y), 2.0)
	fov_soco(0.3, 0.12)
	vermelho(0.5, 0.35)
	Estado.tremor = 1.3
	await lobo.ir(cp.x + u.x * 0.6 + s.x * 0.3, cp.y + u.y * 0.6 + s.y * 0.3, 11.0, "lunge")
	lobo.pose = "jumpscare"
	_mugido(cp, 1.3, true)
	Estado.tocar("snarl%d" % randi_range(0, 2), Vector3(cp.x, 1, cp.y), 0.0)
	Estado.tremor = 1.1
	# a vaca tomba de lado
	if va:
		va.play("Deitada", 0.15)
	var yaw := atan2(VO8.x - cp.x, VO8.y - cp.y)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		vaca.global_transform.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, k * 1.35)
		vaca.global_position.y = mundo.chao(cp.x, cp.y) + k * 0.12, 0.0, 1.0, 0.55)
	await ui.falar("Mateus", "NÃO! A VACA!")
	# ele crava os dentes e rosna em cima dela
	lobo.por(cp.x - 0.9, cp.y - 0.5, 0.0, "sniff")
	lobo.virar(cp.x, cp.y)
	for k in 3:
		Estado.tocar("snarl%d" % randi_range(0, 2), Vector3(cp.x, 1, cp.y), -2.0)
		Estado.tremor = 0.35
		await esperar(0.55)
	_mugido(cp, 0.5, true)
	await esperar(0.6)
	await ui.falar("Vô", "Meu Deus do céu... Fica atrás de mim, Mateus.")
	# ele levanta a cabeça devagar... e olha pra eles
	lobo.pose = "stand"
	lobo.virar(VO8.x, VO8.y)
	lobo.rosnar(1.2)
	await olhar(lobo.x, 2.0, lobo.z, 0.5)
	await esperar(0.9)
	lobo.rugir(1.3)
	Estado.tremor = 0.9
	await esperar(0.8)
	_hook = func(dt: float):
		seguir_olhar(Vector3(lobo.x, 1.4, lobo.z), dt, 10.0)
		luz.global_position = Vector3(lobo.x + 0.4, 2.8, lobo.z + 0.8)
	# o vô ergue a espingarda enquanto ele vem
	vo.no.rotation.y = atan2(lobo.x - vo.no.global_position.x, lobo.z - vo.no.global_position.z)
	await pose_atirando(vo)
	await lobo.ir(VO8.x - 0.7, VO8.y - 1.0, 6.0, "lunge")
	lobo.pose = "jumpscare"
	lobo.rugir(1.2)
	Estado.tremor = 1.0
	await esperar(0.45)
	recuo(vo)
	Estado.tocar("tiro", null, 2.0)
	Estado.tremor = 1.4
	_hook = Callable()
	vermelho(0.25, 0.3)
	luz.queue_free()
	await esperar(0.16)
	# ele cai no meio da estrada, a espingarda escapa da mão
	tira_arma(vo)
	vo.por(VO8.x, VO8.y - 0.2)
	vo.no.rotation.y = 0.4
	vo.tocar("Desmaiado", 0.1)
	var arma := mundo.criar("espingarda_vo", Vector3(VO8.x + 0.9, mundo.chao(VO8.x + 0.9, VO8.y + 0.5) + 0.04, VO8.y + 0.5)) as Node3D
	if arma:
		arma.rotation = Vector3(0, 1.2, PI / 2)
		_extras.append(arma)   # (a fase 9A, quando for portada, põe a espingarda de novo no chão)
	lobo.por(VO8.x + 0.3, VO8.y - 0.8, 0.2, "sniff")
	lobo.rosnar(1.3)
	await olhar(VO8.x, 0.3, VO8.y - 0.2, 0.4)
