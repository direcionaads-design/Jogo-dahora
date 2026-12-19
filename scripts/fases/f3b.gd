extends Fase
## FASE 3B: a conversa na varanda (sábado, 17h50). Portada de f3b() e fotoRoberto() de referencia/index.html.
## O vô, o seu Antônio e o Roberto numa roda na varanda (cada um olha pra quem está falando),
## o Mateus chega na roda → conversa de vizinho (chuva, leite, adubo, festa) → o bezerro morto
## → o Roberto mostra a imagem da câmera dele (aproximar com Z, 4 vezes) → o susto do Roberto
## → o Mateus num acredita: "é montagem, ou é trote".
##
## Simplificação: o "zumbido" (drone) de tensão do navegador ainda não existe; no lugar dele
## a música de tensão entra baixinha enquanto a imagem está aberta.

const CAMF := Vector2(1012, 312)            # onde fica a cara do bicho na imagem grande (1280 x 800)
const ZOOMS := [1.0, 1.6, 2.5, 3.6, 5.2]    # ZO do navegador

var _roda: Array[NPC] = []
var _centro := Vector2.ZERO                 # o meio da roda (rc)
var _assustado := false                     # depois da foto o seu Antônio fica com cara de assustado

func rodar() -> void:
	main.hora("fimtarde")
	await ui.card("Sábado, 17h50", "Na varanda do seu Monteiro", 2.6)
	limite = LIMITE_FAZENDA
	Estado.musica("dia", -22.0)
	# a roda: os três de frente um pro outro, e o Mateus chegando
	_centro = mundo.H(-2.0, 5.05)
	var vo := npc("vo")
	var antonio := npc("antonio")
	var roberto := npc("roberto")
	var pv := mundo.H(-2.0, 4.35)
	var pa := mundo.H(-2.75, 5.45)
	var pr := mundo.H(-1.25, 5.45)
	vo.por(pv.x, pv.y, _centro)
	antonio.por(pa.x, pa.y, _centro)
	roberto.por(pr.x, pr.y, _centro)
	_roda = [vo, antonio, roberto]
	vulto_mata(-45.5, -6.5)   # lá no fundo, na beira da mata (só aparece se o Mateus olhar pra lá)
	# o Billy deitado na varanda
	var billy := npc("billy")
	var pb := mundo.H(1.6, 6.0)
	billy.por(pb.x, pb.y)
	billy.no.rotation.y = -1.4
	billy.tocar("Deitado")
	var pm := mundo.H(-0.1, 4.9)
	put(pm.x, pm.y, _centro.x, _centro.y)
	jog.pode_mover = false
	await ui.fade(0, 1)
	# antes do assunto do bicho, conversa de vizinho
	await dizer("Roberto", "E a chuva, Monteiro? Nada ainda?")
	await dizer("Vô", "Nada, sô. O pasto tá secando. Se num chover até a Semana Santa, vou ter que comprar silagem.")
	await dizer("Seu Antônio", "O leite caiu lá em casa também. O laticínio tá pagando uma miséria pelo litro.")
	await dizer("Roberto", "E o preço do adubo? Subiu de novo. Daqui a pouco nem planta compensa mais.")
	await dizer("Vô", "Ô tempo difícil... E a festa da capela hoje de noite, vai ter quadrilha?")
	await dizer("Seu Antônio", "Vai, o padre falou que vai ter forró até meia-noite. O Lucas não fala de outra coisa.")
	await roda_conversa([
		["Boa tarde, gente.", [["Roberto", "Ô, o neto do Monteiro! Tá grandão, hein. Da última vez cê era desse tamanhinho."]]],
		["(chegar na roda e ficar escutando)", [["Seu Antônio", "Ô, Mateus. Chega mais, menino."]]],
		["Vocês tão falando da festa?", [["Seu Antônio", "Tamo. Cê vai com o Lucas, né? Juízo, hein."]]],
	])
	await dizer("Vô", "E o seu bezerro, Antônio? Cê falou que tinha um trem pra me contar.")
	await dizer("Seu Antônio", "Ah, é. Monteiro, cê num sabe da maior. Achei um bezerro meu morto lá perto da mata hoje cedo.")
	await dizer("Vô", "Morto como?")
	await dizer("Seu Antônio", "Todo mordido, arranhado... Um estrago que eu nunca vi na vida.")
	await dizer("Roberto", "Lá em casa também. Sumiram três galinhas essa semana. Nem pena sobrou.")
	await dizer("Seu Antônio", "Deve ser onça. Tá descendo da serra por causa da seca.")
	await dizer("Vô", "Onça... Na quaresma? Isso aí é lobisomem, Antônio.")
	await dizer("Seu Antônio", "Ô, Monteiro, deixa de bobagem. Lobisomem é história pra assustar menino.")
	await roda_conversa([
		["(ficar quieto e só escutar)", []],
		["Eu ouvi um trote de madrugada lá em casa...", [["Seu Antônio", "Trote? Deve ser cavalo solto, menino."], ["Vô", "Ninguém por aqui tem cavalo, Antônio."]]],
		["Eu vi uma pegada esquisita perto da cerca.", [["Roberto", "Pegada como?"], ["Mateus", "Parecia de gente, mas deformada. Uns dedo comprido, com garra na ponta."], ["Seu Antônio", "Cachorro grande, uai."]]],
	])
	await dizer("Roberto", "Gente... eu num ia falar não, mas a câmera lá de casa pegou um trem ontem de madrugada.")
	await dizer("Roberto", "Olha aqui.")
	await foto_roberto(roberto)
	# ele volta pro lugar dele na roda
	_volta_pra_roda(roberto, pr)
	_assustado = true
	antonio.tocar("Assustado_loop")
	await dizer("Seu Antônio", "...Deve ser um javali.")
	await dizer("Vô", "Javali num anda de pé, Antônio.")
	# o Mateus num cai nessa: pra ele é montagem, ou alguém pregando peça
	await roda_conversa([
		["Seu Roberto, isso aí é montagem. Hoje em dia qualquer um faz isso no celular.", [["Roberto", "Montagem, menino? Eu mal sei mandar mensagem!"], ["Mateus", "Então é alguém fantasiado pregando peça no senhor. Tem gente que faz isso pra viralizar."]]],
		["Isso tá muito borrado. Pode ser qualquer coisa.", [["Roberto", "Qualquer coisa de pé, com esses braço comprido?"], ["Mateus", "Um espantalho, um galho torto, um cara de capa... Essa câmera é ruim demais, seu Roberto."]]],
		["(ficar quieto, mas sem acreditar)", []],
	])
	await pensar_w("Imagem borrada, de madrugada, numa câmera velha... dá pra ver o que quiser nisso aí. É mentira, ou é trote.", 3.8)
	Estado.musica_volume(-80.0, 0.4)
	Estado.musica("mus_tensao", -34.0)
	await esperar(3.0)
	Estado.musica_volume(-80.0, 1.6)
	await ui.fade(1, 1.6)
	vulto_some()
	jog.pode_mover = true

## O Roberto anda de volta pro lugar dele e torna a olhar pra roda (sem segurar a fase)
func _volta_pra_roda(roberto: NPC, pr: Vector2) -> void:
	await roberto.andar_ate(Vector3(pr.x, 0, pr.y), 0.9)
	roberto.olhar(Vector3(_centro.x, 0, _centro.y))

# ---------- a roda (n.face = 'roda' no navegador) ----------
func _quem(nome: String) -> NPC:
	match nome:
		"Vô": return _roda[0]
		"Seu Antônio": return _roda[1]
		"Roberto": return _roda[2]
	return null

## Fala na roda: quem fala gesticula, e os outros viram pra ele.
## Quando é o Mateus que fala, a roda toda olha pro Mateus.
func dizer(nome: String, txt: String) -> void:
	var fala := _quem(nome)
	var alvo: Vector3 = jog.global_position if fala == null else fala.no.global_position
	for n in _roda:
		if n == fala:
			n.tocar("Falando_loop")   # quem fala continua olhando pra onde estava
		else:
			n.olhar(alvo)
	await ui.falar(nome, txt)
	if fala:
		fala.tocar("Assustado_loop" if fala == _roda[1] and _assustado else "Parado_loop")

## O conversa() do navegador, com as falas passando pela roda
func roda_conversa(ops: Array) -> int:
	var c: int = await ui.escolher(ops.map(func(o): return o[0]))
	for par in ops[c][1]:
		await dizer(par[0], par[1])
	return c

# ---------- fotoRoberto(): a imagem da câmera do Roberto ----------
func foto_roberto(roberto: NPC) -> void:
	var base: Texture2D = load("res://assets/img/camera_roberto.png")
	var tela := get_viewport().get_visible_rect().size
	# a "telinha" da câmera: 320 x 200 no navegador; aqui do tamanho de meia tela
	var largura := minf(tela.x * 0.5, 700.0)
	var caixa := Control.new()
	caixa.size = Vector2(largura, largura * 0.625)
	caixa.position = Vector2((tela.x - caixa.size.x) / 2, tela.y * 0.45 - caixa.size.y / 2)
	caixa.pivot_offset = caixa.size / 2
	ui.add_child(caixa)
	ui.move_child(caixa, 0)   # a caixa de fala fica por cima da imagem
	var moldura := ColorRect.new()
	moldura.color = Color(0.05, 0.05, 0.05)
	moldura.position = Vector2(-6, -6)
	moldura.size = caixa.size + Vector2(12, 12)
	caixa.add_child(moldura)
	var atlas := AtlasTexture.new()
	atlas.atlas = base
	var img := TextureRect.new()
	img.texture = atlas
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_SCALE
	img.size = caixa.size
	caixa.add_child(img)
	# chuvisco e linhas da câmera velha (um shader por cima da imagem)
	var ruido := ColorRect.new()
	ruido.size = caixa.size
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float forca = 0.2;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 px = floor(UV * vec2(320.0, 200.0));
	float n = h(px + floor(TIME * 24.0) * 7.31) - 0.5;
	float linha = mod(px.y, 3.0) < 1.0 ? 0.1 : 0.0;   // uma linha escura a cada 3
	COLOR = n > 0.0 ? vec4(1.0, 1.0, 1.0, n * forca) : vec4(0.0, 0.0, 0.0, -n * forca + linha);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	ruido.material = mat
	caixa.add_child(ruido)
	# os letreiros da câmera
	var esc := caixa.size.x / 320.0
	var hud := Label.new()
	hud.text = "CAM 2   SEX 03:12:47"
	hud.position = Vector2(10, 5) * esc
	hud.add_theme_font_size_override("font_size", int(12 * esc))
	hud.add_theme_color_override("font_color", Color(0.91, 0.91, 0.91))
	caixa.add_child(hud)
	var rec := Label.new()
	rec.text = "REC"
	rec.position = Vector2(320 - 54, 5) * esc
	rec.add_theme_font_size_override("font_size", int(12 * esc))
	rec.add_theme_color_override("font_color", Color(0.91, 0.91, 0.91))
	caixa.add_child(rec)
	var ponto := ColorRect.new()
	ponto.color = Color(0.9, 0.2, 0.2)
	ponto.position = Vector2(320 - 22, 9) * esc
	ponto.size = Vector2(8, 8) * esc
	caixa.add_child(ponto)
	var zl := Label.new()
	zl.position = Vector2(10, 200 - 24) * esc
	zl.add_theme_font_size_override("font_size", int(12 * esc))
	zl.add_theme_color_override("font_color", Color(0.91, 0.91, 0.91))
	caixa.add_child(zl)
	# o "botão" de aproximar (no Godot é a tecla Z, a seta pra direita ou o E)
	var botao := Label.new()
	botao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	botao.position = Vector2(0, caixa.size.y + 14)
	botao.size = Vector2(caixa.size.x, 30)
	botao.add_theme_font_size_override("font_size", 20)
	botao.add_theme_color_override("font_color", Color(1, 0.88, 0.55))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.7)
	sb.set_content_margin_all(6)
	botao.add_theme_stylebox_override("normal", sb)
	caixa.add_child(botao)

	var desenhar := func(zoom: float) -> void:
		# o mesmo recorte do drawCamImage: vai chegando na cara do bicho conforme aproxima
		var sw := 1280.0 / zoom
		var sh2 := 800.0 / zoom
		var k := minf(1.0, (zoom - 1.0) / 3.0)
		var cx := clampf(lerpf(640.0, CAMF.x, k), sw / 2, 1280.0 - sw / 2)
		var cy := clampf(lerpf(400.0, CAMF.y, k), sh2 / 2, 800.0 - sh2 / 2)
		atlas.region = Rect2(cx - sw / 2, cy - sh2 / 2, sw, sh2)
		img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if zoom < 3.0 else CanvasItem.TEXTURE_FILTER_NEAREST   # aproximando muito, vira pixel
		mat.set_shader_parameter("forca", (50.0 + zoom * 14.0) / 255.0 * 0.8)
		zl.text = ("ZOOM %.1fx" % zoom) if zoom > 1.0 else ""

	desenhar.call(1.0)
	Estado.musica_volume(-80.0, 1.0)
	Estado.musica("mus_tensao", -32.0)
	await ui.falar("", "(Lá no fundo, na beira do mato, tem uma coisa de pé.)")
	var no_bot := Estado.has_meta("bot")
	for k in range(1, ZOOMS.size() + 1):
		botao.text = ("Aproximar a imagem (%d/%d)" % [k, ZOOMS.size() - 1] if k < ZOOMS.size() else "Aproximar mais...") + "  [Z]"
		botao.visible = true
		await esperar(0.25)
		var t := 0.0
		while true:
			await get_tree().process_frame
			t += get_process_delta_time()
			if Input.is_action_just_pressed("ampliar") or Input.is_action_just_pressed("ui_right") or Input.is_action_just_pressed("usar") or (no_bot and t > 1.2):
				break
		botao.visible = false
		Estado.tocar("chave", null, -18.0, 2.2)   # o bipe da câmera
		if k == ZOOMS.size():
			break
		desenhar.call(ZOOMS[k])
		Estado.tocar("coracao", null, -14.0 + k * 2.0)
		Estado.musica_volume(-32.0 + k * 3.0, 1.0)
		match k:
			1: pensar("É... é alguém de pé?", 1.4)
			2: pensar("Os braços... são compridos demais.", 1.6)
			3: pensar("Tem dois pontinhos vermelhos... olhando pra câmera.", 1.8)
			4: pensar("Só mais um pouco... dá pra ver a cara.", 1.6)
	# o Roberto arranca a câmera de uma vez, e está colado na cara do Mateus
	var eu := jog.global_position
	var d := Vector2(roberto.no.global_position.x - eu.x, roberto.no.global_position.z - eu.z)
	if d.length() < 0.01:
		d = Vector2(0, 1)
	d = d.normalized()
	roberto.por(eu.x + d.x * 0.62, eu.z + d.y * 0.62, Vector2(eu.x, eu.z))
	roberto.tocar("Falando_loop")
	jog.olhar_para(Vector3(eu.x + d.x * 0.62, eu.y + jog.altura_olhos - 0.02, eu.z + d.y * 0.62), 0.06)
	var voa := create_tween().set_parallel()
	voa.tween_property(caixa, "position", caixa.position + Vector2(-tela.x * 0.7, tela.y * 0.3), 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	voa.tween_property(caixa, "rotation", deg_to_rad(-35.0), 0.16).set_ease(Tween.EASE_IN)
	Estado.musica_volume(-80.0, 0.1)
	Estado.tocar("js_novo", null, 0.0)
	Estado.tremor = 1.2
	Estado.tinta_vermelha = 0.22
	var fov0 := jog.cam.fov
	jog.cam.fov = fov0 * 0.7
	create_tween().tween_property(jog.cam, "fov", fov0, 0.5)
	get_tree().create_timer(0.26).timeout.connect(func():
		caixa.queue_free()
		Estado.tinta_vermelha = 0.0)
	await dizer("Roberto", "CHEGA! Num fica olhando muito pra isso não, menino!")
	await dizer("Roberto", "Eu mesmo num consigo olhar a cara desse trem. Toda vez que eu olho, parece que ele tá olhando de volta.")
	roberto.tocar("Parado_loop")
	Estado.musica("mus_tensao", -30.0)
	var p2 := mundo.H(-0.6, 6.25)
	roberto.por(p2.x, p2.y, Vector2(jog.global_position.x, jog.global_position.z))
