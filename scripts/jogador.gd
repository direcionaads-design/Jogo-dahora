extends CharacterBody3D
class_name Jogador
## Mateus em primeira pessoa: andar, correr com fôlego, lanterna, balanço da cabeça
## e interação olhando pro objeto (como o updInteract do navegador).

@export var vel_andar := 3.0
@export var vel_correr := 6.2        # no navegador o Mateus corre 6,2 m/s
@export var altura_olhos := 1.62
@export var sensibilidade := 0.0025

var pode_mover := true
var sem_correr := false              # P.noRun
var mult_vel := 1.0                  # P.speedMul
var folego := 1.0                    # P.stam (0 a 1)
var sem_gastar_folego := false       # G.fugaFx: na fuga do milharal o fôlego não acaba

var cam: Camera3D
var lanterna: SpotLight3D
var _bob := 0.0
var _alvo = null               # interagível em foco
var _segurando := 0.0
var _gravidade: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	collision_mask = 1 | 2   # malha do mundo + caixas do navegador
	var forma := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.75
	forma.shape = cap
	forma.position.y = 0.875
	add_child(forma)
	cam = Camera3D.new()
	cam.position.y = altura_olhos
	cam.fov = 70.0
	cam.near = 0.03
	cam.far = 400.0
	add_child(cam)
	lanterna = SpotLight3D.new()
	lanterna.spot_range = 22.0
	lanterna.spot_angle = 24.0
	lanterna.light_energy = 2.2
	lanterna.light_color = Color(1.0, 0.95, 0.82)
	lanterna.shadow_enabled = true
	lanterna.position = Vector3(0.18, -0.15, -0.1)
	lanterna.visible = false
	cam.add_child(lanterna)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-ev.relative.x * sensibilidade)
		cam.rotate_x(-ev.relative.y * sensibilidade)
		cam.rotation.x = clamp(cam.rotation.x, -1.45, 1.45)
	elif ev is InputEventMouseButton and ev.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif ev.is_action_pressed("pausa"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif ev.is_action_pressed("lanterna"):
		lanterna.visible = not lanterna.visible
		Estado.tocar("chave", null, -12.0)

func _physics_process(dt: float) -> void:
	var dir := Vector3.ZERO
	if pode_mover:
		var v2 := Input.get_vector("esquerda", "direita", "frente", "tras")
		dir = (transform.basis * Vector3(v2.x, 0, v2.y)).normalized()
	var correndo := Input.is_action_pressed("correr") and not sem_correr and folego > 0.02 and dir.length() > 0.1
	if correndo and not sem_gastar_folego:
		folego = max(0.0, folego - dt / 6.0)
	elif not correndo:
		folego = min(1.0, folego + dt / 4.0)
	var v := (vel_correr if correndo else vel_andar) * mult_vel
	velocity.x = dir.x * v
	velocity.z = dir.z * v
	if not is_on_floor():
		velocity.y -= _gravidade * dt
	else:
		velocity.y = -0.5
	move_and_slide()
	# balanço da cabeça + tremor
	var vh := Vector2(velocity.x, velocity.z).length()
	_bob += dt * vh * 2.2
	var tr := Estado.tremor
	cam.position = Vector3(cos(_bob * 0.5) * 0.025 * min(vh, 6.0) / 3.0 + randf_range(-tr, tr) * 0.05,
		altura_olhos + abs(sin(_bob * 0.5)) * 0.04 * min(vh, 6.0) / 3.0 + randf_range(-tr, tr) * 0.05, 0)
	_interacao(dt)

# ---------- interação ----------
func _interacao(dt: float) -> void:
	var melhor = null
	var melhor_ang := 999.0
	var olho := cam.global_position
	var frente := -cam.global_transform.basis.z
	for n in get_tree().get_nodes_in_group("interagivel"):
		if not n.ativo or not n.is_visible_in_tree():
			continue
		var d: Vector3 = n.global_position - olho
		var dist := d.length()
		if dist > n.alcance * 1.35 + 0.35:
			continue
		var ang := frente.angle_to(d.normalized())
		var lim: float = max(0.22, atan2(n.raio, dist))   # cabe no tamanho do objeto visto daquela distância
		if ang < lim and ang < melhor_ang:
			melhor = n
			melhor_ang = ang
	if melhor != _alvo:
		_alvo = melhor
		_segurando = 0.0
	var ui = get_tree().current_scene.get_node_or_null("UI")
	if ui:
		ui.prompt(_alvo.texto if _alvo else "", _segurando / _alvo.segurar if _alvo and _alvo.segurar > 0 else -1.0)
	if not _alvo or not pode_mover:
		return
	if _alvo.segurar > 0.0:
		if Input.is_action_pressed("usar"):
			_segurando += dt
			if _segurando >= _alvo.segurar:
				_segurando = 0.0
				_alvo.usar(self)
		else:
			_segurando = max(0.0, _segurando - dt * 2.0)
	elif Input.is_action_just_pressed("usar"):
		_alvo.usar(self)

## Vira a cabeça pra um ponto (cenas: "a câmera vira pro vô")
func olhar_para(alvo: Vector3, tempo := 0.6) -> void:
	var d := alvo - cam.global_position
	var yaw := atan2(-d.x, -d.z)
	var pitch := atan2(d.y, Vector2(d.x, d.z).length())
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "rotation:y", rotation.y + wrapf(yaw - rotation.y, -PI, PI), tempo)
	tw.tween_property(cam, "rotation:x", pitch, tempo)
