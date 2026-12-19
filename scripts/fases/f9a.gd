extends Fase
## FASE 9A: o tronco oco. Portada de f9a() e armaNoChao() de referencia/index.html.
##
## Começa onde a fase 8 parou: o vô desmaiado no meio da estrada do matadouro, a espingarda dele
## caída do lado e o bicho farejando em cima dele. O Mateus corre e se esconde no tronco oco
## (a luz branca, do lado de cá da estrada). Escondido, não pode se mexer: segure ESPAÇO pra
## prender o fôlego quando o bicho chegar perto (a barra de cima é o fôlego; a vermelha é o
## barulho da respiração: se encher, ele te ouve). O bicho dá a volta no tronco e entra no
## matadouro. Aí o Mateus volta na estrada e pega a espingarda do vô.
##
## Se o bicho pegar o Mateus (não chegou no tronco a tempo, mexeu, perdeu o fôlego ou fez barulho),
## a cena recomeça, como no navegador.

const VO8 := Vector2(-88, -138.4)       # onde o vô caiu (fim da fase 8)
const TM := Vector2(-70, -133)          # SPOT.troncoM (o tronco oco do esconderijo)
const ESCONDIDO := 1.05                 # P.hide: o tanto que os olhos abaixam dentro do tronco

var lobo: Lobo
var _extras: Array[Node] = []           # coisas criadas aqui (somem no fim da fase)
var _arma_chao: Node3D                       # a espingarda do vô no chão (armaNoChao)
var _run := 0                           # cada tentativa (pra cancelar os "setTimeout" da anterior)
var _pego := false
var _pego_msg := ""
# o esconderijo (HIDE do navegador)
var _hide := false
var _folego := 1.0                      # HIDE.breath
var _barulho := 0.0                     # HIDE.noise
var _hb := 0.0                          # o coração
var _resp := 0.0                        # a respiração (quando não está prendendo)
var _segura := false
var _hud: Control
var _brv: ColorRect
var _nzv: ColorRect
var _brh: Label
var _neblina0 := 0.05
var _neblina_cor0 := Color.BLACK

# =====================================================================
func rodar() -> void:
	await ui.fade(1, 0.01)
	main.hora("madrugada")
	_neblina0 = main.amb.environment.fog_density
	_neblina_cor0 = main.amb.environment.fog_light_color
	Estado.musica("mus_escuro", -12.0)
	_cena_fixa()
	_cria_hud()
	lobo = Lobo.criar(self, mundo, jog)
	lobo.pegou.connect(func(): _pega("Ele te alcançou."))
	while not await _tentativa():
		pass
	# fim: a espingarda na mão, o vô no chão; a fase 9B (o matadouro) continua daqui
	await _espingarda()

func _process(dt: float) -> void:
	_vulto_tick(dt)
	if _hide and not _pego:
		_hide_tick(dt)

func _exit_tree() -> void:
	super()
	_neblina(false)
	jog.altura_olhos = 1.62
	for n in _extras:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(_hud):
		_hud.queue_free()

## Roda uma função daqui a t segundos, se ainda for a mesma tentativa (o setTimeout do navegador)
func _depois(t: float, f: Callable) -> void:
	var r := _run
	get_tree().create_timer(t).timeout.connect(func():
		if r == _run and not _pego and is_inside_tree():
			f.call())

## O que não muda entre as tentativas: o vô caído, a espingarda do lado e a vaca morta
func _cena_fixa() -> void:
	var vo := npc("vo")
	vo.no.visible = true
	vo.por(VO8.x, VO8.y - 0.2)
	vo.no.rotation.y = 0.4
	vo.tocar("Desmaiado", 0.0)
	if vo.anim and vo.anim.has_animation("Desmaiado"):   # já caído: vai pro fim da animação
		vo.anim.get_animation("Desmaiado").loop_mode = Animation.LOOP_NONE
		vo.anim.seek(vo.anim.get_animation("Desmaiado").length - 0.02, true)
	# armaNoChao(true): deitada de lado na terra
	_arma_chao = mundo.criar("espingarda_vo", Vector3(VO8.x + 0.9, mundo.chao(VO8.x + 0.9, VO8.y + 0.5) + 0.045, VO8.y + 0.5)) as Node3D
	if _arma_chao:
		_arma_chao.rotation = Vector3(0, 1.1, PI / 2)
		_extras.append(_arma_chao)
	# vacaMorta: a branquinha do Antônio, tombada de lado
	var cp := VO8 + Vector2(-3.4, -2.6)
	var vaca := mundo.criar("vaca_nelore", Vector3(cp.x, mundo.chao(cp.x, cp.y), cp.y)) as Node3D
	if vaca:
		_extras.append(vaca)
		var va := vaca.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if va and va.has_animation("Deitada"):
			va.play("Deitada", 0.0)
		var yaw := atan2(VO8.x - cp.x, VO8.y - cp.y)
		vaca.global_transform.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 1.35)
		vaca.global_position.y = mundo.chao(cp.x, cp.y) + 0.12

# =====================================================================
## Uma tentativa: correr pro tronco, esconder e esperar o bicho passar. Devolve false se ele pegou.
func _tentativa() -> bool:
	_run += 1
	_pego = false
	_esconde(false)
	Estado.set_objetivos([])
	jog.altura_olhos = 1.62
	_neblina(false)
	put(VO8.x + 1.9, VO8.y + 1.6, TM.x, TM.y)
	jog.lanterna.visible = true
	lobo.pode_pegar = true
	lobo.por(VO8.x + 0.3, VO8.y - 0.8, 0.2, "sniff")
	await ui.fade(0, 0.4)
	obj("Fuja e se esconda no tronco oco (a luz branca)")
	# o tronco brilha (W.troncoM.tint + lights('brilhoTroncoM'))
	var brilho := luz_temp(Vector3(TM.x + 1.6, 1.4, TM.y - 0.4), Color(0.86, 0.9, 1.0), 2.4, 5.0, 0.0)
	var brilho2 := _casca_brilho()
	jog.pode_mover = false
	await olhar(TM.x, 0.4, TM.y, 0.7)
	pensar("Ali! Um tronco oco, do lado de cá da estrada!", 3)
	jog.pode_mover = true
	_depois(2.6, func():
		if lobo.modo == "manual" and lobo.pose == "sniff":
			lobo.modo = "chase"
			lobo.pose = "crawl"
			lobo.rosnar(1.2))
	var entrou := {"v": false}
	var it := opcao("Entrar no tronco oco", TM.x + 0.6, TM.y + 0.3, func(_j): entrou.v = true, 2.4, 0.6, 1.4)
	await ate(func(): return entrou.v or _pego)
	it.queue_free()
	brilho.queue_free()
	brilho2.queue_free()
	if _pego:
		return await _pegou()
	feito("Fuja e se esconda no tronco oco (a luz branca)")
	# ---------- escondido ----------
	lobo.modo = "manual"
	lobo.visivel = false
	jog.pode_mover = false
	var hx := TM.x + 1.62
	var hz := TM.y - 0.69
	jog.velocity = Vector3.ZERO
	jog.global_position = Vector3(hx, mundo.chao(hx, hz) + 0.05, hz)
	jog.rotation.y = atan2(-1.2, -1.5)   # olhando pra fora, pra estrada
	jog.cam.rotation.x = 0.0
	jog.altura_olhos = 1.62 - ESCONDIDO
	jog.lanterna.visible = false
	_esconde(true)
	var lua := luz_temp(Vector3(TM.x + 3.2, 3.2, TM.y + 1.6), Color(0.65, 0.74, 1.0), 3.2, 16.0, 0.0)   # luaTroncoM
	_neblina(true)
	pensar("Não se mexa. Nem respire alto.", 3.5)
	var ok := await _ronda()
	lua.queue_free()
	if not ok:
		return await _pegou()
	return true

## 26ª leva: a ronda vem pela estrada, do leste, e passa rente ao tronco
func _ronda() -> bool:
	var tx := TM.x
	var tz := TM.y
	if not await _esp(2.5):
		return false
	lobo.por(tx + 14, tz - 6, -PI / 2, "crawl")
	lobo.rosnar(0.8)
	if not await _ir(tx + 6.5, tz - 2.5, 2.6, "crawl"):
		return false
	lobo.pose = "sniff"
	if not await _esp(2.2):
		return false
	if not await _ir(tx + 2.8, tz + 0.8, 1.6, "sniff"):
		return false
	lobo.virar(jog.global_position.x, jog.global_position.z)
	if not await _esp(2.6):
		return false
	if not await _ir(tx + 3.8, tz + 6.4, 1.8, "sniff"):
		return false
	if not await _esp(3.2):
		return false
	if not await _ir(tx - 0.6, tz + 2.6, 1.6, "sniff"):
		return false
	lobo.virar(jog.global_position.x, jog.global_position.z)
	if not await _esp(2.2):
		return false
	if not await _ir(tx - 8, tz - 6, 2.6, "crawl"):
		return false
	if not await _ir(-108, -142, 2.6, "crawl"):
		return false
	lobo.rosnar(0.7)
	if not await _ir(-108, -138, 4, "crawl"):
		return false
	if not await _ir(-108, -131.5, 3, "crawl"):
		return false
	lobo.visivel = false
	lobo.modo = "off"
	_esconde(false)
	Estado.tocar("respira", null, -4.0)   # A.gasp: solta o ar
	await pensar_w("Ele entrou no matadouro... O Lucas tá lá dentro.", 3)
	jog.altura_olhos = 1.62
	put(TM.x + 1.2, TM.y - 1.2, VO8.x, VO8.y)
	jog.lanterna.visible = true
	_neblina(false)
	return true

## A neblina do esconderijo (ENV.fogD 0,085 e a cor clara do luar), ou a de antes
func _neblina(on: bool) -> void:
	var env: Environment = main.amb.environment
	env.fog_density = 0.085 if on else _neblina0
	env.fog_light_color = Color(0.09, 0.11, 0.12) if on else _neblina_cor0

## O tronco "aceso" (W.troncoM.tint): uma casca branca, clarinha, por cima do tronco
func _casca_brilho() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.78
	c.bottom_radius = 0.78
	c.height = 3.4
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	mat.albedo_color = Color(0.55, 0.58, 0.65, 0.22)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mundo.add_child(m)
	m.global_position = Vector3(TM.x, mundo.chao(TM.x, TM.y) + 0.55, TM.y)
	m.rotation = Vector3(0, 0, PI / 2)   # deitado, ao comprido (no eixo x)
	# o halo (o "hs" do navegador): uma bola de luz que aparece mesmo atrás do capim
	var halo := Sprite3D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.92, 0.94, 1.0, 0.45))
	g.set_color(1, Color(0.92, 0.94, 1.0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	halo.texture = gt
	halo.pixel_size = 0.06
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.no_depth_test = true
	halo.shaded = false
	halo.transparent = true
	m.add_child(halo)
	halo.global_position = Vector3(TM.x + 0.4, mundo.chao(TM.x, TM.y) + 0.7, TM.y - 0.2)
	var tw := m.create_tween().set_loops()   # pulsando devagar
	tw.tween_property(mat, "albedo_color:a", 0.1, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(mat, "albedo_color:a", 0.22, 0.9).set_trans(Tween.TRANS_SINE)
	return m

## O bicho vai até (x, z) (wolfGo); devolve false se ele pegou o Mateus no caminho
func _ir(x: float, z: float, v: float, p: String) -> bool:
	lobo.alvo = Vector2(x, z)
	lobo.vel_ir = v
	lobo.modo = "goto"
	lobo.pose = p
	await ate(func(): return _pego or lobo.modo != "goto")
	return not _pego

## Espera t segundos de jogo; devolve false se ele pegou o Mateus enquanto isso
func _esp(t: float) -> bool:
	var a := 0.0
	while a < t and not _pego:
		await get_tree().process_frame
		a += get_process_delta_time()
	return not _pego

# =====================================================================
# o esconderijo: lógica por quadro (updHide do navegador)
func _hide_tick(dt: float) -> void:
	var d := Vector2(lobo.x - jog.global_position.x, lobo.z - jog.global_position.z).length() if lobo.visivel else 99.0
	var mv := Input.get_vector("esquerda", "direita", "frente", "tras")
	if absf(mv.x) > 0.35 or absf(mv.y) > 0.35:
		_pega("Você se mexeu e fez barulho.")
		return
	_segura = Input.is_action_pressed("folego")
	if Estado.has_meta("bot"):   # o robô de teste prende o fôlego quando o bicho chega perto
		_segura = d < 6.0 and _folego > 0.05
	if _segura:
		_folego -= dt / 8.0
		if _folego <= 0:
			Estado.tocar("respira", null, -2.0)
			_pega("Você perdeu o fôlego.")
			return
	else:
		_folego = minf(1.0, _folego + dt / 2.5)
	if d < 4.6 and not _segura:
		_barulho += dt * 0.85
	else:
		_barulho = maxf(0.0, _barulho - dt * 0.35)
	if _barulho >= 1.0:
		_pega("Ele ouviu sua respiração.")
		return
	# a respiração e o coração
	_resp -= dt
	if _resp <= 0 and not _segura:
		_resp = 2.4
		Estado.tocar("respira", null, -22.0 + clampf(1.0 - d / 10.0, 0, 1) * 10.0)
	_hb -= dt
	if _hb <= 0:
		var k := clampf(1.0 - d / 12.0, 0, 1)
		Estado.tocar("coracao", null, -16.0 + k * 10.0)
		_hb = lerpf(1.0, 0.4, k)
	_brv.size.x = 260.0 * _folego
	_nzv.size.x = 260.0 * minf(1.0, _barulho)
	_brh.text = "Segure ESPAÇO pra prender o fôlego!" if d < 7.5 else ("Pode soltar..." if _segura else "")

func _esconde(on: bool) -> void:
	_hide = on
	_folego = 1.0
	_barulho = 0.0
	_hb = 0.0
	if _hud:
		_hud.visible = on

## O véu escuro em volta (#hidef) e as barras de fôlego e barulho (#breath)
func _cria_hud() -> void:
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_hud)
	ui.move_child(_hud, 1)   # por cima do efeito de tela, por baixo das falas
	var veu := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.08, 0.05, 0.02, 0.0))
	g.set_color(1, Color(0.08, 0.05, 0.02, 0.95))
	g.add_point(0.55, Color(0.08, 0.05, 0.02, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 256
	gt.height = 256
	veu.texture = gt
	veu.stretch_mode = TextureRect.STRETCH_SCALE
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(veu)
	var caixa := Control.new()
	caixa.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	caixa.position = Vector2(-130, -118)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(caixa)
	_rot(caixa, "Fôlego", 0)
	_brv = _barra(caixa, 22, 8, Color(0.81, 0.85, 0.88))
	_nzv = _barra(caixa, 34, 4, Color(0.8, 0.12, 0.1))
	_nzv.size.x = 0
	_brh = _rot(caixa, "", 42)
	_hud.visible = false

func _rot(pai: Control, txt: String, y: float) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(260, 20)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l

func _barra(pai: Control, y: float, h: float, cor: Color) -> ColorRect:
	var borda := ReferenceRect.new()
	borda.border_color = Color(1, 1, 1, 0.5)
	borda.editor_only = false
	borda.position = Vector2(0, y)
	borda.size = Vector2(260, h)
	borda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(borda)
	var b := ColorRect.new()
	b.color = cor
	b.position = Vector2(0, y)
	b.size = Vector2(260, h)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(b)
	return b

# =====================================================================
## G.caught: anota o motivo (o susto acontece em _pegou)
func _pega(msg: String) -> void:
	if _pego:
		return
	_pego = true
	_pego_msg = msg

## O susto: o bicho surge na cara do Mateus, e a cena recomeça
func _pegou() -> bool:
	_esconde(false)
	jog.pode_mover = false
	jog.altura_olhos = 1.62
	jog.lanterna.visible = true
	lobo.modo = "manual"
	lobo.visivel = true
	var f := -jog.cam.global_transform.basis.z
	f.y = 0
	f = f.normalized()
	lobo.x = jog.global_position.x + f.x * 2.2
	lobo.z = jog.global_position.z + f.z * 2.2
	lobo.virar(jog.global_position.x, jog.global_position.z)
	lobo.pose = "jumpscare"
	var mira := Vector3(lobo.x, mundo.chao(lobo.x, lobo.z) + 1.5, lobo.z)
	await get_tree().create_timer(0.25).timeout   # o instante de silêncio antes do bote
	Estado.tocar("js_novo", null, 0.0)
	lobo.rugir(1.4)
	Estado.tremor = 1.5
	Estado.tinta_vermelha = 0.45
	var t := 0.0
	while t < 1.1:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		seguir_olhar(mira, dt, 20.0)
	await ui.fade(1, 0.25)
	Estado.tinta_vermelha = 0.0
	lobo.visivel = false
	await ui.card("Ele te pegou.", _pego_msg + " A cena vai recomeçar.", 3.0)
	await ui.fade(1, 0.01)
	return false

# =====================================================================
## Depois que ele entrou no matadouro: pegar a espingarda do vô, na estrada
func _espingarda() -> void:
	await pensar_w("O vô... ele ficou lá na estrada. E a espingarda dele.", 2.6)
	jog.pode_mover = true
	obj("Pegar a espingarda do vô (na estrada)")
	if Estado.has_meta("bot"):   # o robô vai direto até a espingarda
		put(VO8.x + 2.2, VO8.y + 1.4, VO8.x + 0.9, VO8.y + 0.5)
	await act("Pegar a espingarda do vô", VO8.x + 0.9, VO8.y + 0.5, 2.2, mundo.chao(VO8.x + 0.9, VO8.y + 0.5) + 0.1, 0.6)
	feito("Pegar a espingarda do vô (na estrada)")
	if is_instance_valid(_arma_chao):
		_arma_chao.visible = false
	Estado.tocar("chave", null, -6.0, 0.8)   # A.pickup
	jog.pode_mover = false
	await olhar(VO8.x, 0.3, VO8.y - 0.2, 0.6)
	await pensar_w("Ele tá respirando... Aguenta aí, vô. Eu volto.", 2.8)
	await pensar_w("Doze cartucho na caixa do seu Roberto. O vô deu um tiro... sobrou onze.", 3)
	await pensar_w("Se eu acertar ele, ele para um pouquinho. É o tempo de correr.", 2.6)
	jog.pode_mover = true
