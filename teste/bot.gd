extends Node
## Robô de teste: joga sozinho pra conferir se a fase vai do começo ao fim sem travar.
## Liga com o argumento --bot (ex.: godot --path . -- --bot). Com --rapido o tempo corre 6x.
## Com --prints=pasta ele salva prints da tela de tempos em tempos.
## Ele avança as falas, escolhe a primeira opção, vai até as interações e usa.

const IGNORA := ["Fazer carinho no Billy", "Conversar com o seu Juliano", "Conversar com o vô", "Testar o telefone", "Conversar"]
var main: Node3D
var _t := 0.0
var _ultima_fala := ""
var _ultimo_obj := ""
var _pasta := ""
var _n_print := 0
var _t_print := 0.0
var _intervalo := 4.0
var _lidos: Array = []   # segredos que ele já leu (lê cada um uma vez só)
var _opcoes: Array = []  # --opcoes=3,0: as próximas escolhas (depois delas, sempre a primeira)

func _ready() -> void:
	main = get_parent()
	Estado.set_meta("bot", true)   # os minigames de segurar (lenha, manivela) jogam sozinhos
	for a in OS.get_cmdline_user_args():
		if a == "--rapido":
			Engine.time_scale = 6.0
		if a.begins_with("--opcoes="):
			for o in a.trim_prefix("--opcoes=").split(","):
				_opcoes.append(int(o))
		if a.begins_with("--intervalo="):
			_intervalo = float(a.trim_prefix("--intervalo="))
		if a.begins_with("--prints="):
			_pasta = a.trim_prefix("--prints=")
			DirAccess.make_dir_recursive_absolute(_pasta)

func _process(dt: float) -> void:
	var ui = main.ui
	var jog = main.jogador
	if ui == null or jog == null:
		return
	# registra o que acontece
	var fala: String = ui._nome.text + ": " + ui._fala.text if ui._caixa.visible else ("(pensa) " + ui._pens.text if ui._pens.visible else "")
	if fala != _ultima_fala and fala != "":
		print("[%6.1f] %s" % [Time.get_ticks_msec() / 1000.0, fala])
		_ultima_fala = fala
	var objs := ""
	for o in Estado.objetivos:
		objs += ("✓" if o.feito else "•") + o.txt + " | "
	if objs != _ultimo_obj:
		print("        TAREFAS: ", objs)
		_ultimo_obj = objs
	_t_print += dt
	if _pasta != "" and _t_print > _intervalo / Engine.time_scale:
		_t_print = 0.0
		_n_print += 1
		get_viewport().get_texture().get_image().save_png("%s/p%03d.png" % [_pasta, _n_print])
	_t += dt
	if _t < 0.25:
		return
	_t = 0.0
	# escolhas e falas
	if ui._opcoes.get_child_count() > 0:
		var esc: int = _opcoes.pop_front() if _opcoes.size() > 0 else 0
		print("        ESCOLHE: ", esc)
		ui._escolheu.emit(mini(esc, ui._opcoes.get_child_count() - 1))
		return
	if ui._esperando:
		ui._avancou.emit()
		return
	# comer: espera um "usar" de verdade
	if ui._dica.visible and (ui._dica.text.contains("mordida") or ui._dica.text.contains("jogar o milho")):
		var ev := InputEventAction.new()
		ev.action = "usar"
		ev.pressed = true
		Input.parse_input_event(ev)
		return
	if not jog.pode_mover:
		return
	# tarefas que pedem só pra andar até um lugar
	for o in Estado.objetivos:
		if o.feito:
			continue
		match o.txt:
			"Voltar pra casa":
				if jog.global_position.z > 50.0:   # fase 0: saindo da vendinha
					if jog.global_position.x > 23.0:
						jog.global_position = Vector3(22.6, jog.global_position.y, 60.4)
				else:   # fase 1: das pegadas pro terreiro
					_vai(2.0, 6.5)
			"Encontrar o vô na varanda":
				_vai(1.3, 7.6)
			"Ajudar o vô no curral":
				if not _tem("Pegar um saco de ração no paiol") and not _tem("Encher o cocho"):
					_vai(26.0, -14.0)
			"Ver por que o Billy tá latindo":
				if dist2(jog, -3.0, 38.5) > 5.0:
					_vai(-2.0, 35.0)
			"Ver o céu lá fora, no terreiro":
				jog.global_position = Vector3(0.5, main.mundo.chao(0.5, 9.5) + 0.05, 9.5)
			"Ir ao banheiro (casinha nos fundos da casa)":
				if Fase.dentro(jog.global_position.x, jog.global_position.z):
					jog.global_position = Vector3(0, main.mundo.chao(0, 5.5) + 0.05, 5.5)
			"Voltar pra dentro de casa":
				var pz: float = jog.global_position.z
				if Vector2(jog.global_position.x, pz - 4.6).length() < 0.5:
					jog.global_position = Vector3(0, 0.1, 3.0)
				elif not Fase.dentro(jog.global_position.x, pz):
					jog.global_position = Vector3(0, main.mundo.chao(0, 4.6) + 0.05, 4.6)
			"Buscar leite na casa do seu Antônio (siga a estrada)":   # fase 3A
				if dist2(jog, 24.6, -95.6) > 5.5:
					_vai(22.0, -95.0)
			"Seguir o Lucas":
				_vai(-26.5, -100.6)
			"Sair da tapera":
				_vai(72.0, -58.8)
			"Encontrar o Lucas na estrada", "Avisar o Lucas que você num vai":   # fase 4
				_vai(16.0 + 3.0 * sin(4.0 / 25.0) - 3.0, 4.0)
			"Ir com a Ana pro banco atrás da capela":
				_vai(-8.6, 166.2)
			"Voltar pra casa pela estrada com o Lucas":
				var vz: float = jog.global_position.z
				var alvo_z := 136.0 if vz >= 138.0 else 75.0
				_vai(16.0 + 3.0 * sin(alvo_z / 25.0), alvo_z)
			"Ver o que tá acontecendo lá fora":
				_vai(2.5, 5.9)
			"Seguir o rastro até o Lucas":   # fase 5: a célula antes da do Lucas
				var mp: Array = Labirinto.mpath()
				var q: Vector2 = mp[mp.size() - 3]
				_vai(q.x, q.y)
			"Sair com o vô":   # fase 7B
				var sv: Vector2 = Mundo.H(0, 5.3)
				_vai(sv.x, sv.y)
			"Voltar pra mesa":
				var m: Vector2 = main.mundo.ponto("mesa")
				jog.global_position = Vector3(m.x, jog.global_position.y, m.y + 0.95)
	_usa_mais_perto(jog)

func _vai(x: float, z: float) -> void:
	main.jogador.global_position = Vector3(x, main.mundo.chao(x, z) + 0.05, z)

func _tem(txt: String) -> bool:
	for o in Estado.objetivos:
		if o.txt == txt and not o.feito:
			return true
	return false

func dist2(jog: Node3D, x: float, z: float) -> float:
	return Vector2(jog.global_position.x - x, jog.global_position.z - z).length()

func _usa_mais_perto(jog) -> void:
	# vai até a interação ativa mais perto e usa
	var melhor = null
	var md := 1e9
	for n in get_tree().get_nodes_in_group("interagivel"):
		if not n.ativo or not n.is_visible_in_tree() or n.texto in IGNORA or n.texto in _lidos:
			continue
		if n.texto == "Pôr ração pro Billy" and _tem("Pegar a ração na despensa (canto da cozinha)"):
			continue
		var d: float = n.global_position.distance_to(jog.global_position)
		if d < md:
			md = d
			melhor = n
	if melhor:
		var p: Vector3 = melhor.global_position
		if md > melhor.alcance and jog.mult_vel > 0.0:
			jog.global_position = Vector3(p.x, main.mundo.chao(p.x, p.z) + 0.05, p.z) + Vector3(0.6, 0, 0.6)
		jog.olhar_para(p, 0.05)
		print("        USA: ", melhor.texto)
		if melhor.get_parent().name.begins_with("Segredo_") or melhor.texto == "Falar com o homem de capa" or melhor.texto.begins_with("Olhar a"):
			_lidos.append(melhor.texto)
		melhor.usar(jog)
