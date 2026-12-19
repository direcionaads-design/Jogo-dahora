extends RefCounted
class_name Labirinto
## O labirinto do milharal (o MZ do navegador), refeito igualzinho: a mesma semente, o mesmo sorteio.
## Grade de 16 x 16 células de 3,2 m, começando em (-39,8, 44,8). Cada célula tem um número (id):
## id = j * 16 + i, onde i é a coluna (x) e j é a linha (z).
##   oe[c] = 1 → dá pra passar da célula c pra do lado leste (c + 1)
##   on[c] = 1 → dá pra passar da célula c pra de cima (c + 16, z maior)
## Uso: Labirinto.gerar() uma vez; depois cel(x, z), ctr(c), viz(c), bfs(c), caminho(a, b).

const X0 := -39.8
const Z0 := 44.8
const CS := 3.2
const NX := 16
const NZ := 16
const ENT := Vector2i(15, 8)   # entrada (do lado da estrada)
const LUC := Vector2i(9, 10)   # onde o Lucas cai
const SAI := Vector2i(11, 0)   # saída (do lado da cerca do vô)

static var oe := PackedByteArray()
static var on := PackedByteArray()
static var semente := 0
static var S: Array = []        # o caminho da fuga (do Lucas até a saída)
static var T: Array = []        # a trilha da ida (da entrada até o Lucas)
static var dS := PackedInt32Array()   # distância (em células) de cada célula até a saída
static var alt := -1            # o cruzamento onde o bicho aparece de frente
static var passagem := {}       # MZ.pass: o corredor longo e o beco escondido no milho
static var _grafo_velho: Array = []
static var pronto := false

static func id(i: int, j: int) -> int:
	return j * NX + i

static func idv(v: Vector2i) -> int:
	return v.y * NX + v.x

## Em que célula está o ponto (x, z)? -1 = fora do milharal
static func cel(x: float, z: float) -> int:
	var i := floori((x - X0) / CS)
	var j := floori((z - Z0) / CS)
	return id(i, j) if i >= 0 and j >= 0 and i < NX and j < NZ else -1

## O centro da célula
static func ctr(c: int) -> Vector2:
	return Vector2(X0 + (c % NX + 0.5) * CS, Z0 + (c / NX + 0.5) * CS)

## As células vizinhas em que dá pra passar
static func viz(c: int) -> Array:
	var i := c % NX
	var j := c / NX
	var o := []
	if i < NX - 1 and oe[c]:
		o.append(c + 1)
	if i > 0 and oe[c - 1]:
		o.append(c - 1)
	if j < NZ - 1 and on[c]:
		o.append(c + NX)
	if j > 0 and on[c - NX]:
		o.append(c - NX)
	return o

## Distância (em células) de "de" até todas as outras (-1 = não chega). bloq = células proibidas
static func bfs(de: int, bloq: Dictionary = {}) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(NX * NZ)
	d.fill(-1)
	var q := [de]
	d[de] = 0
	var h := 0
	while h < q.size():
		var c: int = q[h]
		h += 1
		for n in viz(c):
			if d[n] < 0 and not bloq.has(n):
				d[n] = d[c] + 1
				q.append(n)
	return d

## O caminho mais curto de a até b (lista de células), ou [] se não tem
static func caminho(a: int, b: int, bloq: Dictionary = {}) -> Array:
	var d := bfs(b, bloq)
	if d[a] < 0:
		return []
	var p := [a]
	var c := a
	while c != b:
		var prox := -1
		for n in viz(c):
			if d[n] == d[c] - 1 and not bloq.has(n):
				prox = n
				break
		c = prox
		p.append(c)
	return p

static func _bloq(lista: Array) -> Dictionary:
	var d := {}
	for c in lista:
		d[c] = true
	return d

## gerarLabirinto() do navegador: procura a primeira semente que dá um labirinto bom pra fuga
static func gerar() -> void:
	if pronto:
		return
	var N := NX * NZ
	var ent := idv(ENT)
	var luc := idv(LUC)
	var sai := idv(SAI)
	for seed in range(7, 4000):
		var s := [seed]
		var rnd := func() -> float:
			s[0] = (s[0] * 16807) % 2147483647
			return float(s[0]) / 2147483647.0
		oe = PackedByteArray()
		oe.resize(N)
		oe.fill(0)
		on = PackedByteArray()
		on.resize(N)
		on.fill(0)
		var vis := PackedByteArray()
		vis.resize(N)
		vis.fill(0)
		var st := [luc]
		vis[luc] = 1
		while st.size() > 0:   # labirinto perfeito (backtracker)
			var c: int = st[-1]
			var i := c % NX
			var j := c / NX
			var op := []
			if i < NX - 1 and not vis[c + 1]:
				op.append([c + 1, "e", c])
			if i > 0 and not vis[c - 1]:
				op.append([c - 1, "e", c - 1])
			if j < NZ - 1 and not vis[c + NX]:
				op.append([c + NX, "n", c])
			if j > 0 and not vis[c - NX]:
				op.append([c - NX, "n", c - NX])
			if op.is_empty():
				st.pop_back()
				continue
			var esc: Array = op[int(rnd.call() * op.size())]
			if esc[1] == "e":
				oe[esc[2]] = 1
			else:
				on[esc[2]] = 1
			vis[esc[0]] = 1
			st.append(esc[0])
		for c in N:   # alguns atalhos (laços), pra ter como desviar do bicho
			var i := c % NX
			var j := c / NX
			if i < NX - 1 and rnd.call() < 0.13:
				oe[c] = 1
			if j < NZ - 1 and rnd.call() < 0.13:
				on[c] = 1
		var s_ := caminho(luc, sai)
		var t_ := caminho(ent, luc)
		if s_.is_empty() or t_.is_empty() or s_.size() < 24 or s_.size() > 34 or t_.size() > 13 or t_.size() < 8:
			continue
		var ts := _bloq(t_)
		var comuns := 0
		for c in s_:
			if ts.has(c):
				comuns += 1
		if comuns > 2:   # a fuga não pode ser a mesma trilha da ida
			continue
		var curvas := 0
		for k in range(2, s_.size()):
			if s_[k] - s_[k - 1] != s_[k - 1] - s_[k - 2]:
				curvas += 1
		if curvas < 11:
			continue
		# um cruzamento no meio da fuga onde dá pra fugir por outro lado quando o bicho aparecer de frente
		var a := -1
		for k in range(roundi(s_.size() * 0.3), roundi(s_.size() * 0.55)):
			var bl := _bloq(s_.slice(k + 1, k + 4))
			var p := caminho(s_[k], sai, bl)
			if not p.is_empty() and p.size() <= s_.size() - k + 9 and viz(s_[k]).size() >= 3:
				a = k
				break
		if a < 0:
			continue
		semente = seed
		S = s_
		T = t_
		dS = bfs(sai)
		alt = s_[a]
		pronto = true
		_define_passagem()
		return
	push_error("Labirinto: nenhuma semente serviu")

## Corredor livre? (mzLivre do navegador): fora da parede de milho
static func livre(x: float, z: float) -> bool:
	var fx := (x - X0) / CS
	var fz := (z - Z0) / CS
	var i := floori(fx)
	var j := floori(fz)
	if i < 0 or j < 0 or i >= NX or j >= NZ:
		return true
	var u := (fx - i) * CS
	var v := (fz - j) * CS
	var a := 0.7
	var b := CS - 0.7
	var c := id(i, j)
	var mu := u > a and u < b
	var mv := v > a and v < b
	if mu and mv:
		return true
	if not mu and not mv:
		return false
	if mv:   # lado leste/oeste
		if u >= b:
			return bool(oe[c]) if i < NX - 1 else (i == ENT.x and j == ENT.y)
		return bool(oe[c - 1]) if i > 0 else false
	if v >= b:
		return bool(on[c]) if j < NZ - 1 else false
	return bool(on[c - NX]) if j > 0 else (i == SAI.x and j == 0)

## definePassagem(): no fim do corredor longo da fuga o bicho aparece de frente e abre-se uma brecha no milho
static func _define_passagem() -> void:
	passagem = {}
	var sai := idv(SAI)
	var ok := alt == id(13, 3) and not oe[id(8, 9)] and on[id(9, 9)]
	for i in [9, 10, 11, 12]:
		ok = ok and oe[id(i, 3)]
	ok = ok and not oe[id(8, 3)] and not oe[id(7, 3)] and not oe[id(6, 3)] and not oe[id(7, 1)] and not oe[id(7, 2)] and not on[id(8, 0)] and on[id(9, 0)]
	if ok:
		var bl := _bloq([6, 7, 8, 9, 10, 11, 12, 13].map(func(i): return id(i, 3)))
		ok = not caminho(id(9, 0), sai, bl).is_empty()
	if not ok:
		return
	var zc := Z0 + 3.5 * CS
	var xl := X0 + 8 * CS
	var zb := Z0 + CS
	var xs := X0 + 9 * CS
	var tampa := [[X0 + 6 * CS - 0.72, Z0 + 3 * CS + 0.7, X0 + 6 * CS + 0.72, Z0 + 4 * CS - 0.7]]
	for i in [6, 7, 8, 9]:
		tampa.append([X0 + i * CS + 0.7, Z0 + 3 * CS - 0.72, X0 + (i + 1) * CS - 0.7, Z0 + 3 * CS + 0.72])
		tampa.append([X0 + i * CS + 0.7, Z0 + 4 * CS - 0.72, X0 + (i + 1) * CS - 0.7, Z0 + 4 * CS + 0.72])
	var grafo_on := []
	for i in [6, 7, 8, 9]:
		grafo_on.append([id(i, 2), 0])
		grafo_on.append([id(i, 3), 0])
	passagem = {
		"E": id(8, 3), "F": id(9, 0), "Fs": [id(9, 0), id(9, 1)], "cor": [13, 12, 11, 10, 9].map(func(i): return id(i, 3)),
		"xl": xl, "ez": Z0 + 3 * CS + 0.7, "fz": zb, "lobo": Vector2(X0 + 6 * CS + 1.25, zc),
		# os retângulos do beco (o 3º é a curva, mais larga)
		"rects": [[xl - 0.45, zb - 0.45, xl + 0.45, Z0 + 3 * CS + 0.75], [xl - 0.45, zb - 0.45, xs + 0.78, zb + 0.45], [xl - 0.45, zb - 0.45, xl + 0.95, zb + 0.95]],
		# paredes que somem no começo da fuga (o corredor da linha 3 fica comprido e reto)
		"abre": [[xs - 0.75, zc - 0.9, xs + 0.75, zc + 0.9], [xl - 0.75, zc - 0.9, xl + 0.75, zc + 0.9], [X0 + 7 * CS - 0.75, zc - 0.9, X0 + 7 * CS + 0.75, zc + 0.9],
			[X0 + 9 * CS - 0.75, Z0 + 9.5 * CS - 0.9, X0 + 9 * CS + 0.75, Z0 + 9.5 * CS + 0.9]],
		"tampa": tampa,
		"grafo_oe": [[id(8, 3), 1], [id(7, 3), 1], [id(6, 3), 1], [id(5, 3), 0], [id(8, 9), 1]],
		"grafo_on": grafo_on,
		"pts": [Vector2(xl + 0.4, zc - 0.3), Vector2(xl, Z0 + 3 * CS + 0.4), Vector2(xl, zb + 1.2), Vector2(xl + 0.3, zb), Vector2(xs + 0.9, zb), ctr(id(9, 0))],
	}
	# o desvio do começo da fuga: (9,9) → desce (9,8),(9,7) → esquerda (8,7),(7,7) → sobe (7,8) → (8,8) → (8,9)
	if not oe[id(8, 7)] and not on[id(8, 8)] and oe[id(7, 7)] and on[id(7, 7)] and oe[id(7, 8)]:
		passagem["abre"].append([X0 + 9 * CS - 0.75, Z0 + 7.5 * CS - 0.9, X0 + 9 * CS + 0.75, Z0 + 7.5 * CS + 0.9])
		passagem["abre"].append([X0 + 8.5 * CS - 0.9, Z0 + 9 * CS - 0.75, X0 + 8.5 * CS + 0.9, Z0 + 9 * CS + 0.75])
		passagem["grafo_oe"].append([id(8, 7), 1])
		passagem["grafo_on"].append([id(8, 8), 1])
		passagem["desvio"] = [id(9, 8), id(9, 7), id(8, 7), id(7, 7), id(7, 8), id(8, 8)]

## Dentro do beco? (naPassagem do navegador)
static func na_passagem(x: float, z: float, m := 0.0) -> bool:
	if passagem.is_empty():
		return false
	for r in passagem["rects"]:
		if x > r[0] - m and x < r[2] + m and z > r[1] - m and z < r[3] + m:
			return true
	return false

## preparaFuga (só a parte do grafo): o corredor da linha 3 fica comprido e reto
static func prepara_fuga_grafo() -> void:
	if passagem.is_empty() or not _grafo_velho.is_empty():
		return
	for p in passagem["grafo_oe"]:
		_grafo_velho.append(["oe", p[0], oe[p[0]]])
		oe[p[0]] = p[1]
	for p in passagem["grafo_on"]:
		_grafo_velho.append(["on", p[0], on[p[0]]])
		on[p[0]] = p[1]
	dS = bfs(idv(SAI))

## fechaPassagem (só o grafo): volta o labirinto como era
static func desfaz_fuga_grafo() -> void:
	_grafo_velho.reverse()
	for g in _grafo_velho:
		if g[0] == "oe":
			oe[g[1]] = g[2]
		else:
			on[g[1]] = g[2]
	_grafo_velho.clear()
	dS = bfs(idv(SAI))

## MPATH do navegador: a trilha de milho pisado da estrada até o Lucas
static func mpath() -> Array:
	var p := [Vector2(13.6, ctr(T[0]).y)]
	for c in T:
		p.append(ctr(c))
	p.append(Vector2(-9.2, 78.3))
	return p

## Ponto da trilha a uma fração do caminho (trilhaEm do navegador)
static func trilha_em(f: float) -> Vector2:
	var mp := mpath()
	var s := f * (mp.size() - 1)
	var a := floori(s)
	var t := s - a
	return (mp[a] as Vector2).lerp(mp[mini(a + 1, mp.size() - 1)], t)
