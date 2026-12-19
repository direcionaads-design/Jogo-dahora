extends RefCounted
class_name Segredos
## SEGREDOS: pistas escondidas que contam o passado (o SEGREDOS do navegador, mesmas falas e lugares).
## Cada fase chama Segredos.colocar(fase) no começo (o main.gd já faz isso): os papéis das que
## estão na lista "fases" aparecem no mundo, com o aviso "[E] Ler ...". Os achados ficam em Estado.segredos
## (e são salvos), pra galeria e pro Final 8 (a herança: precisa de pelo menos 3).
##
## Para mudar um segredo de lugar: mude "pos" (x, y, z, giro). y < 0 = em cima do chão.

const LISTA := [
	{"id": "fiado", "nome": "O caderno de fiado", "onde": "Em algum balcão, logo no começo...", "fases": ["f0"],
		"rotulo": "Ler o caderno de fiado", "titulo": "Caderno de fiado — Vendinha do Jegue", "img": "fiado",
		"texto": "", "pos": [26.15, 0.98, 57.8, 0.0], "sem_papel": true},   # o livro azul "FIADO 1990" já vem no modelo do balcão
	{"id": "jornal", "nome": "O recorte de jornal", "onde": "Na casa dos avós, perto de onde se faz ligação.", "fases": ["f0", "f1", "f2", "f3b"],
		"rotulo": "Ler o recorte de jornal", "titulo": "O Eco do Morro Alto — 24 de março de 1984", "img": "jornal",
		"texto": "BICHO ESTRANHO ATACA CRIAÇÕES NA QUARESMA\nLavrador da região diz ter ferido o animal a tiro; ninguém achou o corpo\n\nMORRO ALTO — Moradores da zona rural vivem dias de medo depois que um animal ainda não identificado atacou criações em pelo menos quatro sítios desde o começo da quaresma. Bezerros foram achados mortos com marcas de mordida e unhadas, e galinhas sumiram dos poleiros sem deixar rastro.\n\nO lavrador J. Monteiro, de 25 anos, afirma ter visto o bicho na noite de terça-feira, perto do curral. \"Andava meio de quatro, magro, de pelo preto. Os olhos brilhavam vermelho que nem brasa\", contou à reportagem. Ele disparou duas vezes com a espingarda e diz ter acertado o animal, que fugiu para o mato.\n\nNa manhã seguinte, vizinhos seguiram um rastro de sangue até a beira do córrego, onde as marcas sumiram. Para o veterinário da cooperativa, trata-se de uma onça ou de cachorros do mato. Os mais velhos, porém, falam baixo em outra coisa, e pedem que ninguém ande sozinho pela estrada depois que o sol se põe.\n\n(Foto: o lavrador J. Monteiro, que diz ter atirado no bicho que matou três bezerros no Córrego Fundo.)\n\n— A caneta, no canto do papel:\n\"Ninguém acreditou em mim. — M.\"",
		"pos": [], "na_comoda": true},
	{"id": "foto", "nome": "A foto do paiol", "onde": "Num lugar cheio de sacos de milho.", "fases": ["f1"],
		"rotulo": "Ver a foto antiga", "titulo": "Foto em preto e branco, amarelada", "img": "foto_paiol",
		"texto": "", "pos": [22.25, 0.6, -24.0, -0.4],
		"pensa": ["Olha o vô, novinho... de bigode e tudo. Nem parece ele.", "E esse do lado, abraçado com ele? Cabelo comprido, barba... nunca vi esse homem.", "Devia ser amigo dele daquela época. Depois eu pergunto pro vô quem é."],
		"verso": "Quaresma de 84.\n\nSomente ele acreditou em mim."},
	{"id": "pagina", "nome": "A página rasgada", "onde": "No mato, perto da casa que ninguém visita.", "fases": ["f3a"],
		"rotulo": "Pegar a página rasgada", "titulo": "Página arrancada de um livro velho", "img": "pagina",
		"texto": "Letra antiga, tinta marrom:\n\n\"...e aquele que desejar não temer mais coisa alguma, despirá suas vestes, e as virará do avesso, e rolará na terra onde besta se deitou, na sexta-feira da quaresma.\n\nE será fera até o cantar do galo.\n\nE o pacto só se desfaz pela mão de outro, que desvire o que foi virado. Mas quem o fizer haverá de encarar a fera de perto.\"",
		"pos": [-28.0, -1.0, -102.3, 0.9]},
	{"id": "bilhete", "nome": "O bilhete no matadouro", "onde": "Na mesa do escritório do matadouro velho.", "fases": ["f9b"],
		"rotulo": "Ler o bilhete", "titulo": "Bilhete preso debaixo de uma pedra", "img": "bilhete",
		"texto": "Papel dobrado, letra tremida:\n\n\"Se alguém achar isso.\n\nO livro me prometeu que eu nunca mais ia sentir medo, depois que a Zilda morreu. Mentiu. Agora o medo sou eu.\n\nToda sexta eu esqueço quem eu sou. Acordo com gosto de sangue na boca.\n\nSe achar minha roupa virada, desvira. Pelo amor de Deus, desvira.\n\n— O.\"",
		"pos": []},
	{"id": "santinho", "nome": "O santinho na capela", "onde": "Na festa, preso na parede da capela.", "fases": ["f4"],
		"rotulo": "Ler o santinho preso na parede", "titulo": "Santinho de missa de sétimo dia, preso com um prego na parede da capela", "img": "santinho",
		"texto": "Na frente, uma Nossa Senhora desbotada:\n\"Missa de 7º dia de ZILDA FERREIRA — Capela de São José, 1983.\"\n\nAtrás, a lápis, com a letra tremida do Osmair:\n\n\"São José, eu sei que o senhor viu. Eu fui no livro porque não aguentei a casa vazia. Achei que se eu virasse bicho a dor ia embora junto.\n\nNão foi. Ela só mudou de lugar.\n\nToda sexta eu venho aqui antes de escurecer e acendo uma vela pro senhor me segurar. O senhor não segura.\n\nSe o padre achar isso: tranca a porta da capela nas sextas. E não deixa as crianças ficarem na rua depois da festa.\"\n\nAmarrado no prego, um raminho de flor seca.",
		"pos": [-7.95, 1.38, 157.44, PI / 2]},
]

## Põe no mundo os segredos desta fase (filhos do nó da fase: somem sozinhos quando ela acaba)
static func colocar(fase: Fase) -> void:
	for s in LISTA:
		if not (Estado.fase in s["fases"]):
			continue
		var p: Array = s["pos"]
		if s.get("na_comoda", false):   # o jornal: deitado na cômoda do telefone, na sala
			var c := fase.mundo.ponto("comoda")
			p = [c.x - 0.02, 0.865, c.y + 0.3, PI + 0.2]
		if p.is_empty():
			continue   # (o lugar depende de uma fase que ainda não foi portada)
		var y: float = p[1] if p[1] >= 0.0 else fase.mundo.chao(p[0], p[2]) + 0.02
		var no: Node3D = Node3D.new() if s.get("sem_papel", false) else _papel(s)
		no.name = "Segredo_" + s["id"]
		fase.add_child(no)
		no.global_position = Vector3(p[0], y, p[2])
		no.rotation.y = p[3]
		var it := Interagivel.criar(no, no.global_position + Vector3(0, 0.05, 0), s["rotulo"], func(_j): ler(fase, s), 1.5)
		it.raio = 0.3

## Abre a tela de leitura; na primeira vez, conta como segredo encontrado
static func ler(fase: Fase, s: Dictionary) -> void:
	if fase.has_meta("lendo"):
		return
	fase.set_meta("lendo", true)
	var novo: bool = not (s["id"] in Estado.segredos)
	if novo:
		Estado.segredos.append(s["id"])
		Estado.salvar()
	var n := Estado.segredos.size()
	var rodape := ("Segredo encontrado (%d de %d)" % [n, LISTA.size()]) if novo else ("Segredo %d de %d" % [LISTA.find(s) + 1, LISTA.size()])
	var pode := fase.jog.pode_mover
	fase.jog.pode_mover = false
	await fase.ui.mostrar_papel(s["titulo"], s["texto"], rodape, load("res://assets/img/%s.jpg" % s["img"]), s.get("verso", ""))
	fase.jog.pode_mover = pode
	fase.remove_meta("lendo")
	for t in s.get("pensa", []):
		await fase.pensar_w(t, 3.0)
	if novo:
		fase.pensar("Segredo encontrado: %s (%d/%d)" % [s["nome"], n, LISTA.size()], 2.6)

## O papel em cima do móvel: a folha com a imagem de verdade, deitada (ou pregada na parede, o santinho)
static func _papel(s: Dictionary) -> Node3D:
	var r := Node3D.new()
	r.name = "Segredo_" + s["id"]
	var tam := Vector2(0.17, 0.232)
	match s["id"]:
		"foto":
			tam = Vector2(0.12, 0.12)
		"santinho":
			tam = Vector2(0.11, 0.17)
		"bilhete":
			tam = Vector2(0.12, 0.09)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = tam
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/img/%s.jpg" % s["img"])
	m.roughness = 0.95
	q.material_override = m
	if s["id"] == "santinho":   # em pé, pregado na parede (olha pra +x)
		q.rotation.y = PI / 2
		q.position = Vector3(0.008, 0.085, 0)
	else:   # deitado (folha virada pra cima)
		q.rotation.x = -PI / 2
		q.position.y = 0.004
	r.add_child(q)
	return r
