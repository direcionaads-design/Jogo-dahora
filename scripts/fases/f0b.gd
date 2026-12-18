extends Fase
## FASE 0B: a madrugada (sábado, 2h40). Portada da função f0b() de referencia/index.html.
## Uivo → relógio → banheiro lá fora (casinha dos fundos) → silêncio, trotes rodando a casa →
## o bicho passa correndo na frente do bambuzal (só a sombra) → corre pra casa → a vó surge
## na porta (susto) → volta pra cama se convencendo que foi sono.
##
## Simplificações (pra fazer depois): sem o fio do xixi, sem as galinhas recolhidas
## e sem o tique-taque do relógio (o som existe: radio_tictac).

const BX := 3.5    # banheiro de fora (casinha nos fundos)
const BZ := -9.0

var lobo: NPC
var _som := {"on": false, "etapa": 1, "k": 0.0, "batida": 0.0, "pos": Vector2(14, -2)}

func rodar() -> void:
	main.hora("madrugada")
	jog.lanterna.visible = false
	await ui.card("Sábado, 2h40", "Madrugada", 2.6)
	Estado.musica("mus_escuro", -24.0)
	limite = LIMITE_FAZENDA
	var cama := mundo.ponto("spawnCama")
	var porta_q := mundo.ponto("portaMateus")
	put(cama.x, cama.y, porta_q.x, porta_q.y)
	jog.cam.rotation.x = 0.1
	# os avós dormindo na cama de casal, de porta fechada; a porta da frente fechada
	var ca := mundo.ponto("camaAvos")
	_dorme(npc("vo"), ca.x - 0.37, ca.y + 0.85)
	_dorme(npc("vovo"), ca.x + 0.37, ca.y + 0.85)
	mundo.porta("casa", false, 0.0)
	mundo.porta("avos", false, 0.0)
	# dá pra abrir a porta da frente, mas não fechar: ela fica aberta pro susto da vó
	var porta_c := mundo.ponto("porta")
	var abrir := opcao("Abrir a porta", 0.0, porta_c.y - 0.05, func(_j): mundo.porta("casa", true), 1.9, 1.1, 0.5)
	abrir.uma_vez = true
	# lobisomem (só a sombra) escondido até a hora
	lobo = npc("lobo")
	vulto(lobo, true)
	jog.pode_mover = false
	await esperar(0.8)
	Estado.tocar("uivo", Vector3(-60, 5, -70), 6.0)
	await esperar(2.6)
	Estado.musica("noite", -22.0)
	await ui.fade(0, 1.6)
	Estado.tremor = 0.3
	await pensar_w("Que uivo foi esse?!", 2.6)
	await pensar_w("Deve ser cachorro do mato... Que horas são?", 2.2)
	# a vista fecha no relógio do quarto, com um fio de luar pra dar pra ler
	var rel := mundo.ponto("relogio")
	var luar := OmniLight3D.new()
	luar.light_color = Color(0.64, 0.72, 0.96)
	luar.omni_range = 2.5
	mundo.add_child(luar)
	luar.global_position = Vector3(rel.x, 2.1, rel.y - 0.7)
	var fov0 := jog.cam.fov
	create_tween().tween_property(jog.cam, "fov", fov0 * 0.45, 1.2).set_trans(Tween.TRANS_SINE)
	await olhar(rel.x, 2.0, rel.y, 0.9)
	var tic := Estado.tocar("radio_tictac", Vector3(rel.x, 2.0, rel.y), -6.0)
	await pensar_w("Duas e quarenta da manhã...", 2.6)
	create_tween().tween_property(jog.cam, "fov", fov0, 0.6)
	luar.queue_free()
	await pensar_w("Tô apertado. E o banheiro é lá fora, nos fundos...", 3.2)
	jog.lanterna.visible = true
	Estado.tocar("chave", null, -12.0)
	pensar("(liga a lanterna do celular)", 2)
	jog.pode_mover = true
	obj("Ir ao banheiro (casinha nos fundos da casa)")
	# passando na porta dos avós: "tão até de porta fechada"
	var pa := mundo.ponto("portaAvos")
	var viu := [false]
	var saiu := func() -> bool:
		var p := jog.global_position
		if not viu[0] and dist(pa.x, pa.y) < 2.8:
			viu[0] = true
			pensar("Os avós tão dormindo... tão até de porta fechada.", 2.6)
		return not dentro(p.x, p.z) and p.z > 4.2
	await ate(saiu)
	if is_instance_valid(tic):
		tic.queue_free()
	if is_instance_valid(abrir):
		abrir.queue_free()
	await act("Usar o banheiro", BX, BZ + 1.4, 1.9)
	feito("Ir ao banheiro (casinha nos fundos da casa)")
	await banheiro()
	await o_vulto()
	await volta_pra_casa()
	terminou.emit()

## Deitado de barriga pra cima, cabeça pro -z, respirando devagar (dorme() do navegador)
func _dorme(p: NPC, x: float, z: float) -> void:
	p.no.visible = true
	p.no.global_position = Vector3(x, 0.6, z)
	p.no.rotation = Vector3(-PI / 2, 0, 0)
	p.tocar("Parado_loop", 0.01, 0.45)

# ------------------------------------------------------------------ o banheiro
func banheiro() -> void:
	jog.pode_mover = false
	await ui.fade(1, 0.6)
	Estado.tocar("porta_fecha", Vector3(BX, 1, BZ), -6.0)
	Estado.musica("", 0)   # lá fora tudo fica quieto enquanto ele está lá dentro
	put(BX, BZ + 0.32, BX, BZ - 0.5)
	await ui.fade(0, 0.6)
	await olhar(BX, 0.54, BZ - 0.37, 0.8)
	var xixi := Estado.tocar("xixi", Vector3(BX, 0.6, BZ - 0.3), 4.0)
	await pensar_w("Aquele uivo... será que foi pesadelo?", 3.0)
	await pensar_w("O sono já tá acabando comigo.", 2.8)
	await esperar(1.2)
	if is_instance_valid(xixi):
		create_tween().tween_property(xixi, "volume_db", -60.0, 0.5)
	await ui.fade(1, 0.6)
	if is_instance_valid(xixi):
		xixi.queue_free()
	Estado.tocar("porta_abre", Vector3(BX, 1, BZ), -6.0)
	# fica travado na frente do banheiro (só dá pra olhar) até ver o vulto
	put(BX, BZ + 1.6, 3.5, -3)
	await ui.fade(0, 0.8)

# ------------------------------------------------------------------ o vulto
func o_vulto() -> void:
	await pensar_w("Ué... cadê os grilos? Tá tudo quieto.", 2.8)
	# agora sim: o galope rodando os fundos (só o som)
	_som["etapa"] = 1
	_som["k"] = 0.0
	_som["batida"] = 0.2
	_som["on"] = true
	await esperar(1.6)
	await pensar_w("...Cavalo? A essa hora?", 2.8)
	Estado.tocar("respira_demonio", Vector3(-1, 1, -15), -10.0)
	await esperar(1.4)
	_galho(Vector3(-3, 0.5, -14))
	await pensar_w("Tem alguma coisa ali atrás do bambuzal...", 2.6)
	# ele é OBRIGADO a olhar: a cabeça vira pro bambuzal... e uma coisa preta passa correndo
	_som["on"] = false
	var VX := -10.5
	var VZ := -9.0
	Estado.musica("mus_escuro", -16.0)
	await olhar(VX, 1.2, VZ, 1.2)
	var fov0 := jog.cam.fov
	create_tween().tween_property(jog.cam, "fov", fov0 * 0.7, 1.6).set_trans(Tween.TRANS_SINE)
	await esperar(1.1)
	# sai de trás da quina da casa e atravessa correndo na frente do bambuzal, até sumir atrás do barraquinho
	var a0 := Vector2(-8.6, -5.2)
	var a1 := Vector2(-11.6, -13.2)
	lobo.no.visible = true
	lobo.no.rotation = Vector3(0, atan2(a1.x - a0.x, a1.y - a0.y), 0)
	lobo.no.global_position = mundo.no_chao(a0.x, a0.y)
	lobo.tocar("Correndo", 0.0, 1.4)
	_trote(Vector2(a0.x, a0.y), 1.2)
	var t := 0.0
	var meio := false
	while t < 1.6:
		t += get_process_delta_time()
		var u: float = min(1.0, t / 1.6)
		var x := lerpf(a0.x, a1.x, u) + sin(u * 9.0) * 0.1
		var z := lerpf(a0.y, a1.y, u)
		lobo.no.global_position = mundo.no_chao(x, z)
		if u > 0.5 and not meio:
			meio = true
			_trote(Vector2(x, z), 1.1)
		await get_tree().process_frame
	lobo.no.visible = false
	Estado.tocar("impacto", null, -8.0)
	Estado.tocar("coracao", null, -10.0)
	Estado.tremor = 0.35
	create_tween().tween_property(jog.cam, "fov", fov0, 0.5)
	await pensar_w("...!", 1)
	await pensar_w("Que que foi isso? Passou alguma coisa ali... correndo.", 2.8)
	_galho(Vector3(VX - 4, 0.5, VZ - 9))
	await pensar_w("Era grande demais pra ser cachorro...", 2.2)
	await pensar_w("Eu preciso entrar. AGORA.", 2.2)

# ------------------------------------------------------------------ a volta e a vó
func volta_pra_casa() -> void:
	jog.pode_mover = true
	obj("Voltar pra dentro de casa")
	_som["etapa"] = 2
	_som["k"] = 0.0
	_som["batida"] = 0.3
	_som["on"] = true
	# chegar rápido deixa o susto da vó maior
	ui.dica("Segure [Shift] pra correr!")
	var na_porta := func() -> bool:
		return dist(0, 4.5) < 1.1 and jog.global_position.z > 3.9
	await ate(na_porta)
	ui.dica("")
	_som["on"] = false
	jog.pode_mover = false
	# ela saiu do quarto: a porta dos avós ficou aberta
	mundo.porta("avos", true, 0.0)
	var vovo := npc("vovo")
	var pv := mundo.H(0, 3.72)
	vovo.no.rotation = Vector3.ZERO
	vovo.por(pv.x, pv.y, Vector2(jog.global_position.x, jog.global_position.z))
	vovo.tocar("Parado", 0.0)
	jog.olhar_para(Vector3(0, mundo.chao(0, pv.y) + 1.5, pv.y), 0.08)
	Estado.tocar("impacto", null, 0.0)
	Estado.tocar("grito", null, -8.0)
	Estado.tremor = 1.3
	var fov0 := jog.cam.fov
	jog.cam.fov = fov0 - 16.0
	await esperar(0.7)
	create_tween().tween_property(jog.cam, "fov", fov0, 0.4)
	Estado.musica("noite", -22.0)
	vovo.tocar("Falando")
	await ui.falar("Vó", "MENINO! O que cê tá fazendo aqui fora uma hora dessas?!")
	await conversa([
		["Vó! Que susto! Fui no banheiro e ouvi um cavalo andando aqui em volta.", [["Vó", "...Cavalo? Ninguém tem cavalo por aqui, Mateus."]]],
		["A senhora quase me matou do coração!", [["Vó", "E cê quase me mata andando no escuro essa hora! Que que cê tava fazendo?"], ["Mateus", "Fui no banheiro... e ouvi um trote rodando a casa. Parecia cavalo."], ["Vó", "...Ninguém tem cavalo por aqui, Mateus."]]],
		["Vó, a senhora ouviu esse barulho também?", [["Vó", "Ouvi foi essa porta aberta e o vento entrando. Que barulho?"], ["Mateus", "Um trote. Tipo de cavalo, rodando os fundos."], ["Vó", "...Cavalo? Ninguém tem cavalo por aqui."]]],
	])
	await ui.falar("Vó", "Entra. Agora. E tranca essa porta.")
	await conversa([
		["Tá bom, vó. Desculpa.", [["Vó", "Num precisa pedir desculpa. Só num sai mais de noite, ouviu?"]]],
		["Por que a senhora tá com essa cara, vó?", [["Vó", "Cara de sono, menino. Anda, pra dentro."]]],
		["Mas, vó, se num é cavalo, é o quê?", [["Vó", "Amanhã a gente conversa. Agora entra."]]],
	])
	jog.pode_mover = true
	_vo_volta_pra_cama(vovo)
	var entrou := func() -> bool:
		var p := jog.global_position
		return dentro(p.x, p.z) and p.z < 3.6
	await ate(entrou)
	mundo.porta("casa", false)
	Estado.tocar("chave", Vector3(0, 1, 4), -4.0)
	Estado.tremor = 0.2
	await pensar_w("Calma, Mateus. Cê tava dormindo dois minutos atrás. Acordou no susto, meio grogue.", 3.6)
	await pensar_w("Aquilo era sombra de bambu balançando, com a luz fraca do celular. Sono faz a gente ver coisa.", 3.8)
	await pensar_w("E o trote... cavalo de algum vizinho, solto no pasto. Só pode.", 3.2)
	var cama := mundo.ponto("camaMateus")
	await act("Deitar na cama", cama.x, cama.y - 0.1, 1.9, 0.7, 0.6)
	feito("Voltar pra dentro de casa")
	await ui.fade(1, 1.8)
	esconder(["vo", "vovo", "lobo"])
	jog.lanterna.visible = false

## Ela volta pro quarto, fecha a porta e deita de novo
func _vo_volta_pra_cama(vovo: NPC) -> void:
	await vovo.caminho([mundo.H(0, 2.4), mundo.H(-1.8, 2.03), mundo.H(-2.6, 2.6)], 1.2)
	mundo.porta("avos", false)
	await esperar(0.9)
	var ca := mundo.ponto("camaAvos")
	_dorme(vovo, ca.x + 0.37, ca.y + 0.85)

# ------------------------------------------------------------------ sons do "cavalo"
## O trote anda por uma trilha em volta da casa, só som (o G.hook do navegador)
func _process(dt: float) -> void:
	if not _som["on"]:
		return
	var etapa: int = _som["etapa"]
	var pts: Array
	if etapa == 1:
		pts = [Vector2(14, -2), Vector2(12, -14), Vector2(6, -17)]
	else:
		pts = [Vector2(6, -17), Vector2(-2, -16), Vector2(-8, -12)]
	var k: float = min(pts.size() - 1.001, _som["k"])
	var a := int(floor(k))
	var p: Vector2 = pts[a].lerp(pts[a + 1], k - a)
	_som["pos"] = p
	_som["k"] = min(pts.size() - 1.001, k + dt * (0.12 if etapa == 2 else 0.09))
	_som["batida"] -= dt
	if _som["batida"] <= 0.0:
		_trote(p, 1.0)
		_som["batida"] = 0.55 if etapa == 2 else 0.48

## Uma batida de trote (duas patas, passo de terra mais grave)
func _trote(p: Vector2, forca: float) -> void:
	var pos := Vector3(p.x, mundo.chao(p.x, p.y) + 0.2, p.y)
	Estado.tocar("pdr%d" % randi_range(0, 5), pos, 4.0 * forca, randf_range(0.55, 0.65))
	await esperar(0.11)
	Estado.tocar("pdr%d" % randi_range(0, 5), pos, 2.0 * forca, randf_range(0.5, 0.6))

## Galho estalando no mato
func _galho(pos: Vector3) -> void:
	Estado.tocar("pgw%d" % randi_range(0, 5), pos, 2.0, 1.6)
