extends Fase
## FASE 4: a festa da capela (sábado, 19h50). Portada de f4(), lucasFesta(), festaConversas(),
## homemFesta(), mostraNumero(), dance(), atrasCapela() e fimFicar() de referencia/index.html.
##
## Cozinha: os avós num querem deixar o Mateus ir → (escolha escondida: ficar em casa = Final 3)
## → pôr ração pro Billy (e, se quiser, pendurar a medalhinha de São Bento na coleira dele)
## → o Lucas assobia na estrada → a festa: fogueira, forró, barracas, o povo pra conversar,
## o homem de capa → (escolha: "bora embora" = caminho do Final 4, ainda não portado)
## → pastelzinho, canjica e a dança com a Ana (minigame de ritmo) → atrás da capela:
## os olhos vermelhos que sobem e o susto do Lucas → a volta pela estrada → o Lucas entra no milharal.
##
## Simplificações (pra fazer depois): sem o placar no fim da dança; a música da festa é o radinho
## (no navegador era um forró feito no código); sem o "zumbido" (drone) de tensão.

const FESTA := Vector2(0, 155)                 # SPOT.festa
const HOMEM_FESTA := Vector2(-12.6, 145.2)     # o homem de capa, num canto escuro
const BANCO := Vector2(-9.0, 167.4)            # W.bancoCapela (atrás da capela)
const VAO := Vector2(-6.2, 182.65)             # W.vaoCapela: o vão escuro do lado da árvore grossa
const NUM_HOMEM := "9 0471-1313"

## Quem é quem na festa: chave do navegador → [modelo, nome na fala, falas]
const FALAS_FESTA := {
	"danc1": ["dancarino1", "Moço do xadrez", ["Ô sô, num atrapalha não, que eu tô no meio do xote!", "Cê é o neto do seu Monteiro, né? A cara do vô, uai."]],
	"danc2": ["dancarina1", "Moça de vestido azul", ["Ai, que susto! Cê é o netinho da Dona Graça? Manda um abraço pra ela!", "O pastel de milho acabou ali? Fala que num acabou..."]],
	"danc3": ["dancarino2", "Moço de regata", ["Arrasta o pé, menino! Festa é pra dançar, num é pra ficar olhando!", "O Lucas dança melhor que você, hein? Hahaha!"]],
	"danc4": ["dancarino3", "Moço de camisa branca", ["Esse forró tá bão demais. Ano passado choveu e num veio ninguém.", "O sanfoneiro é meu primo. Toca desde os doze ano."]],
	"danc5": ["dancarina3", "Moça de camisa vinho", ["Cê num é daqui não, né? Tem cara de gente da cidade.", "Prova a canjica da Dona Cida, que é a melhor da região."]],
	"danc6": ["dancarino4", "Moço de camisa amarela", ["Tô devendo uma dança pra minha mulher faz dez ano. Hoje eu pago!", "Num conta pra ela que eu pisei no pé dela três vez."]],
	"danc7": ["dancarina4", "Moça de saia jeans", ["Cuidado na volta, viu? Diz que tem bicho rondando as criação por aí.", "O seu Roberto perdeu galinha essa semana. E o seu Antônio, um bezerro."]],
	"danc8": ["dancarina2", "Moça do vestido florido", ["Danço sozinha mesmo, que os homem daqui tudo pisa no pé.", "Na quaresma minha mãe nem queria que eu viesse. Mas festa da capela pode, né?"]],
	"sanfoneiro": ["sanfoneiro", "Sanfoneiro", ["Pede uma música, menino! Só num pede sertanejo universitário, que aí eu fecho a sanfona.", "Essa sanfona era do meu pai. Tem mais forró nela do que em mim."]],
	"zabumba": ["zabumbeiro", "Zabumbeiro", ["Tum, tum, tá! Essa zabumba tem mais idade que eu, sô.", "Se o sanfoneiro errar, cê finge que num ouviu."]],
	"triang": ["triangulista", "Triangulista", ["Triângulo é fácil? Tenta tocar três hora seguida pra cê ver!", "Tlin-tlin-tlin... Já num sinto mais os dedo."]],
	"juliano": ["juliano", "Seu Juliano", ["Ô, Mateus! Fechei a venda mais cedo pra num perder o forró. O Teimoso já tá no pasto, recolhido.", "E os bolinho da Dona Graça? Ela ficou de guardar um pra mim, hein!", "Com essa idade e ainda arrasto o pé, sô. Forró é que nem bicicleta."]],
	"lucas": ["lucas_hd", "Lucas", ["Já comeu o pastel? Vai logo, que tá acabando!", "Tem gente aqui que eu nunca vi na vida. Deve ser de outra cidade."]],
}

## Onde cada um fica na festa: [chave, x, z, olha x, olha z, animação]
const POSICOES := [
	["danc1", -2.2, 156.6, -1.5, 156.6, "Dancando_par_loop"],
	["danc2", -1.5, 156.6, -2.2, 156.6, "Dancando_par_loop"],
	["danc3", 2.6, 155.6, 1.0, 154.0, "Dancando_solo_loop"],
	["sanfoneiro", -4.0, 159.2, 0.0, 154.0, "Tocando_loop"],
	["zabumba", -5.3, 159.5, 0.0, 154.0, "Tocando_loop"],
	["triang", -2.7, 159.5, 0.0, 154.0, "Tocando_loop"],
	["danc4", -2.6, 151.9, -1.9, 151.9, "Dancando_par_loop"],
	["danc5", -1.9, 151.9, -2.6, 151.9, "Dancando_par_loop"],
	["danc6", 3.7, 152.3, 4.4, 152.3, "Dancando_par_loop"],
	["danc7", 4.4, 152.3, 3.7, 152.3, "Dancando_par_loop"],
	["danc8", -4.6, 154.8, 0.0, 154.0, "Dancando_solo_loop"],
	["juliano", 5.4, 156.2, 1.0, 154.0, "Dancando_solo_loop"],
]

var _coisas: Array[Node] = []       # o que a fase cria (some no fim)
var _hook := Callable()             # roda a cada quadro enquanto estiver ligado (G.hook)
var _seguir := false                # o Lucas vem atrás do Mateus (N.lucas.follow)
var _lucas_tok := 0                 # muda quando o passeio do Lucas pela festa tem que parar
var _falando := false               # G.falandoFesta: uma conversa da festa por vez
var _conta_falas := {}
var _festa_its: Array[Node] = []
var _anim_festa := {}               # a animação de cada um na festa (volta depois de conversar)

## Estrada de terra (roadX do navegador)
static func rx(z: float) -> float:
	return 16.0 + 3.0 * sin(z / 25.0)

func _process(dt: float) -> void:
	_vulto_tick(dt)
	if _hook.is_valid():
		_hook.call(dt)
	if _seguir:
		_lucas_segue(dt)

func rodar() -> void:
	main.hora("noite")
	jog.lanterna.visible = false
	await ui.card("Sábado, 19h50", "", 2.2)
	limite = LIMITE_FAZENDA
	luzes(["cozinha", "sala", "varanda", "fogao"])
	mundo.porta("casa", true, 0.0)
	# a cena é na cozinha: a vó perto do fogão, o vô do lado da pia
	var vo := npc("vo")
	var vovo := npc("vovo")
	var pv := mundo.H(-3.0, 0.05)
	var vf: Array = mundo.pontos["vo_fogao"]
	vo.por(pv.x, pv.y)
	vovo.por(vf[0], vf[1])
	var pm := mundo.H(-1.85, -1.0)
	var lm := mundo.HM(-3.4, -1.3)
	put(pm.x, pm.y, lm.x, lm.y)
	vo.olhar(jog.global_position)
	vovo.olhar(jog.global_position)
	jog.pode_mover = false
	await ui.fade(0, 1)
	vovo.tocar("Falando")
	await ui.falar("Vó", "Mateus, aonde cê pensa que vai arrumado desse jeito?")
	vovo.tocar("Parado")
	await ui.falar("Mateus", "Na festa da capela, vó. Com o Lucas.")
	vo.tocar("Falando")
	await ui.falar("Vô", "Nem pensar. É quaresma, sô. Noite de sábado num é hora de menino andar por aí.")
	vo.tocar("Parado")
	var ops := [
		["Vou rapidinho, vô. Prometo.", [["Vô", "Rapidinho... Conheço esse rapidinho."]]],
		["Todo mundo vai, vó!", [["Vó", "Se todo mundo pular da ponte cê pula também?"]]],
		["O Lucas vai comigo. A gente volta junto.", [["Vô", "O Lucas é outro sem juízo, sô."]]],
	]
	if not Estado.grosso_osmair:   # quem foi grosso com o Osmair num tem essa saída
		ops.append(["...A vó tem razão. Eu fico em casa.", [["Vó", "Cê tá falando sério, meu filho?"]]])
	var cf := await conversa(ops)
	if cf == 3:
		var cc: int = await ui.escolher(["Tô. Hoje eu fico em casa.", "Pensando bem... eu vou na festa."])
		if cc == 0:
			await fim_ficar()
			return
		await ui.falar("Vô", "Eu sabia que num ia durar.")
	await ui.falar("Vó", "Ai, meu Deus do céu...")
	await ui.falar("Vô", "Teimoso igual sua mãe.")
	await ui.falar("Vó", "Pelo menos num tira a medalha. E volta antes da meia-noite, ouviu?")
	await ui.falar("Vó", "Ah, e antes de sair, põe ração pro Billy. O saco tá na despensa, ali no canto da cozinha. A vasilha dele tá na varanda.")
	jog.pode_mover = true
	await racao_billy()
	# ---------- o Lucas assobia na estrada ----------
	var billy := npc("billy")
	var med := opcao("Pendurar a medalhinha de São Bento na coleira do Billy", billy.no.global_position.x, billy.no.global_position.z, func(_j):
		Estado.medalha_billy = true
		_medalha_no_billy(billy)
		Estado.tocar("latido_amigo", billy.no.global_position, -10.0)
		await pensar_w("(Mateus tira a medalhinha do pescoço e pendura na coleira do Billy)", 2.6)
		await pensar_w("Toma, garoto. Quem fica sozinho aqui de noite é você.", 2.8), 1.8, billy.no.global_position.y + 0.4, 0.4)
	med.uma_vez = true
	pensar("O Lucas tá assobiando lá na estrada.", 3)
	jog.lanterna.visible = true   # (lanterna do celular: a estrada de noite é um breu)
	var lucas := npc("lucas")
	lucas.por(rx(4) - 1.5, 4, Vector2(0, 4))
	obj("Encontrar o Lucas na estrada")
	await ate(func(): return dist(rx(4) - 1.5, 4) < 3.2)
	feito("Encontrar o Lucas na estrada")
	if is_instance_valid(med):
		med.queue_free()
	jog.pode_mover = false
	lucas.olhar(jog.global_position)
	lucas.tocar("Falando")
	await ui.falar("Lucas", "Bora, que o forró já começou!")
	lucas.tocar("Parado")
	billy.no.visible = false
	vo.no.visible = false
	vovo.no.visible = false
	await ui.card("A festa", "Capela de São José", 2.2)
	await festa()
	if desvio != "":
		return
	await a_volta()

# ---------- a ração do Billy ----------
func racao_billy() -> void:
	var billy := npc("billy")
	billy.por(4.5, 6.25)
	billy.no.rotation.y = -1.3
	billy.tocar("Parado")
	var vas := instancia("racao_billy", 0)     # a vasilha da varanda
	var saco := instancia("racao_billy", 2)    # o saco da despensa
	_partes_racao(vas, false, true, false)     # vasilha vazia
	_partes_racao(saco, true, false, false)    # só o saco
	obj("Pegar a ração na despensa (canto da cozinha)")
	obj("Pôr ração na vasilha do Billy (varanda)")
	var tem := [false]   # segurando a ração
	var dada := [false]
	limite = func(x: float, z: float) -> bool:   # o portão da fazenda: só libera depois da ração
		return LIMITE_FAZENDA(x, z) and (dada[0] or not (x > 11.2 and absf(z) < 70.0))
	limite_msg = "A vó pediu pra pôr ração pro Billy antes de sair."
	var vp := vas.global_position
	var it_vas := opcao("Pôr ração pro Billy", vp.x, vp.z, func(_j):
		if not tem[0]:
			pensar("Preciso pegar a ração na despensa.", 2.5)
		else:
			dada[0] = true, 1.6, vp.y + 0.15, 0.3)
	var sp := saco.global_position
	await act("Pegar ração", sp.x, sp.z, 1.8, sp.y + 0.35, 0.35)
	saco.visible = false
	tem[0] = true
	feito("Pegar a ração na despensa (canto da cozinha)")
	pensar("Você pegou a ração.", 2)
	await ate(func(): return dada[0])
	it_vas.queue_free()
	_partes_racao(vas, false, true, true)     # agora com ração
	feito("Pôr ração na vasilha do Billy (varanda)")
	Estado.tocar("comer", vp, -8.0)
	get_tree().create_timer(0.4).timeout.connect(func(): saco.visible = true)   # o saco volta pro lugar dele
	billy.olhar(Vector3(4.0, 0, 6.65))
	await billy.caminho([Vector2(4.0, 6.65)], 2.0, "Andando")
	billy.no.rotation.y = PI
	billy.tocar("Comendo")
	pensar("O Billy abana o rabo, feliz.", 2.8)
	await esperar(1.2)
	limite = LIMITE_FAZENDA
	limite_msg = ""

## Mostra/esconde as partes do modelo da ração (o saco, a vasilha de alumínio e os croquetes)
func _partes_racao(raiz: Node3D, saco: bool, vasilha: bool, racao: bool) -> void:
	var some := StandardMaterial3D.new()
	some.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	some.albedo_color = Color(0, 0, 0, 0)
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with("Saco"):
			mi.visible = saco
		else:
			mi.visible = vasilha
			for i in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(i)
				if m and m.resource_name == "Croquete":
					mi.set_surface_override_material(i, null if racao else some)

## A medalhinha de São Bento na coleira (presa no osso do pescoço do Billy)
func _medalha_no_billy(billy: NPC) -> void:
	var esq := billy.no.find_child("Skeleton3D", true, false) as Skeleton3D
	if esq == null or esq.find_bone("Pescoco") < 0:
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = "Pescoco"
	esq.add_child(ba)
	var med := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.025
	cil.bottom_radius = 0.025
	cil.height = 0.007
	med.mesh = cil
	med.material_override = _mat(Color(0.78, 0.63, 0.22), 0.3, 0.8)
	med.rotation.x = PI / 2
	med.position = Vector3(0, -0.112, 0.1)
	ba.add_child(med)

# ---------- a festa ----------
func festa() -> void:
	limite = func(x: float, z: float) -> bool: return x > -20 and x < 22 and z > 128 and z < 190
	limite_msg = "Melhor num sair da festa sozinho."
	luzes(["fogueira", "barraca1", "barraca2", "capela"])
	# a fogueira acesa no lugar da apagada
	var apagada := instancia("fogueira_apagada")
	if apagada:
		apagada.visible = false
	var fogo := mundo.criar("fogueira_acesa", Vector3(0, mundo.chao(0, 154), 154)) as Node3D
	fogo.scale = Vector3.ONE * 0.75
	_coisas.append(fogo)
	# as chamas: o material vem com emissão branca, que no Godot apaga a textura do fogo (vira um borrão branco)
	for mi: MeshInstance3D in fogo.find_children("Chama_*", "MeshInstance3D", true, false):
		var m := mi.mesh.surface_get_material(0)
		if m is StandardMaterial3D:
			var m2 := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
			m2.emission_enabled = false
			m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m2.blend_mode = BaseMaterial3D.BLEND_MODE_ADD   # fogo soma luz
			m2.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.material_override = m2
	main.amb.environment.ambient_light_energy = 0.22   # a festa é mais clara que a roça (ambient() do navegador)
	var ap := fogo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation("Chamas"):
		ap.get_animation("Chamas").loop_mode = Animation.LOOP_LINEAR
		ap.play("Chamas")
	radio("radio_franguinho", Vector3(-4, 1.4, 159.2), -8.0)   # o forró do trio (no lugar da música do navegador)
	# o povo
	for p in POSICOES:
		var info: Array = FALAS_FESTA[p[0]]
		var n := npc(info[0])
		n.por(p[1], p[2], Vector2(p[3], p[4]))
		n.tocar(p[5])
		_anim_festa[p[0]] = p[5]
	var lucas := npc("lucas")
	lucas.por(9.5, 150.5, Vector2(0, 154))
	var ana := npc("ana")
	ana.por(1.5, 157.35, Vector2(1.5, 158.4))
	put(11.2, 150.8, 0, 154.5)
	jog.lanterna.visible = false
	jog.pode_mover = false
	await ui.fade(0, 1.2)
	# (sem vulto na estrada nem uivo aqui: a escolha de ir embora tem que vir só da sensação)
	lucas.olhar(jog.global_position)
	await ui.falar("Lucas", "Olha isso! Fogueira, sanfona... Agora sim, sô!")
	await conversa([
		["Bora pegar um pastel primeiro.", [["Lucas", "Falou minha língua! O de milho daqui é o melhor do mundo."]]],
		["Cadê a Ana?", [["Lucas", "Ihh, mal chegou e já tá procurando a Ana! Tá ali perto da fogueira, ó."]]],
		["Meu vô ia ter um treco se me visse aqui.", [["Lucas", "Seu vô tá dormindo a essa hora. Relaxa e aproveita!"]]],
	])
	await esperar(2.5)
	await pensar_w("Sei lá... Tô com uma sensação ruim. Como se alguma coisa fosse acontecer hoje.", 3.4)
	var cr := 0
	if Estado.grosso_osmair:
		await pensar_w("...Deixa pra lá. É só impressão.", 2.2)
	else:
		cr = await ui.escolher(["(deixar pra lá e curtir a festa)", "Lucas... bora embora. Tô com uma sensação ruim."])
	if cr == 1:
		await embora_cedo(lucas, ana)
		return
	jog.pode_mover = true
	_lucas_passeia(lucas)
	_festa_conversas()
	obj("Comer pastelzinho de milho")
	obj("Tomar canjica")
	obj("Dançar forró com a Ana")
	var faltam := [3]
	var pastel := func():
		await act("Comprar pastelzinho de milho", -4, 147.2, 2.0)
		feito("Comer pastelzinho de milho")
		Estado.tocar("comer", null, -8.0)
		pensar("Pastelzinho de milho quentinho. Já valeu a bronca.", 3)
		faltam[0] -= 1
	var canjica := func():
		await act("Tomar canjica", 5, 147.2, 2.0)
		feito("Tomar canjica")
		Estado.tocar("comer", null, -8.0)
		pensar("Canjica com amendoim. Minha vó ia aprovar.", 3)
		faltam[0] -= 1
	var danca := func():
		await act("Chamar a Ana pra dançar", 1.5, 158.4, 2.6, -1.0, 0.6)
		await danca_com_ana(ana, lucas)
		faltam[0] -= 1
	pastel.call()
	canjica.call()
	danca.call()
	await ate(func(): return faltam[0] <= 0)
	for it in _festa_its:
		if is_instance_valid(it):
			it.queue_free()
	_festa_its.clear()
	_lucas_tok += 1
	jog.pode_mover = false
	lucas.olhar(jog.global_position)
	await ui.falar("Lucas", "Ô, Mateus! Dançando com a Ana, hein? Tô vendo que cê num veio só pelo pastel não!")
	await ui.falar("Lucas", "Bora embora? Amanhã cedo eu tenho que ajudar meu pai a tirar leite.")
	await conversa([
		["Bora. Minha vó deve tá acordada me esperando.", [["Lucas", "Então reza pra ela tá dormindo!"]]],
		["Mais uma música, vai!", [["Lucas", "Ih, apaixonou! Não, sô, bora, que meu pai me mata."]]],
		["Bora. Já tá tarde mesmo.", [["Lucas", "E a estrada essa hora é escura que só."]]],
	])
	jog.pode_mover = true

## "Bora embora": eles saem cedo da festa (o caminho do Final 4, fRuim, ainda não foi portado)
func embora_cedo(lucas: NPC, ana: NPC) -> void:
	await ui.falar("Lucas", "Embora?! A gente acabou de chegar, sô!")
	var p := jog.global_position
	ana.por(p.x - 1.2, p.z + 1.4, Vector2(p.x, p.z))
	ana.tocar("Falando")
	await ui.falar("Ana", "Mateus! Cê veio mesmo! E a minha dança?")
	await conversa([
		["Minha vó num tá passando bem. Preciso ir.", [["Ana", "Nossa! Vai, vai. Melhoras pra Dona Graça, viu?"]]],
		["Tô passando mal, Ana. Desculpa.", [["Ana", "Ah... Tudo bem. Mas cê continua me devendo essa dança!"]]],
		["Prometi pros meus avós voltar cedo.", [["Ana", "Cê? Obedecendo alguém? ...Tá bom, vai. Mas cê me deve."]]],
	])
	ana.no.visible = false
	await ui.falar("Lucas", "Mas eu nem comi pastel ainda...")
	await conversa([
		["Por favor, Lucas. Confia em mim.", [["Lucas", "Tá bom, tá bom... Mas cê me deve um pastel."]]],
		["Amanhã eu te pago dois pastel.", [["Lucas", "Dois? ...Fechado. Mas que é chato, é."]]],
		["Lembra do vídeo do Roberto? Daquele vulto?", [["Lucas", "...Lembro. Tá. Bora."]]],
	])
	await ui.fade(1, 1.2)
	radio_off()
	_limpar_festa()
	desvio = "fRuim"

## O Lucas passeia pela festa: pastel, conversa com o dançarino, dança, canjica... (lucasFesta)
func _lucas_passeia(l: NPC) -> void:
	_lucas_tok += 1
	var tok := _lucas_tok
	var vivo := func() -> bool: return _lucas_tok == tok
	await esperar(1.5)
	var roteiro := [
		[[Vector2(6.5, 149.5), Vector2(-2.6, 148.4)], [["Falando_loop", 3.2, Vector2(-4, 147.2)], ["Parado_loop", 2.2, Vector2(0, 155)]]],
		[[Vector2(0.6, 151.5), Vector2(3.7, 154.6)], [["Falando_loop", 2.6, Vector2(2.6, 155.6)], ["Dancando_solo_loop", 9.0, Vector2(2.6, 155.6)]]],
		[[Vector2(4.2, 151.2), Vector2(5.4, 148.2)], [["Falando_loop", 2.4, Vector2(5, 147.2)], ["Parado_loop", 1.6, Vector2(0, 155)]]],
		[[Vector2(2.4, 151.6), Vector2(0.2, 153.0)], [["Dancando_solo_loop", 8.0, Vector2(0, 155.5)], ["Parado_loop", 1.5, Vector2(0, 155.5)]]],
	]
	while vivo.call():
		for passo in roteiro:
			if not vivo.call() or not is_instance_valid(self):
				return
			for pt in passo[0]:
				if not vivo.call() or _falando_com_lucas:
					break
				await l.andar_ate(Vector3(pt.x, 0, pt.y), 1.3)
			for f in passo[1]:
				if not vivo.call():
					return
				if not _falando_com_lucas:
					l.olhar(Vector3(f[2].x, 0, f[2].y))
					l.tocar(f[0])
				await esperar(f[1])
		l.tocar("Parado_loop")

var _falando_com_lucas := false

## Dá pra conversar com cada um da festa (e com o homem de capa, no canto)
func _festa_conversas() -> void:
	for k in FALAS_FESTA:
		var info: Array = FALAS_FESTA[k]
		var n := npc(info[0])
		if not n.no.visible:
			continue
		var it := Interagivel.criar(n.no, n.no.global_position + Vector3(0, 1.2, 0), "Conversar", func(_j): _falar_festa(k), 1.9)
		it.raio = 0.45
		_festa_its.append(it)
	# o homem de capa, de braços cruzados, olhando a festa
	var h := npc("homem_capa")
	h.por(HOMEM_FESTA.x, HOMEM_FESTA.y, Vector2(0, 154))
	h.tocar("Bracos_cruzados_loop")
	var it2 := Interagivel.criar(h.no, h.no.global_position + Vector3(0, 1.2, 0), "Falar com o homem de capa", func(_j): _homem_festa(h), 1.9)
	it2.raio = 0.45
	_festa_its.append(it2)

func _falar_festa(k: String) -> void:
	if _falando or ui._caixa.visible:
		return
	_falando = true
	var info: Array = FALAS_FESTA[k]
	var n := npc(info[0])
	if k == "lucas":
		_falando_com_lucas = true
	jog.pode_mover = false
	var olhava := n.no.rotation.y
	n.olhar(jog.global_position)
	n.tocar("Falando_loop")
	var i: int = _conta_falas.get(k, -1) + 1
	_conta_falas[k] = i
	var p := n.no.global_position
	await olhar(p.x, p.y + 1.55, p.z, 0.35)
	var falas: Array = info[2]
	await ui.falar(info[1], falas[i % falas.size()])
	n.no.rotation.y = olhava
	n.tocar(_anim_festa.get(k, "Parado_loop"))
	jog.pode_mover = true
	_falando_com_lucas = false
	_falando = false

func _homem_festa(h: NPC) -> void:
	if _falando or ui._caixa.visible:
		return
	_falando = true
	jog.pode_mover = false
	const Q := "???"
	h.olhar(jog.global_position)
	var p := h.no.global_position
	await olhar(p.x, p.y + 1.62, p.z, 0.4)
	if Estado.grosso_osmair:   # quem foi grosso com o Osmair recebe a grosseria de volta
		h.tocar("Falando_loop")
		await ui.falar(Q, "Sai daqui, moleque. Num tenho conversa com menino malcriado.")
		h.tocar("Bracos_cruzados_loop")
		await pensar_w("Credo... Que homem grosso.", 2.2)
	elif Estado.sina_falou:
		h.tocar("Falando_loop")
		await ui.falar(Q, "Já te dei o número, moleque. Vai curtir sua festa.")
		h.tocar("Bracos_cruzados_loop")
	else:
		await ui.falar("Mateus", "Boa noite, moço... Por que o senhor tá de capa? Nunca vi o senhor por aqui. Nem o Lucas conhece.")
		h.tocar("Falando_loop")
		await ui.falar(Q, "Tô só de passagem. Vim a trabalho.")
		await ui.falar("Mateus", "Trabalho? Que trabalho?")
		await ui.falar(Q, "Eu caço coisas.")
		await ui.falar("Mateus", "Que tipo de coisa?")
		await ui.falar(Q, "Cê é curioso demais, moleque.")
		await ui.falar(Q, "Mas toma o meu número. Caso cê veja o que eu tô caçando... ou caso precise de ajuda.")
		await ui.falar("Mateus", "Mas como eu vou saber o que o senhor caça?")
		await ui.falar(Q, "Quando cê ver, cê vai reconhecer na hora.")
		# o papelzinho com o número (mostraNumero): fica na tela até fechar, pra dar tempo de anotar
		await ui.mostrar_papel("Um papelzinho dobrado, escrito a caneta", NUM_HOMEM + "\n\n(sem nome)\n\nAnote ou guarde de cabeça.", "", load("res://assets/img/numero_homem.png"))
		Estado.sina_falou = true
		h.tocar("Bracos_cruzados_loop")
		h.olhar(Vector3(0, 0, 154))
		await pensar_w("Que homem estranho... Caça o quê, num mato desses?", 2.8)
	jog.pode_mover = true
	_falando = false

# ---------- a dança com a Ana ----------
func danca_com_ana(ana: NPC, lucas: NPC) -> void:
	_falando = true
	jog.pode_mover = false
	ana.por(1.5, 157.35, Vector2(jog.global_position.x, jog.global_position.z))
	ana.tocar("Falando")
	await ui.falar("Ana", "Mateus! Cê veio mesmo! Então bora, que cê tá me devendo essa dança.")
	await conversa([
		["Bora! Mas eu danço mal, hein.", [["Ana", "Melhor ainda: aí quem manda sou eu."]]],
		["Achei que cê tinha esquecido.", [["Ana", "Eu? Esquecer? Nunca. Vem logo."]]],
		["Só se for agora!", [["Ana", "Assim que eu gosto!"]]],
	])
	ana.tocar("Dancando_par")
	jog.olhar_para(Vector3(1.5, mundo.chao(1.5, 157.35) + 1.45, 157.35), 0.6)
	var nota := await minigame_danca()
	ana.tocar("Falando")
	ana.olhar(jog.global_position)
	await ui.falar("Ana", "Uai, cê dança bem demais, sô! Quem te ensinou?" if nota > 0.6 else ("Até que cê num pisou muito no meu pé, viu?" if nota > 0.3 else "Cê dança igual um pé de milho no vento! Mas eu gostei."))
	await conversa([
		["Valeu, Ana. Foi... foi bom demais.", [["Ana", "Foi mesmo. Cê volta na Vendinha antes de ir embora?"]]],
		["Na próxima eu piso menos no seu pé.", [["Ana", "Vou cobrar, hein! Na próxima festa."]]],
		["Quer tomar uma canjica comigo?", [["Ana", "Hoje num dá, minha mãe tá me chamando. Mas amanhã cê passa na Vendinha?"]]],
	])
	# a Ana comenta do forasteiro de capa (sem dizer onde ele tá)
	await ui.falar("Ana", "Ô, Mateus... cê reparou num moço de capa preta aqui na festa? Chegou ontem, ninguém sabe de onde é.")
	await ui.falar("Ana", "Passou na Vendinha, comprou fósforo e nem falou o nome. Me deu um arrepio.")
	await conversa([
		["Num vi não.", [["Ana", "Melhor assim. Gente estranha na quaresma, né..."]]],
		["De capa? Num tá calor demais pra isso?", [["Ana", "Foi o que eu pensei! Mas ele nem suava."]]],
		["Deve ser algum parente de alguém.", [["Ana", "Pode ser... Mas parente de quem, que ninguém conhece?"]]],
	])
	ana.tocar("Parado")
	feito("Dançar forró com a Ana")
	_lucas_tok += 1   # o Lucas para de passear (ele vai aparecer atrás da capela)
	await atras_capela(ana, lucas)
	jog.pode_mover = true
	_falando = false

## Minigame da dança: os círculos aparecem e o anel vai fechando; clique (ou aperte o número) quando fechar.
## Devolve a nota de 0 a 1.
func minigame_danca() -> float:
	var caixa := Control.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(caixa)
	var tela := get_viewport().get_visible_rect().size
	var tit := _texto(caixa, "Clique no círculo ou aperte o número dele no teclado quando o anel fechar!", tela.y * 0.09, 20, Color.WHITE)
	var fb := _texto(caixa, "", tela.y * 0.09 + 32, 17, Color(0.95, 0.76, 0.18))
	var bt := 60.0 / 118.0
	var cores := [Color("#f2c12e"), Color("#d62f2f"), Color("#2f8fd6"), Color("#3fae4a"), Color("#e86a2a")]
	var passos := [[0, 30, 62], [2, 70, 62], [3, 50, 45], [4, 30, 40], [5, 70, 40], [6, 50, 70], [6.5, 40, 72], [7, 60, 72],
		[9, 22, 55], [10, 78, 55], [11, 50, 32], [11.5, 62, 38], [12, 38, 38], [14, 26, 62], [15.5, 50, 46], [16, 74, 62]]
	var t0 := 2.0
	var ap := 1.6
	var notas: Array = []
	for i in passos.size():
		var p: Array = passos[i]
		notas.append({"t": t0 + p[0] * 2.0 * bt, "pos": Vector2(p[1] / 100.0 * tela.x, p[2] / 100.0 * tela.y),
			"cor": cores[i % cores.size()], "tecla": i % 9 + 1, "ok": -1.0, "some": 0.0})
	var agora := [0.0]
	var fonte := ThemeDB.fallback_font
	caixa.draw.connect(func():
		for n in notas:
			var dt: float = n.t - agora[0]
			if n.ok < 0.0 and dt < ap and dt > -0.5:
				caixa.draw_circle(n.pos, 46, Color(0, 0, 0, 0.35))
				caixa.draw_circle(n.pos, 36, n.cor)
				caixa.draw_arc(n.pos, 46, 0, TAU, 48, Color.WHITE, 3.0)
				caixa.draw_arc(n.pos, 46.0 * (1.0 + maxf(0.0, dt) / ap * 1.8), 0, TAU, 64, n.cor, 3.0)
				caixa.draw_string(fonte, n.pos + Vector2(-7, 9), str(n.tecla), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.1, 0.08, 0.06))
			elif n.some > 0.0:   # o círculo acertado cresce e some
				var k: float = n.some / 0.18
				caixa.draw_circle(n.pos, 36.0 * (1.35 - 0.35 * k), Color(n.cor, k)))
	var modo := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var no_bot := Estado.has_meta("bot")
	var teclas_antes := []
	teclas_antes.resize(10)
	teclas_antes.fill(false)
	var clique_antes := false
	var pts := 0.0
	var feitos := 0
	var julgar := func(n: Dictionary) -> void:
		var d: float = absf(agora[0] - n.t)
		if d < 0.2:
			n.ok = 1.0
			fb.text = "Arretado!"
		elif d < 0.45:
			n.ok = 0.6
			fb.text = "Bom!"
		else:
			n.ok = 0.2
			fb.text = "Fora do compasso"
		n.some = 0.18
		Estado.tocar("chave", null, -16.0, 2.4 if n.ok > 0.5 else 1.2)
	while feitos < notas.size():
		await get_tree().process_frame
		var dt_q := get_process_delta_time()
		# em passinhos de no máximo 1/60 s (pra funcionar igual com o jogo lento ou acelerado)
		var passos_q := maxi(1, ceili(dt_q / (1.0 / 60.0)))
		for _s in passos_q:
			agora[0] += dt_q / passos_q
			if no_bot:
				for n in notas:
					if n.ok < 0.0 and absf(n.t - agora[0]) < 0.05:
						julgar.call(n)
						pts += n.ok
						feitos += 1
		# teclas 1 a 9
		for k in range(1, 10):
			var ap_k := Input.is_physical_key_pressed(KEY_0 + k) or Input.is_physical_key_pressed(KEY_KP_0 + k)
			if ap_k and not teclas_antes[k]:
				var alvo = null
				for n in notas:
					var dtn: float = n.t - agora[0]
					if n.ok < 0.0 and n.tecla == k and dtn < ap and dtn > -0.5 and (alvo == null or n.t < alvo.t):
						alvo = n
				if alvo != null:
					julgar.call(alvo)
					pts += alvo.ok
					feitos += 1
			teclas_antes[k] = ap_k
		# clique no círculo
		var cl := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if cl and not clique_antes:
			var m := caixa.get_local_mouse_position()
			for n in notas:
				var dtn: float = n.t - agora[0]
				if n.ok < 0.0 and dtn < ap and dtn > -0.5 and m.distance_to(n.pos) < 48:
					julgar.call(n)
					pts += n.ok
					feitos += 1
					break
		clique_antes = cl
		for n in notas:
			if n.ok < 0.0 and n.t - agora[0] <= -0.5:   # passou do tempo
				n.ok = 0.0
				feitos += 1
				fb.text = "Perdeu o passo!"
			if n.some > 0.0:
				n.some = maxf(0.0, n.some - dt_q)
		caixa.queue_redraw()
	await esperar(0.5)
	Input.mouse_mode = modo
	caixa.queue_free()
	tit = null
	return pts / notas.size()

# ---------- atrás da capela: a lua, as lembranças, os olhos vermelhos e o susto do Lucas ----------
func atras_capela(ana: NPC, lucas: NPC) -> void:
	await conversa([
		["Ana... bora lá atrás da capela? Dizem que de lá dá pra ver a serra com a lua.", [["Ana", "Uai... bora! Tem até um banquinho lá atrás."]]],
		["Vamo dar uma volta? Lá atrás da capela tá mais sossegado.", [["Ana", "Bora. Tem um banco lá que dá pra ver a serra inteirinha com a lua."]]],
		["Cê já viu a lua lá de trás da capela?", [["Ana", "Se eu já vi? É o meu lugar preferido da festa! Vem."]]],
	])
	var bx := BANCO.x
	var bz := BANCO.y
	# ela contorna a capela pelo lado e, chegando, já senta no banco
	var sentada := [false]
	var senta := func():
		ana.por(bx - 0.42, bz + 0.05, Vector2(bx - 0.42, bz + 10))
		ana.tocar("Sentado")
		sentada[0] = true
	var anda := func():
		await ana.caminho([Vector2(-1.4, 157.8), Vector2(-1.4, 166.0), Vector2(bx - 0.42, bz + 0.05)], 1.7)
		senta.call()
	anda.call()
	jog.pode_mover = true
	obj("Ir com a Ana pro banco atrás da capela")
	await ate(func(): return dist(bx, bz) < 2.2)
	feito("Ir com a Ana pro banco atrás da capela")
	jog.pode_mover = false
	var t0 := Time.get_ticks_msec()
	await ate(func(): return sentada[0] or Time.get_ticks_msec() - t0 > 4000)
	senta.call()
	# o Mateus senta do lado dela
	put(bx + 0.42, bz + 0.05, bx + 0.42, bz + 10)
	var alt0 := jog.altura_olhos
	jog.altura_olhos = alt0 - 0.45
	await olhar(bx + 1.5, 3.4, bz + 30, 1.2)
	create_tween().tween_property(main.amb.environment, "ambient_light_energy", 0.4, 1.5)   # o luar (ambient(0.6) do navegador)
	await ui.falar("Ana", "Olha só. Quando eu era pequena eu achava que a lua morava atrás daquele morro.")
	await conversa([
		["É bonito demais aqui.", [["Ana", "Né? Quase ninguém vem aqui atrás. Fica todo mundo lá na fogueira."]]],
		["Na cidade num dá pra ver estrela assim.", [["Ana", "Por isso que eu num troco isso aqui por cidade nenhuma."]]],
		["Cê vem muito aqui?", [["Ana", "Toda festa. É o único lugar que dá pra escutar o forró baixinho e os grilo ao mesmo tempo."]]],
	])
	# os dois lembram de quando eram pequenos e brincavam juntos nas férias
	var pa := ana.no.global_position
	await olhar(pa.x, pa.y + 1.0, pa.z, 0.8)
	await ui.falar("Ana", "Cê lembra quando a gente era pequeno? Toda férias que cê vinha, a gente vivia brincando aqui no adro da capela.")
	await conversa([
		["Lembro! A gente brincava de pique-esconde aqui atrás.", [["Ana", "E cê sempre se escondia atrás do cruzeiro! Era o primeiro que eu achava."], ["Mateus", "Eu deixava cê achar, uai."]]],
		["Lembro do dia que eu caí do pé de jabuticaba.", [["Ana", "Nossa, cê chorou tanto! A Dona Graça veio correndo com o pano de prato na mão."], ["Mateus", "E ainda levei bronca por subir lá."]]],
		["Mais ou menos... faz tempo demais.", [["Ana", "Faz nada! Cê que tá ficando esquecido, uai."], ["Mateus", "Tá bom, tá bom... eu lembro do pique-esconde."]]],
	])
	await ui.falar("Ana", "E a gente pescava lambari no córrego com a peneira da minha mãe. Cê nunca pegou um.")
	await ui.falar("Mateus", "Pegava sim! Eu só soltava porque tinha dó.")
	await ui.falar("Ana", "Sei... E aquele dia que a gente brincou até escurecer e a sua vó saiu pela estrada gritando seu nome?")
	await conversa([
		["Ela falava que de noite tinha bicho no mato.", [["Ana", "...Minha vó falava a mesma coisa."]]],
		["Eu achava que era só pra gente ir pra casa.", [["Ana", "Eu também. ...Minha vó falava igualzinho, que de noite tinha bicho no mato."]]],
		["Levei a maior bronca da minha vida.", [["Ana", "Ela tava branca de medo. Disse que de noite tinha bicho no mato... minha vó falava a mesma coisa."]]],
	])
	await esperar(0.8)
	await ui.falar("Ana", "Mateus... posso te contar um trem? Cê vai rir de mim.")
	await ui.falar("Mateus", "Num vou rir não. Fala.")
	await ui.falar("Ana", "Às vezes, quando eu fecho a Vendinha de noite, parece que tem alguém me olhando lá do milharal.")
	# no vão escuro entre as árvores: nenhuma silhueta, só dois olhos vermelhos acesos, baixos como de bicho...
	var ex := VAO.x + 0.2
	var ez := VAO.y - 0.45
	var olhos := _olhos_vermelhos()
	var chao_o := mundo.chao(ex, ez)
	olhos.position = Vector3(ex, chao_o + 0.5, ez)
	olhos.rotation.y = atan2(jog.global_position.x - ex, jog.global_position.z - ez)
	olhos.visible = false
	radio_off()
	create_tween().tween_property(main.amb.environment, "ambient_light_energy", 0.18, 1.0)
	await esperar(0.6)
	await olhar(ex, chao_o + 0.9, ez, 1.1)
	olhos.visible = true
	Estado.tocar("coracao", null, -10.0)
	var pisca := [0.0]
	_hook = func(dt: float):   # de vez em quando eles piscam
		pisca[0] -= dt
		if pisca[0] < 0.0:
			olhos.visible = not olhos.visible
			pisca[0] = randf_range(1.6, 3.2) if olhos.visible else 0.12
	await pensar_w("...Que que é aquilo ali no escuro? Do lado da árvore...", 2.6)
	var fov0 := jog.cam.fov
	create_tween().tween_property(jog.cam, "fov", fov0 * 0.45, 2.4).set_trans(Tween.TRANS_SINE)   # a vista fecha neles
	await pensar_w("Dois olhinho vermelho... Olhando pra cá.", 2.4)
	await pensar_w("Deve ser um bicho. Um cachorro do mato... uma raposa, sei lá.", 2.8)
	# ...e aí os olhos sobem, devagar, até uma altura que bicho nenhum alcança
	_hook = Callable()
	olhos.visible = true
	Estado.tocar("rosnado0", olhos.position, -20.0)
	Estado.musica("mus_tensao", -26.0)
	var sobe := create_tween().set_parallel()
	sobe.tween_property(olhos, "position:y", chao_o + 2.05, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var t_sobe := [0.0]
	_hook = func(dt: float):   # a câmera acompanha os olhos subindo
		t_sobe[0] += dt
		jog.olhar_para(olhos.global_position, 0.05)
	await esperar(2.6)
	_hook = Callable()
	Estado.tocar("coracao", null, -4.0)
	await pensar_w("Tá... tá subindo.", 1.8)
	await pensar_w("Nenhum bicho fica dessa altura... Só se ficasse em pé. Em duas pata.", 3.0)
	await pensar_w("O que que é aquilo?", 1.6)
	Estado.musica_volume(-80.0, 0.25)
	await esperar(0.9)
	olhos.visible = false   # no susto do Lucas eles já não estão mais lá
	# JUMPSCARE: o Lucas chega por trás e a câmera vira de supetão pra ele
	var p := jog.global_position
	lucas.por(p.x + 0.1, p.z - 0.75, Vector2(p.x, p.z))
	lucas.tocar("Falando")
	Estado.tocar("js_novo", null, 0.0)
	Estado.tocar("grito", Vector3(p.x + 0.1, p.y + 1.4, p.z - 0.75), -6.0)
	Estado.tremor = 1.1
	Estado.tinta_vermelha = 0.15
	jog.cam.fov = fov0 * 0.7
	create_tween().tween_property(jog.cam, "fov", fov0, 0.3)
	await olhar(p.x + 0.1, p.y + jog.altura_olhos + 0.1, p.z - 0.75, 0.12)
	ana.tocar("Assustado")
	get_tree().create_timer(0.3).timeout.connect(func(): Estado.tinta_vermelha = 0.0)
	await ui.falar("Lucas", "BUUU! O que é que os dois pombinho tão fazendo aí atrás, hein?!")
	ana.tocar("Sentado")
	jog.altura_olhos = alt0
	await ui.falar("Ana", "LUCAS! Cê quer me matar do coração, menino?!")
	await conversa([
		["Cê é doido, Lucas? Quase morri!", [["Lucas", "Hahaha! Tinha que ver a sua cara, sô!"]]],
		["Lucas... cê viu aquilo lá no fundo? Uns olho vermelho?", [["Lucas", "Olho vermelho? Deve ser vagalume, uai. Para de inventar moda."]]],
		["A gente tava só olhando a lua.", [["Lucas", "A lua, sei... Hahaha!"]]],
	])
	main.amb.environment.ambient_light_energy = 0.22
	ana.tocar("Parado")
	ana.olhar(jog.global_position)
	await ui.falar("Ana", "Minha mãe deve tá me procurando. Tchau, Mateus. Passa na Vendinha amanhã!")
	var sai := func():
		await ana.caminho([Vector2(-1.4, 166.0), Vector2(-1.4, 157.8), Vector2(3, 150)], 1.8)
		ana.no.visible = false
	sai.call()
	lucas.tocar("Parado")
	Estado.musica_volume(-80.0, 0.5)
	radio("radio_franguinho", Vector3(-4, 1.4, 159.2), -8.0)

## Dois olhinhos vermelhos acesos (com um halo escuro em volta)
func _olhos_vermelhos() -> Node3D:
	var raiz := Node3D.new()
	mundo.add_child(raiz)
	_coisas.append(raiz)
	for s in [-1.0, 1.0]:
		var o := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.042
		esf.height = 0.084
		o.mesh = esf
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.14, 0.06)
		o.material_override = m
		o.position = Vector3(s * 0.075, 0, 0)
		raiz.add_child(o)
		var halo := MeshInstance3D.new()
		var e2 := SphereMesh.new()
		e2.radius = 0.085
		e2.height = 0.17
		halo.mesh = e2
		var m2 := StandardMaterial3D.new()
		m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m2.albedo_color = Color(0.42, 0.03, 0.02)
		halo.material_override = m2
		halo.position = Vector3(s * 0.075, 0, -0.09)
		raiz.add_child(halo)
	return raiz

# ---------- a volta pela estrada ----------
func a_volta() -> void:
	var lucas := npc("lucas")
	limite = func(x: float, z: float) -> bool: return x > -20 and x < 30 and z > 60 and z < 190
	limite_msg = "Melhor ir pela estrada com o Lucas."
	_seguir = true
	obj("Voltar pra casa pela estrada com o Lucas")
	await ate(func(): return jog.global_position.z < 138)
	jog.pode_mover = false
	lucas.olhar(jog.global_position)
	await ui.falar("Lucas", "Cê viu o seu Zé dançando? Parecia um pé de milho no vento!")
	await ui.falar("Mateus", "E você, que nem chamou ninguém pra dançar?")
	await ui.falar("Lucas", "Pelo menos eu num fiquei vermelho igual um tomate quando a Ana sorriu!")
	# corte: eles andam um bom pedaço e a festa fica para trás
	await ui.fade(1, 1.2)
	radio_off()
	_limpar_festa()
	luzes([])
	main.hora("noite")
	await ui.card("Meia hora depois", "A estrada de volta", 2.2)
	put(rx(86), 86, rx(70), 70)
	lucas.por(rx(86) + 1.3, 87, Vector2(rx(70), 70))
	jog.lanterna.visible = true
	await ui.fade(0, 1.4)
	jog.pode_mover = true
	await pensar_w("A música da festa sumiu faz tempo. Agora é só a estrada escura.", 3)
	await ui.falar("Lucas", "Engraçado... Lá na festa tava cheio de grilo. Aqui tá tão quieto.")
	await ate(func(): return jog.global_position.z < 77)
	feito("Voltar pra casa pela estrada com o Lucas")
	_seguir = false
	lucas.tocar("Parado")
	var p := jog.global_position
	if lucas.no.global_position.distance_to(p) > 5:
		lucas.por(p.x - 1.2, p.z + 1.5)
	lucas.olhar(p)
	jog.pode_mover = false
	await ui.falar("Lucas", "Peraí, segura aí. Vou jogar um banhido ali no milharal.")
	await conversa([
		["Sério? Aqui no escuro?", [["Lucas", "Rapidinho, uai! Num sai daí não."]]],
		["Vai logo, que esse lugar tá me dando arrepio.", [["Lucas", "Arrepio? Ficou com medo da história do lobisomem, foi? Já volto!"]]],
		["Cuidado com cobra, hein.", [["Lucas", "Cobra tem mais medo de mim do que eu dela! Num sai daí não."]]],
	])
	# ele entra pela trilha do labirinto de milho (MPATH do navegador)
	await lucas.caminho([Vector2(13.6, 72.0), Vector2(9.8, 72.0), Vector2(7.6, 72.0)], 1.5)
	lucas.no.visible = false
	jog.pode_mover = true

## O Lucas vem atrás do Mateus (anda quando fica longe, para quando chega perto)
func _lucas_segue(dt: float) -> void:
	var l := npc("lucas")
	var alvo := jog.global_position + jog.global_transform.basis.x * 1.1 + jog.global_transform.basis.z * 0.8
	var d := Vector2(alvo.x - l.no.global_position.x, alvo.z - l.no.global_position.z)
	if d.length() > 1.4:
		var vel := 3.4 if d.length() > 4.0 else 1.5
		var passo := d.normalized() * minf(d.length(), vel * dt)
		var nx := l.no.global_position.x + passo.x
		var nz := l.no.global_position.z + passo.y
		l.no.global_position = Vector3(nx, mundo.chao(nx, nz), nz)
		l.no.rotation.y = atan2(d.x, d.y)
		l.tocar("Correndo" if vel > 2.0 else "Andando")
	else:
		l.tocar("Parado")

func _limpar_festa() -> void:
	_lucas_tok += 1
	for it in _festa_its:
		if is_instance_valid(it):
			it.queue_free()
	_festa_its.clear()
	for k in FALAS_FESTA:
		if k != "lucas":
			npc(FALAS_FESTA[k][0]).no.visible = false
	npc("homem_capa").no.visible = false
	npc("ana").no.visible = false
	for c in _coisas:
		if is_instance_valid(c):
			c.queue_free()
	_coisas.clear()
	var apagada := instancia("fogueira_apagada")
	if apagada:
		apagada.visible = true

# ---------- FINAL 3: ficar em casa (fimFicar) ----------
func fim_ficar() -> void:
	var vo := npc("vo")
	var vovo := npc("vovo")
	await ui.falar("Vó", "Graças a Deus... Ô meu filho, cê num sabe o peso que tirou do meu peito.")
	await ui.falar("Vô", "Agora sim cê tá falando como gente, sô.")
	await ui.falar("Vó", "Vou passar um café e esquentar uns bolinho procê.")
	pensar("O Lucas tá assobiando lá na estrada.", 3)
	var lucas := npc("lucas")
	lucas.por(rx(4) - 1.5, 4, Vector2(0, 4))
	jog.pode_mover = true
	obj("Avisar o Lucas que você num vai")
	await ate(func(): return dist(rx(4) - 1.5, 4) < 3.2)
	feito("Avisar o Lucas que você num vai")
	jog.pode_mover = false
	lucas.olhar(jog.global_position)
	await ui.falar("Lucas", "Bora? O forró já começou, dá pra ouvir a sanfona daqui!")
	await conversa([
		["Num vou não, Lucas. Meus avós num deixaram.", [["Lucas", "Ah, para! Desde quando cê obedece alguém?"]]],
		["Tô com um pressentimento ruim. Fica também.", [["Lucas", "Pressentimento? Cê tá é com medo da história do lobisomem!"]]],
		["Vai você. Eu fico por aqui hoje.", [["Lucas", "Sério? Logo hoje que a Ana perguntou de você?"]]],
	])
	await conversa([
		["É sério. Num vai sozinho não, Lucas.", [["Lucas", "Sozinho nada, a festa tá cheia de gente. Relaxa."]]],
		["Fala pra Ana que eu passo na Vendinha amanhã.", [["Lucas", "Falo. Mas ela vai ficar chateada, hein."]]],
		["Cuidado na volta, a estrada é escura.", [["Lucas", "Cê tá parecendo minha mãe, sô!"]]],
	])
	await ui.falar("Lucas", "Cê que sabe. Amanhã eu te conto como foi. Fui!")
	lucas.caminho([Vector2(rx(20), 20), Vector2(rx(60), 60), Vector2(rx(110), 110)], 1.8)
	await pensar_w("...Ele vai ficar bem. Tem um monte de gente lá.", 3)
	jog.pode_mover = true
	# a noite em casa
	await ui.card("Mais tarde", "Sábado, 23h30", 2.2)
	lucas.no.visible = false
	vo.no.visible = false
	vovo.no.visible = false
	luzes([])
	var cama := mundo.ponto("camaMateus")
	var pq := mundo.H(3.4, -1.4)
	put(pq.x, pq.y, cama.x, cama.y - 0.8)
	jog.lanterna.visible = true
	await ui.fade(0, 1)
	obj("Ir dormir")
	await act("Deitar na cama", cama.x, cama.y - 0.1, 1.9, 0.8, 0.6)
	feito("Ir dormir")
	jog.pode_mover = false
	jog.lanterna.visible = false
	# deitado: os olhos baixam e a vista vai pro teto
	var alt0 := jog.altura_olhos
	create_tween().tween_property(jog, "altura_olhos", 0.75, 1.0)
	await olhar(cama.x - 1.2, 3.0, cama.y + 2.9, 1.0)
	await ui.fade(0.82, 1.0)
	await pensar_w("Dá pra ouvir a sanfona lá longe... bem baixinho.", 3.2)
	await pensar_w("Será que o Lucas tá dançando com a Ana?", 2.8)
	await esperar(2)
	await pensar_w("...A música parou.", 2.6)
	Estado.tocar("uivo", Vector3(-30, 2, 90), 0.0)
	await esperar(4)
	await pensar_w("Esse uivo de novo.", 2.4)
	await esperar(2.5)
	Estado.tocar("grito", Vector3(-20, 1, 80), -10.0)   # o mesmo grito do Lucas no milharal, lá longe
	await esperar(1.5)
	Estado.tocar("coracao", null, -8.0)
	await pensar_w("...Isso foi um grito?", 2.6)
	await pensar_w("Deve ser coisa da minha cabeça. Deve ser.", 3)
	await ui.fade(1, 2.5)
	jog.altura_olhos = alt0
	# a manhã seguinte
	await ui.card("Domingo, 7h10", "", 2.4)
	main.hora("manha")
	var antonio := npc("antonio")
	var p1 := mundo.H(2.6, 6.4)
	var p2 := mundo.H(1.4, 5.6)
	var p3 := mundo.H(2.4, 5.8)
	vo.por(p1.x, p1.y, Vector2(6, 9))
	vovo.por(p2.x, p2.y, Vector2(6, 9))
	antonio.por(6, 9, p3)
	var pm := mundo.H(0.6, 2.6)
	put(pm.x, pm.y, 6, 9)
	await ui.fade(0, 1)
	antonio.tocar("Assustado")
	# o Mateus ouve a gritaria lá fora e tem que sair pra varanda
	jog.pode_mover = true
	Estado.tocar("grito", Vector3(6, 1.5, 9), -18.0)
	await pensar_w("Quem tá gritando lá fora uma hora dessas?", 2.6)
	obj("Ver o que tá acontecendo lá fora")
	await ate(func(): return not dentro(jog.global_position.x, jog.global_position.z) and jog.global_position.z > 4.6)
	feito("Ver o que tá acontecendo lá fora")
	jog.pode_mover = false
	var pa := antonio.no.global_position
	await olhar(pa.x, pa.y + 1.5, pa.z, 0.6)
	for n in [antonio, vo, vovo]:
		n.olhar(jog.global_position)
	await ui.falar("Seu Antônio", "MONTEIRO! O Lucas tá aí? Pelo amor de Deus, fala que ele dormiu aí!")
	await ui.falar("Vô", "Aqui num tá não, Antônio. O que aconteceu?")
	await ui.falar("Seu Antônio", "Ele num voltou da festa! A cama dele tá arrumada do jeito que a mãe deixou!")
	await ui.falar("Vó", "Virgem Maria...")
	await ui.falar("Seu Antônio", "Mateus! Cê tava com ele? Cê viu ele voltar?")
	await conversa([
		["Eu num fui, seu Antônio. Ele foi sozinho...", [["Seu Antônio", "Sozinho? Meu Deus do céu, meu filho foi sozinho..."]]],
		["Eu falei pra ele num ir! Eu falei...", [["Seu Antônio", "E ele foi assim mesmo... Teimoso igual o pai."]]],
		["Ouvi um grito de madrugada, pro lado do milharal.", [["Seu Antônio", "Grito?! E ninguém fez nada?!"], ["Vô", "Calma, Antônio. Vamo procurar. Agora."]]],
	])
	await ui.falar("Vô", "Bora pro milharal. A estrada da festa passa por lá.")
	antonio.tocar("Parado")
	antonio.caminho([Vector2(rx(20), 20), Vector2(rx(38), 38)], 2.4)
	vo.caminho([Vector2(rx(18) - 1.5, 18), Vector2(rx(37) - 1.5, 37)], 2.0)
	vovo.no.visible = false
	limite = func(x: float, z: float) -> bool: return x > -40 and x < 46 and z > -36 and z < 60
	limite_msg = "Tenho que procurar o Lucas na beira do milharal."
	jog.pode_mover = true
	obj("Procurar o Lucas na beira do milharal")
	var tenis := _tenis(Vector3(rx(46) - 2.6, mundo.chao(rx(46) - 2.6, 46) + 0.01, 46))
	await act("Pegar o que tá no chão", rx(46) - 2.6, 46, 2.2, tenis.position.y + 0.1, 0.4)
	tenis.visible = false
	feito("Procurar o Lucas na beira do milharal")
	jog.pode_mover = false
	await pensar_w("O tênis do Lucas...", 2.6)
	var pj := jog.global_position
	antonio.por(rx(42), 42, Vector2(pj.x, pj.z))
	vo.por(rx(41) - 1.6, 41, Vector2(pj.x, pj.z))
	antonio.tocar("Assustado")
	await ui.falar("Seu Antônio", "...Esse é o tênis dele. É o tênis do meu filho!")
	await ui.falar("Seu Antônio", "LUCAS! LUCAAAS!")
	await ui.falar("Vô", "Tem marca de bicho no barro aqui, Antônio. E mato amassado pra dentro do milho...")
	await pensar_w("Se eu tivesse ido junto... Se eu tivesse insistido mais...", 3.6)
	await ui.fade(1, 1.6)
	# corte: a janela da casa do seu Osmair
	antonio.no.visible = false
	vo.no.visible = false
	limite = Callable()
	var ox := -27.5
	var oz := -108.0
	var os := npc("osmair")
	vulto(os, false)
	os.por(ox - 2.2, oz + 3.3, Vector2(ox - 2.2, oz + 9))
	os.tocar("Parado")
	var e := mundo.chao(ox - 2.2, oz + 3.3)
	var vela := OmniLight3D.new()
	vela.light_color = Color(1.0, 0.6, 0.25)
	vela.omni_range = 4.0
	mundo.add_child(vela)
	vela.global_position = Vector3(ox - 2.2, e + 1.0, oz + 3.0)
	_coisas.append(vela)
	put(ox - 2.2, oz + 6.2, ox - 2.2, oz + 3.3)
	await esperar(0.3)
	await ui.fade(0, 1.4)
	await olhar(ox - 2.2, e + 1.6, oz + 3.3, 2.2)
	await esperar(0.8)
	# os olhos amarelos dele acendem
	var olhos := _olhos_vermelhos()
	for o: MeshInstance3D in olhos.get_children():
		(o.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.8, 0.1) if o.mesh.radius < 0.05 else Color(0.2, 0.12, 0.0)
	olhos.scale = Vector3.ONE * 0.55
	olhos.position = Vector3(ox - 2.2, e + 1.62, oz + 3.3 + 0.1)
	olhos.rotation.y = 0.0
	Estado.tocar("risada", null, 0.0)   # risada macabra: grave, rouca, com eco
	await esperar(2.2)
	await pensar_w("...", 2.2)
	await esperar(1.0)
	await ui.fade(1, 1.8)
	os.no.visible = false
	for c in _coisas:
		if is_instance_valid(c):
			c.queue_free()
	_coisas.clear()
	await creditos("Final 3 de 8: ficar em casa", "Existem outros finais. Na festa, preste atenção nos sinais... e na sua intuição.")

## O tênis do Lucas, caído na beira do milharal
func _tenis(pos: Vector3) -> Node3D:
	var raiz := Node3D.new()
	mundo.add_child(raiz)
	_coisas.append(raiz)
	raiz.position = pos
	raiz.rotation.y = 0.7
	var sola := MeshInstance3D.new()
	var bs := BoxMesh.new()
	bs.size = Vector3(0.11, 0.03, 0.28)
	sola.mesh = bs
	sola.material_override = _mat(Color(0.9, 0.9, 0.86))
	sola.position.y = 0.015
	raiz.add_child(sola)
	var corpo := MeshInstance3D.new()
	var bc := BoxMesh.new()
	bc.size = Vector3(0.1, 0.07, 0.2)
	corpo.mesh = bc
	corpo.material_override = _mat(Color(0.18, 0.3, 0.55))
	corpo.position = Vector3(0, 0.065, -0.03)
	raiz.add_child(corpo)
	return raiz
