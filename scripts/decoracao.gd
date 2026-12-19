extends RefCounted
class_name Decoracao
## Enfeites fixos do mapa que o navegador desenha em código e que não vieram na geometria exportada:
## a placa da Vendinha do Jegue, os cartazes de venda (dentro e na frente) e os de DESAPARECIDO.
## É chamado uma vez só, quando o mundo termina de carregar (Mundo._ready).
##
## Para trocar um cartaz: substitua a imagem em assets/img/cartazes/ (mesmo nome) ou mude a lista CARTAZES.
## Para mover um: mude x, y, z. "ry" diz para onde ele olha: 0 = +z, PI/2 = +x, PI = -z, -PI/2 = -x.

const PASTA := "res://assets/img/cartazes/"

## [imagem, x, y, z, ry, largura, inclinação]  (as posições são as do CART do navegador)
const CARTAZES := [
	# parede do fundo, atrás do balcão (a Ana fala do "fiado só amanhã" que fica atrás dela)
	["fiado_amanha", 24.75, 1.75, 56.14, 0.0, 0.62, 0.05],
	["arroz", 25.7, 1.6, 56.14, 0.0, 0.58, -0.04],
	["pao_de_queijo", 26.6, 1.7, 56.14, 0.0, 0.58, 0.03],
	["bolo_fuba", 27.5, 1.6, 56.14, 0.0, 0.58, -0.02],
	# parede da porta, por dentro
	["leite", 24.13, 1.65, 57.3, PI / 2, 0.58, 0.03],
	["festa_capela", 24.13, 1.6, 58.45, PI / 2, 0.6, -0.03],
	["recarga", 24.13, 1.7, 61.05, PI / 2, 0.52, 0.04],
	# parede do outro lado (a das prateleiras do canto)
	["gas_agua", 24.75, 1.65, 63.86, PI, 0.58, 0.02],
	["frango", 25.65, 1.6, 63.86, PI, 0.58, -0.04],
	# do lado de fora, na frente, do lado da porta (virados pra estrada)
	["cerveja", 23.88, 1.55, 57.4, -PI / 2, 0.62, 0.03],
	["cafe", 23.88, 1.5, 58.5, -PI / 2, 0.56, -0.03],
]

static func vendinha(mundo: Node3D) -> void:
	var raiz := Node3D.new()
	raiz.name = "DecoracaoVendinha"
	mundo.add_child(raiz)
	for c in CARTAZES:
		var w: float = c[5]
		_quadro(raiz, load(PASTA + c[0] + ".jpg"), Vector3(c[1], c[2], c[3]), c[4], c[6], Vector2(w, w * 4.0 / 3.0))
	# os três cartazes de DESAPARECIDO na parede da frente, por fora (a fase 0 manda olhar pra eles)
	for k in 3:
		_quadro(raiz, load(PASTA + "desaparecido_%d.jpg" % (k + 1)), Vector3(23.88, 1.2 + (0.06 if k == 1 else 0.0), 61.3 + k * 0.62), -PI / 2, (k - 1) * 0.04, Vector2(0.5, 0.68))
	# a placa da Vendinha do Jegue: pendurada na travessa da varanda (o quadro de tábua já vem no mundo)
	_quadro(raiz, load("res://assets/img/placa_vendinha.jpg"), Vector3(22.682, 1.84, 61.75), -PI / 2, 0.0, Vector2(0.66, 0.44))

## Um papel/placa com a imagem (QuadMesh olha pra +z; ry gira pro lado certo)
static func _quadro(pai: Node3D, tex: Texture2D, pos: Vector3, ry: float, rz: float, tam: Vector2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.95
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	mi.position = pos
	mi.rotation = Vector3(0, ry, rz)
	return mi
