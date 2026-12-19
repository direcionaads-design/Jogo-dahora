extends Node3D
class_name Mundo
## Monta o mapa: a geometria feita em código no navegador (exportada em assets/mundo)
## e os modelos GLB nos lugares de dados/instancias.json.
##
## Coordenadas iguais às do navegador (x, y, z em metros; a casa dos avós em (0, 0),
## virada pra +z). Os morros já estão "assados" na geometria do mundo; os modelos
## recebem a altura do chão (campo "e") no lugar onde estão.

const MUNDO := ["chao", "cor", "parede", "milho", "veg"]
const COM_COLISAO := ["chao", "cor", "parede"]   # vegetação e milho sem colisão (no navegador o milharal tem paredes de colisão próprias)

var modelos := {}       # chave -> PackedScene
var instancias := []    # nós criados, na ordem do JSON (com "k" e "vis" em metadata)

var solidos := []      # caixas de colisão do navegador (W.aabb): StaticBody3D, na mesma ordem
var pontos := {}       # dados/pontos.json: planta da casa (casa), itens (it), vo_fogao, vo_sofa...
var portas := {}       # nome -> {"no": Node3D da folha, "fechada": índice, "aberta": índice}

signal pronto        # avisa quando a colisão está pronta (a física só enxerga depois de um quadro)
var esta_pronto := false
var _com_colisao: Array[MeshInstance3D] = []

func _ready() -> void:
	_carregar_mundo()
	_carregar_instancias()
	pontos = JSON.parse_string(FileAccess.open("res://dados/pontos.json", FileAccess.READ).get_as_text())
	# a porta da vendinha vem fechada na malha do mundo: separa a folha pra ela poder abrir
	# (dobradiça em (24, 59,5); fechada ocupa o vão em z, aberta fica pra dentro, em +x)
	var folha := separar("porta_vendinha", Vector3(23.8, -0.5, 59.4), Vector3(24.2, 2.6, 60.6), Vector3(24.0, 0, 59.48))
	portas["vendinha"] = {"no": folha, "fechada": 911, "aberta": 912, "ang": PI / 2, "ang_f": 0.0, "aberta_agora": false}
	# porta da frente da casa dos avós (feita à mão, veio aberta pra dentro: dobradiça em x -0,55)
	var frente := separar("porta_casa", Vector3(-0.7, -0.2, 2.7), Vector3(-0.25, 2.4, 3.86), Vector3(-0.55, 0, 3.8))
	portas["casa"] = {"no": frente, "fechada": 31, "aberta": 32, "ang": 0.0, "ang_f": -1.4, "aberta_agora": true}
	# porta do seu Osmair (no alto do morro): fechada no começo; abre na fase 8 (dobradiça em z -108,5)
	var osm := separar("porta_osmair", Vector3(-23.54, 9.0, -108.56), Vector3(-23.36, 13.4, -107.44), Vector3(-23.45, 0, -108.5))
	portas["osmair"] = {"no": osm, "fechada": 928, "aberta": -1, "ang": -1.6, "ang_f": 0.0, "aberta_agora": false}
	# porta do quarto dos avós: é uma peça do modelo casa_avos (Porta_quarto_avos_folha)
	for n in instancias:
		if n.get_meta("k", "") == "casa_avos":
			var f := n.find_child("Porta_quarto_avos_folha", true, false) as Node3D
			if f:
				portas["avos"] = {"no": f, "fechada": 1093, "aberta": 1094, "ang": f.rotation.y, "ang_f": 0.0, "aberta_agora": true}
	# placa e cartazes da Vendinha do Jegue (scripts/decoracao.gd)
	Decoracao.vendinha(self)
	# só agora (depois de separar as portas) a malha ganha colisão
	for mi in _com_colisao:
		mi.create_trimesh_collision()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_colisao_navegador()
	await get_tree().physics_frame
	esta_pronto = true
	pronto.emit()

# ---------- colisão do navegador ----------
## O navegador não usa malha pra colidir: usa caixas no chão (W.aabb) e círculos (W.circ, troncos e esteios).
## Essas listas foram exportadas do jogo rodando (dados/colisao.json) e viram corpos invisíveis aqui.
## "on" = 0 são as que estão desligadas no começo (porta aberta, folha encostada etc.).
func _colisao_navegador() -> void:
	var f := FileAccess.open("res://dados/colisao.json", FileAccess.READ)
	if f == null:
		return
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var raiz := Node3D.new()
	raiz.name = "ColisaoNavegador"
	add_child(raiz)
	for b in d["aabb"]:
		var w: float = b[2] - b[0]
		var p: float = b[3] - b[1]
		var cx: float = (b[0] + b[2]) * 0.5
		var cz: float = (b[1] + b[3]) * 0.5
		var y := chao(cx, cz)
		var corpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(max(w, 0.02), 4.0, max(p, 0.02))
		forma.shape = caixa
		corpo.add_child(forma)
		corpo.position = Vector3(cx, y + 1.5, cz)
		corpo.set_meta("tag", b[5])
		corpo.collision_layer = 2   # camada 2: não atrapalha o chao()
		raiz.add_child(corpo)
		if int(b[4]) == 0:
			forma.disabled = true
		solidos.append(corpo)
	for c in d["circ"]:
		var corpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var cil := CylinderShape3D.new()
		cil.radius = c[2]
		cil.height = 4.0
		forma.shape = cil
		corpo.add_child(forma)
		corpo.position = Vector3(c[0], chao(c[0], c[1]) + 1.5, c[1])
		corpo.collision_layer = 2
		raiz.add_child(corpo)

## Liga ou desliga uma caixa de colisão (o "b.on" do navegador)
func solido(i: int, ligado: bool) -> void:
	if i >= 0 and i < solidos.size():
		(solidos[i].get_child(0) as CollisionShape3D).set_deferred("disabled", not ligado)

## Abre ou fecha uma porta separada com separar(): gira a folha e troca as colisões
func porta(nome: String, aberta: bool, tempo := 0.8) -> void:
	var pt: Dictionary = portas.get(nome, {})
	if pt.is_empty() or pt["no"] == null:
		return
	solido(pt["fechada"], not aberta)
	solido(pt["aberta"], aberta)
	var mudou: bool = pt["aberta_agora"] != aberta
	pt["aberta_agora"] = aberta
	var alvo: float = pt["ang"] if aberta else pt["ang_f"]
	if tempo <= 0.02:   # "ja" no navegador: muda na hora, sem som
		(pt["no"] as Node3D).rotation.y = alvo
		return
	if mudou:
		Estado.tocar("porta_abre" if aberta else "porta_fecha", (pt["no"] as Node3D).global_position, -6.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(pt["no"], "rotation:y", alvo, tempo)

func porta_aberta(nome: String) -> bool:
	return portas.get(nome, {}).get("aberta_agora", false)

## Tira da malha do mundo os triângulos que ficam inteiros dentro da caixa (min, max)
## e põe num nó próprio, com o pivô em "pivo" (a dobradiça). Serve pra portas e janelas
## que no navegador mexem, mas que vieram "assadas" na geometria exportada.
func separar(nome: String, mn: Vector3, mx: Vector3, pivo: Vector3) -> Node3D:
	var caixa := AABB(mn, mx - mn)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var achou := 0
	var mat: Material = null
	for tipo in ["cor", "parede"]:
		var cena := get_node_or_null("mundo_" + tipo)
		if cena == null:
			continue
		for mi: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
			var m := mi.mesh as ArrayMesh
			if m == null or not mi.get_aabb().intersects(caixa):
				continue
			var xf := mi.global_transform
			var nova := ArrayMesh.new()
			for s in m.get_surface_count():
				var arr := m.surface_get_arrays(s)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
				var cores = arr[Mesh.ARRAY_COLOR]
				var norm = arr[Mesh.ARRAY_NORMAL]
				var fica := PackedInt32Array()
				for t in range(0, idx.size(), 3):
					var dentro := true
					for k in 3:
						if not caixa.grow(0.001).has_point(xf * vs[idx[t + k]]):
							dentro = false
							break
					if dentro:
						achou += 1
						for k in 3:
							var v: int = idx[t + k]
							if cores != null:
								st.set_color(cores[v])
							if norm != null:
								st.set_normal(norm[v])
							st.add_vertex(xf * vs[v] - pivo)
					else:
						fica.append_array([idx[t], idx[t + 1], idx[t + 2]])
				arr[Mesh.ARRAY_INDEX] = fica
				nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mi.mesh = nova
			mat = mi.material_override
	if achou == 0:
		push_warning("separar: nada achado pra " + nome)
		return null
	var no := MeshInstance3D.new()
	no.name = nome
	no.mesh = st.commit()
	no.material_override = mat
	no.position = pivo
	add_child(no)
	return no

# ---------- o milharal na fuga (fase 6) ----------
## O milho do mapa vem "assado" numa malha só. Na fuga o navegador tira umas paredes de milho
## (o corredor comprido, a brecha do beco) e tampa outras. Aqui a gente tira os triângulos
## dessas áreas da malha e, pra tampar, copia um pedaço da parede de milho da borda oeste.
var _milho_orig := {}          # MeshInstance3D -> a malha original (pra voltar tudo no "tentar de novo")
var _milho_clones: Array[Node] = []
var _milho_tirados: Array[int] = []   # caixas de colisão do milho desligadas
var _milho_postos: Array[Node] = []   # caixas novas

func _milho_malhas() -> Array:
	var cena := get_node_or_null("mundo_milho")
	return [] if cena == null else cena.find_children("*", "MeshInstance3D", true, false)

static func _no_ret(x: float, z: float, rects: Array, m := 0.0) -> bool:
	for r in rects:
		if x > r[0] - m and x < r[2] + m and z > r[1] and z < r[3]:
			return true
	return false

## Tira o milho (os triângulos com o centro dentro de algum retângulo [x0, z0, x1, z1])
func milho_tirar(rects: Array) -> void:
	for mi: MeshInstance3D in _milho_malhas():
		if not _milho_orig.has(mi):
			_milho_orig[mi] = mi.mesh
		var m := mi.mesh as ArrayMesh
		var xf := mi.global_transform
		var nova := ArrayMesh.new()
		for si in m.get_surface_count():
			var arr := m.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
			var fica := PackedInt32Array()
			for t in range(0, idx.size(), 3):
				var c := (xf * vs[idx[t]] + xf * vs[idx[t + 1]] + xf * vs[idx[t + 2]]) / 3.0
				if not _no_ret(c.x, c.z, rects, 0.15):
					fica.append_array([idx[t], idx[t + 1], idx[t + 2]])
			arr[Mesh.ARRAY_INDEX] = fica
			nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mi.mesh = nova

## Põe milho nos retângulos, copiando um pedaço da parede oeste do milharal (x -40,5 a -39,1)
func milho_por(rects: Array) -> void:
	var malhas := _milho_malhas()
	for r in rects:
		var w: float = r[2] - r[0]
		var d: float = r[3] - r[1]
		var deitado := w > d   # retângulo comprido no x: gira o pedaço copiado 90°
		var comp := maxf(w, d)
		var larg := minf(w, d)
		var z0 := 60.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var achou := false
		for mi: MeshInstance3D in malhas:
			var m: ArrayMesh = _milho_orig.get(mi, mi.mesh)
			var xf := mi.global_transform
			for si in m.get_surface_count():
				var arr := m.surface_get_arrays(si)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
				var uv = arr[Mesh.ARRAY_TEX_UV]
				var cor = arr[Mesh.ARRAY_COLOR]
				var nor = arr[Mesh.ARRAY_NORMAL]
				for t in range(0, idx.size(), 3):
					var c := (xf * vs[idx[t]] + xf * vs[idx[t + 1]] + xf * vs[idx[t + 2]]) / 3.0
					if c.x < -40.5 or c.x > -39.1 or c.z < z0 or c.z > z0 + comp:
						continue
					achou = true
					for k in 3:
						var v := idx[t + k]
						var g := xf * vs[v]
						# local no pedaço doador: (a, b) = (através, ao longo)
						var a := (g.x + 39.8) * (larg / 1.4)
						var b := g.z - (z0 + comp * 0.5)
						var pos := Vector3(r[0] + w * 0.5 + (b if deitado else a), g.y, r[1] + d * 0.5 + (a if deitado else b))
						if uv != null:
							st.set_uv(uv[v])
						if cor != null:
							st.set_color(cor[v])
						if nor != null:
							var n: Vector3 = nor[v]
							st.set_normal(Vector3(n.z, n.y, n.x) if deitado else n)
						st.add_vertex(pos)
		if not achou:
			continue
		var no := MeshInstance3D.new()
		no.mesh = st.commit()
		no.material_override = malhas[0].material_override if malhas.size() > 0 else null
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(no)
		_milho_clones.append(no)

## Corta as caixas de colisão do milho nos retângulos (corta() do navegador): desliga a caixa e põe os pedaços que sobram.
## Os pedaços de um corte anterior também podem ser cortados de novo (duas aberturas na mesma parede).
func milho_cortar(rects: Array) -> void:
	for r in rects:
		for i in solidos.size():
			var corpo: StaticBody3D = solidos[i]
			var forma := corpo.get_child(0) as CollisionShape3D
			if corpo.get_meta("tag", "") != "milho" or forma.disabled or _milho_tirados.has(i):
				continue
			var b := _caixa_de(corpo)
			if b[2] <= r[0] or b[0] >= r[2] or b[3] <= r[1] or b[1] >= r[3]:
				continue
			forma.set_deferred("disabled", true)
			_milho_tirados.append(i)
			_pedacos(b, r)
		for corpo: StaticBody3D in _milho_postos.duplicate():
			if not is_instance_valid(corpo) or corpo.is_queued_for_deletion():
				continue
			var b := _caixa_de(corpo)
			if b[2] <= r[0] or b[0] >= r[2] or b[3] <= r[1] or b[1] >= r[3]:
				continue
			_milho_postos.erase(corpo)
			corpo.queue_free()
			_pedacos(b, r)

func _caixa_de(corpo: StaticBody3D) -> Array:
	var tam: Vector3 = ((corpo.get_child(0) as CollisionShape3D).shape as BoxShape3D).size
	return [corpo.position.x - tam.x / 2, corpo.position.z - tam.z / 2, corpo.position.x + tam.x / 2, corpo.position.z + tam.z / 2]

## O que sobra da caixa b fora do retângulo r
func _pedacos(b: Array, r: Array) -> void:
	for q in [[b[0], b[1], r[0], b[3]], [r[2], b[1], b[2], b[3]], [maxf(b[0], r[0]), b[1], minf(b[2], r[2]), r[1]], [maxf(b[0], r[0]), r[3], minf(b[2], r[2]), b[3]]]:
		if q[2] - q[0] > 0.01 and q[3] - q[1] > 0.01:
			milho_caixa(q)

## Uma caixa de colisão nova de milho [x0, z0, x1, z1]
func milho_caixa(q: Array) -> void:
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(q[2] - q[0], 4.0, q[3] - q[1])
	forma.shape = caixa
	corpo.add_child(forma)
	corpo.collision_layer = 2
	corpo.set_meta("tag", "milho_fuga")
	add_child(corpo)
	corpo.position = Vector3((q[0] + q[2]) * 0.5, chao((q[0] + q[2]) * 0.5, (q[1] + q[3]) * 0.5) + 1.5, (q[1] + q[3]) * 0.5)
	_milho_postos.append(corpo)

## Volta o milharal como era (fechaPassagem do navegador)
func milho_restaurar() -> void:
	for mi in _milho_orig:
		if is_instance_valid(mi):
			mi.mesh = _milho_orig[mi]
	_milho_orig.clear()
	for n in _milho_clones + _milho_postos:
		if is_instance_valid(n):
			n.queue_free()
	_milho_clones.clear()
	_milho_postos.clear()
	for i in _milho_tirados:
		(solidos[i].get_child(0) as CollisionShape3D).set_deferred("disabled", false)
	_milho_tirados.clear()

func _material(tipo: String) -> Material:
	match tipo:
		"chao":
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/chao.gdshader")
			m.set_shader_parameter("grama", load("res://assets/texturas/ground_tex_g0.jpg"))
			m.set_shader_parameter("terra", load("res://assets/texturas/ground_tex_d1.jpg"))
			return m
		"veg", "milho":
			var m2 := ShaderMaterial.new()
			m2.shader = load("res://shaders/folhagem.gdshader")
			m2.set_shader_parameter("tex", load("res://assets/texturas/veg_png.png" if tipo == "veg" else "res://assets/texturas/milho_webp.webp"))
			return m2
		_:
			var m3 := ShaderMaterial.new()
			m3.shader = load("res://shaders/cor_vertice.gdshader")
			m3.set_shader_parameter("reboco", load("res://assets/texturas/wall_tex_w0.png"))
			m3.set_shader_parameter("usa_reboco", tipo == "parede")
			return m3

func _carregar_mundo() -> void:
	for tipo in MUNDO:
		var caminho := "res://assets/mundo/mundo_%s.glb" % tipo
		if not ResourceLoader.exists(caminho):
			push_warning("faltando " + caminho)
			continue
		var cena: Node = (load(caminho) as PackedScene).instantiate()
		cena.name = "mundo_" + tipo
		add_child(cena)
		var mat := _material(tipo)
		for mi in cena.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = mat
			if tipo in ["veg", "milho"]:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 90.0   # como no navegador: some na neblina
			if tipo in COM_COLISAO:
				_com_colisao.append(mi)

func _carregar_instancias() -> void:
	var f := FileAccess.open("res://dados/instancias.json", FileAccess.READ)
	if f == null:
		return
	var lista: Array = JSON.parse_string(f.get_as_text())
	for d in lista:
		var k: String = d["k"]
		if not modelos.has(k):
			var cam := "res://assets/modelos/%s.glb" % k
			modelos[k] = load(cam) if ResourceLoader.exists(cam) else null
		if modelos[k] == null:
			continue
		var n: Node3D = modelos[k].instantiate()
		var w: Array = d["w"]   # matriz 4x4 por colunas (igual ao WebGL)
		var t := Transform3D(Basis(Vector3(w[0], w[1], w[2]), Vector3(w[4], w[5], w[6]), Vector3(w[8], w[9], w[10])), Vector3(w[12], w[13], w[14]))
		if not d.get("noElev", false):
			t.origin.y += float(d.get("e", 0.0))
		n.transform = t
		n.visible = d.get("vis", true)
		n.set_meta("k", k)
		add_child(n)
		_aplicar_mods(n, d.get("mods", []))
		instancias.append(n)

## Peças escondidas ou mexidas dentro do modelo (o parteGLB do navegador mostra só algumas peças)
func _aplicar_mods(raiz: Node3D, mods: Array) -> void:
	for m in mods:
		var alvo := raiz.find_child(String(m["n"]).validate_node_name(), true, false) as Node3D
		if alvo == null:
			continue
		alvo.visible = m.get("vis", true)
		if m.has("p"):
			alvo.position = Vector3(m["p"][0], m["p"][1], m["p"][2])
		if m.get("q") != null:
			alvo.quaternion = Quaternion(m["q"][0], m["q"][1], m["q"][2], m["q"][3])
		if m.has("s"):
			alvo.scale = Vector3(m["s"][0], m["s"][1], m["s"][2])

## Cria um modelo em qualquer lugar (personagens, lobisomem...). Ex.: Mundo.criar("vo_monteiro_hd", Vector3(0,0,8))
func criar(k: String, pos: Vector3, rot_y := 0.0) -> Node3D:
	var cena = load("res://assets/modelos/%s.glb" % k)
	var n: Node3D = cena.instantiate()
	n.position = pos
	n.rotation.y = rot_y
	add_child(n)
	return n

## Altura do chão em (x, z). O raio desce de cima e atravessa telhado, mesa e cerca:
## fica com o último ponto (o mais baixo), que é o chão de verdade.
## (Só olha a malha do mundo: camada 1. As caixas do navegador ficam na camada 2.)
func chao(x: float, z: float) -> float:
	var s := get_world_3d().direct_space_state
	var topo := 200.0
	var batidas: Array[float] = []
	for i in 8:
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, topo, z), Vector3(x, -50, z), 1)
		var r := s.intersect_ray(q)
		if r.is_empty():
			break
		batidas.append(r.position.y)
		topo = r.position.y - 0.05
	if batidas.is_empty():
		return 0.0
	# debaixo do mapa inteiro tem uma laje a -0,25 m (vem do modelo do mundo):
	# se tem alguma coisa acima dela (o chão, ou o alto de um morro), a laje fica de fora
	if batidas.size() >= 2 and absf(batidas[-1] + 0.25) < 0.03:
		batidas.pop_back()
	return batidas[-1]

## Pontos da planta da casa (CASA do navegador), já na casa aumentada. Ex.: ponto("mesa")
func ponto(k: String) -> Vector2:
	var p: Array = pontos["casa"][k]
	return Vector2(p[0], p[1])

## H(x, z) do navegador: ponto da planta velha levado pra casa aumentada
static func H(x: float, z: float) -> Vector2:
	return Vector2(x * 1.25, 3.98 + (z - 3.98) * 1.35)

## HM(x, z): ponto preso à mesa da cozinha; HS: preso ao sofá
static func HM(x: float, z: float) -> Vector2:
	return Vector2(x - 0.75, z - 1.831)

static func HS(x: float, z: float) -> Vector2:
	return Vector2(x + 0.825, z - 1.05)

## Posição 3D no chão a partir de (x, z)
func no_chao(x: float, z: float, dy := 0.0) -> Vector3:
	return Vector3(x, chao(x, z) + dy, z)
