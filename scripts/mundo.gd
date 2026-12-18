extends Node3D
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

func _ready() -> void:
	_carregar_mundo()
	_carregar_instancias()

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
				mi.create_trimesh_collision()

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

## Altura do chão em (x, z): raio de cima pra baixo na colisão do mundo
func chao(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 200, z), Vector3(x, -50, z))
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y if r else 0.0
