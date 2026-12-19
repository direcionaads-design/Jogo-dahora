extends Node
class_name Lobo
## O lobisomem (o WF() do navegador), com os mesmos "modos" do updWolf():
##   "manual" → parado onde foi posto (cenas roteirizadas)
##   "goto"   → vai até um ponto (use: await lobo.ir(x, z, velocidade, pose))
##   "maze"   → persegue o Mateus no milharal pelo MESMO caminho que ele fez (o rastro dos passos)
##   "lado"   → corre do lado do Mateus, do outro lado da parede de milho, e some
##   "flee"   → foge pra longe e some
## Poses (a animação): "crawl" (de quatro, anda/corre conforme a velocidade), "sniff" (farejando),
## "rise" (levanta), "roar" (ruge), "lunge" (bote), "rasteja", "patada", "jumpscare".
## Pra pôr numa fase: var lobo := Lobo.criar(self, mundo, jog)

signal pegou          # chegou colado no Mateus (G.caught do navegador)
signal chegou         # terminou um "goto"

var no: Node3D
var anim: AnimationPlayer
var mundo: Mundo
var jog: Jogador
var x := 0.0
var z := 0.0
var yaw := 0.0
var modo := "manual"
var pose := "crawl"
var visivel := false:
	set(v):
		visivel = v
		if no:
			no.visible = v
var boost := 1.0
var lento := 1.0          # w.slow
var alvo := Vector2.ZERO
var vel_ir := 0.0
var trilha: Array = []    # G.mzTrilha: os passos do Mateus
var ti := 0
var re_trilha := true
var lado := {}            # o w.lado do navegador
var pode_pegar := true
var vel := 0.0            # velocidade medida (pra escolher a animação)
var _ux := 0.0
var _uz := 0.0
var _mz_alvo := -1
var _mz_d := PackedInt32Array()
var _som := 0.0
var _sombra := false
var _mats := {}

static func criar(pai: Node, m: Mundo, j: Jogador) -> Lobo:
	var l := Lobo.new()
	l.mundo = m
	l.jog = j
	l.name = "Lobo"
	pai.add_child(l)
	l.no = m.criar("lobisomem_hd", Vector3(0, -50, 0)) as Node3D
	l.no.visible = false
	l.anim = l.no.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if l.anim:
		for n in ["Andando", "Correndo", "Farejando", "Parado", "Parado_quatro"]:
			if l.anim.has_animation(n):
				l.anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	return l

func _exit_tree() -> void:
	if is_instance_valid(no):
		no.queue_free()

## Põe o bicho em (x, z), virado pra yaw (wolfAt do navegador)
func por(px: float, pz: float, pyaw := 0.0, p := "crawl") -> void:
	x = px
	z = pz
	yaw = pyaw
	pose = p
	modo = "manual"
	visivel = true
	_ux = x
	_uz = z
	_aplicar(0.0)

## Vira pra (px, pz) (wolfFace)
func virar(px: float, pz: float) -> void:
	yaw = atan2(px - x, pz - z)

## Vai até (px, pz) e espera chegar (wolfGo)
func ir(px: float, pz: float, v: float, p := "crawl") -> void:
	alvo = Vector2(px, pz)
	vel_ir = v
	modo = "goto"
	pose = p
	await chegou

## Silhueta preta com os olhos em brasa (wolfSombra): quando a lanterna apaga
func sombra(on: bool) -> void:
	_sombra = on
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var olho := m != null and m.resource_name.to_lower().contains("olho")
			if not on:
				mi.set_surface_override_material(i, null)
			elif olho:
				var mo := StandardMaterial3D.new()
				mo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mo.albedo_color = Color(1.0, 0.08, 0.04)
				mi.set_surface_override_material(i, mo)
			else:
				var mp := StandardMaterial3D.new()
				mp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mp.albedo_color = Color(0.006, 0.006, 0.008)
				mi.set_surface_override_material(i, mp)

func _physics_process(dt: float) -> void:
	if not visivel or no == null:
		return
	var px := jog.global_position.x
	var pz := jog.global_position.z
	var dx := px - x
	var dz := pz - z
	var d := maxf(0.001, Vector2(dx, dz).length())
	match modo:
		"goto":
			var tx := alvo.x - x
			var tz := alvo.y - z
			var td := Vector2(tx, tz).length()
			if td < 0.15:
				modo = "manual"
				chegou.emit()
			else:
				var s := minf(td, vel_ir * dt)
				x += tx / td * s
				z += tz / td * s
				yaw = lerp_angle(yaw, atan2(tx, tz), minf(1.0, dt * 6.0))
		"maze":   # vai atrás do Mateus pelo mesmo caminho que ele fez
			if trilha.is_empty():
				trilha.append(Vector2(px, pz))
			var u: Vector2 = trilha[-1]
			if Vector2(px - u.x, pz - u.y).length() > 0.45:
				trilha.append(Vector2(px, pz))
				if trilha.size() > 900:
					trilha = trilha.slice(300)
					ti = maxi(0, ti - 300)
			if re_trilha:   # quando ele (re)aparece, procura o ponto do rastro mais perto dele
				var bd := 1e9
				for i in trilha.size():
					var q: float = (trilha[i] as Vector2).distance_to(Vector2(x, z))
					if q < bd:
						bd = q
						ti = i
				re_trilha = false
			while ti < trilha.size() - 1 and (trilha[ti] as Vector2).distance_to(Vector2(x, z)) < 0.35:
				ti += 1
			var t: Vector2 = trilha[mini(ti, trilha.size() - 1)]
			# longe do rastro: chega nele pelos corredores, sem atravessar o milho
			if t.distance_to(Vector2(x, z)) > 2.2:
				var tc := Labirinto.cel(t.x, t.y)
				var wc := Labirinto.cel(x, z)
				if tc >= 0 and wc >= 0 and tc != wc:
					if _mz_alvo != tc:
						_mz_d = Labirinto.bfs(tc)
						_mz_alvo = tc
					for n in Labirinto.viz(wc):
						if _mz_d[n] == _mz_d[wc] - 1:
							t = Labirinto.ctr(n)
							break
			if d < 1.6:   # colado nele: vai direto
				t = Vector2(px, pz)
			var sp := (7.0 if d > 16 else (4.9 if d < 5 else lerpf(4.9, 5.7, (d - 5) / 11.0))) * boost * lento
			var e := t - Vector2(x, z)
			var ed := maxf(0.001, e.length())
			var s2 := minf(sp * dt, maxf(0.0, ed - (0.5 if d < 1.6 else 0.0)))
			x += e.x / ed * s2
			z += e.y / ed * s2
			yaw = lerp_angle(yaw, atan2(e.x, e.y), minf(1.0, dt * 9.0))
			if d < 0.95 and pode_pegar:
				pode_pegar = false
				pegou.emit()
		"lado":   # corre do lado, do outro lado da parede de milho
			lado.t += dt
			var f := -jog.global_transform.basis.z
			var k: float = lado.t / lado.d
			x = lerpf(x, px + lado.px * 2.7 + f.x * lerpf(-3, 1.5, k), minf(1.0, dt * 6))
			z = lerpf(z, pz + lado.pz * 2.7 + f.z * lerpf(-3, 1.5, k), minf(1.0, dt * 6))
			yaw = atan2(f.x, f.z)
			if lado.t >= lado.d:
				modo = "sumido"
				visivel = false
				if lado.has("fim") and (lado.fim as Callable).is_valid():
					(lado.fim as Callable).call()
		"chase":   # corre direto atrás do Mateus (mais rápido quando está longe)
			var sp := 6.6 if d > 12 else (4.6 if d < 6 else lerpf(4.6, 6.6, (d - 6) / 6.0))
			sp *= lento
			yaw = atan2(dx, dz)
			var s := minf(sp * dt, maxf(0.0, d - 0.5))
			x += dx / d * s
			z += dz / d * s
			if d < 0.95 and pode_pegar:
				pode_pegar = false
				pegou.emit()
		"flee":
			yaw = atan2(-dx, -dz)
			x -= dx / d * 9.0 * dt
			z -= dz / d * 9.0 * dt
			if d > 45:
				visivel = false
				modo = "off"
	_aplicar(dt)
	# sons de vez em quando
	_som -= dt
	if _som <= 0 and d < 40:
		if vel > 2.5:
			_som = randf_range(0.6, 1.1)
			if randf() < 0.2:
				rosnar(0.8)
		elif pose == "sniff":
			_som = randf_range(1.2, 2.4)
		else:
			_som = randf_range(2, 4)
			if randf() < 0.3:
				rosnar(0.6)

func rosnar(forca := 1.0) -> void:
	Estado.tocar("rosnado%d" % randi_range(0, 2), Vector3(x, mundo.chao(x, z) + 1.0, z), linear_to_db(clampf(forca, 0.05, 1.5)) - 6.0)

func rugir(forca := 1.0) -> void:
	Estado.tocar("rugido%d" % randi_range(0, 1), Vector3(x, mundo.chao(x, z) + 1.5, z), linear_to_db(clampf(forca, 0.05, 1.5)))

func _aplicar(dt: float) -> void:
	if dt > 0:
		var vm := Vector2(x - _ux, z - _uz).length() / dt
		if vm > 16:
			vm = 0
		vel += (vm - vel) * minf(1.0, dt * 8)
	_ux = x
	_uz = z
	no.global_position = Vector3(x, mundo.chao(x, z), z)
	no.rotation.y = yaw
	_animar()

var _pose_ant := ""

## Toca a animação. As que não repetem (rugido, levantar...) ficam paradas no último quadro
## até a pose mudar.
func _toca(n: String, v := 1.0, mistura := 0.25) -> void:
	if anim == null or not anim.has_animation(n):
		return
	var nova_pose := pose != _pose_ant
	_pose_ant = pose
	if anim.assigned_animation == n and not nova_pose:
		if anim.is_playing():
			anim.play(n, mistura, v)   # mesma animação: só ajusta a velocidade
		return
	anim.play(n, mistura, v)

## A animação de cada pose (poseWolfGLB do navegador)
func _animar() -> void:
	match pose:
		"jumpscare": _toca("JumpScare", 1.0, 0.05)
		"janela":   # forçando a janela: o ataque repetido
			if anim and (anim.assigned_animation != "Atacar" or not anim.is_playing()):
				anim.play("Atacar", 0.15, randf_range(0.9, 1.25))
		"stand": _toca("Parado")
		"roar": _toca("Rugido")
		"rise": _toca("Levantar", 0.6, 0.3)
		"sniff": _toca("Farejando", 1.0, 0.4)
		"lunge": _toca("Correndo", 1.3)
		"patada": _toca("Atacar", 0.5)
		"rasteja":
			if vel > 0.2:
				_toca("Correndo", clampf(vel / 4.8, 0.25, 1.3), 0.3)
			else:
				_toca("Parado_quatro", 1.0, 0.35)
		"fixo": pass
		_:
			if vel > 4.2:
				_toca("Correndo", clampf(vel / 6.5, 0.8, 1.5))
			elif vel > 0.3:
				_toca("Andando", clampf(vel / 1.6, 0.7, 2.4))
			else:
				_toca("Parado_quatro")
