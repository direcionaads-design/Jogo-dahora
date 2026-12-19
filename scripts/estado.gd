extends Node
## Estado global do jogo (autoload "Estado").
## Guarda as escolhas que mudam os finais, os sons e os atalhos de teclado.
## Os nomes das variáveis seguem os do jogo do navegador (G.medalhaBilly, G.pauPego...).

signal objetivo_mudou(lista: Array)

# --- escolhas e progresso (mesma lógica da versão do navegador) ---
var fase := "f0"                 # fase atual (f0, f0b, f1, f2, f3a, f3b, f4, f5, f6, f7, f7b, f8, f9a, f9b, f9c, f10)
var grosso_osmair := false       # foi grosso com o Osmair na janela (fase 3A) -> Final 6 possível, sem Finais 3 e 4
var gentil_osmair := false       # foi gentil -> abre o Final 5
var medalha_billy := false       # pendurou a medalhinha na coleira do Billy (fase 4)
var pau_pego := false            # pegou o pedaço de pau no depósito do matadouro (fase 9B)
var pecas_feitas: Array[String] = []   # peças de roupa já desviradas no matadouro
var segredos: Array[String] = [] # segredos achados (fiado, jornal, foto, pagina, bilhete, santinho...)
var finais_vistos: Array[int] = []
var sina_falou := false         # pegou o número do homem de capa na festa (fase 4)
var sina_ligou := false         # ligou pro homem de capa (fase 7)
var diario_lido := false        # leu o diário do Osmair na tapera (fase 3A)
var lenda := -1                  # lenda que a vó contou na fase 0 (3 = o lobisomem que pede licença)
var objetivos: Array = []        # [{"txt": "...", "feito": false}]

# --- efeitos de tela (lidos pelo pós-processamento) ---
var tinta_vermelha := 0.0        # 0 a 1 (a fuga do milharal usa ~0,1)
var saturacao := 1.0
var tremor := 0.0                # tremor de câmera (decai sozinho)

const SAVE := "user://quaresma.save"

func _ready() -> void:
	_atalhos()
	carregar()

func _process(dt: float) -> void:
	tremor = max(0.0, tremor - dt * 1.5)

# Teclas: WASD, Shift corre, E usa, F lanterna, Esc solta o mouse
func _atalhos() -> void:
	var mapa := {
		"frente": [KEY_W, KEY_UP], "tras": [KEY_S, KEY_DOWN],
		"esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
		"correr": [KEY_SHIFT], "usar": [KEY_E], "lanterna": [KEY_F],
		"pausa": [KEY_ESCAPE], "pular_fala": [KEY_SPACE, KEY_ENTER],
		"ampliar": [KEY_Z], "virar": [KEY_R],   # tela dos segredos: ampliar o jornal, virar a foto
		"folego": [KEY_SPACE],   # escondido: segurar pra prender o fôlego
	}
	for acao in mapa:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
		for k in mapa[acao]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(acao, ev)
	# clique esquerdo também usa (como no navegador)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("usar", m)

# ---------- objetivos ----------
func set_objetivos(lista: Array) -> void:
	objetivos = []
	for t in lista:
		objetivos.append({"txt": t, "feito": false})
	objetivo_mudou.emit(objetivos)

func concluir(txt: String) -> void:
	for o in objetivos:
		if o.txt == txt:
			o.feito = true
	objetivo_mudou.emit(objetivos)
	# como no navegador: a tarefa feita fica riscada um tempinho e some
	await get_tree().create_timer(2.5).timeout
	objetivos = objetivos.filter(func(o): return not (o.txt == txt and o.feito))
	objetivo_mudou.emit(objetivos)

## Acrescenta uma tarefa na lista (o obj() do navegador)
func add_objetivo(txt: String) -> void:
	objetivos.append({"txt": txt, "feito": false})
	objetivo_mudou.emit(objetivos)

## Troca o texto de uma tarefa (o setObjText do navegador: "Regar os canteiros (1/2)")
func renomear_objetivo(velho: String, novo: String) -> void:
	for o in objetivos:
		if o.txt == velho:
			o.txt = novo
	objetivo_mudou.emit(objetivos)

## Some uma tarefa sem marcar como feita
func tirar_objetivo(txt: String) -> void:
	objetivos = objetivos.filter(func(o): return o.txt != txt)
	objetivo_mudou.emit(objetivos)

# ---------- sons ----------
## Toca um som da pasta assets/sons. Com posição, o som sai do lugar (3D).
func tocar(nome: String, pos = null, volume_db := 0.0, tom := 1.0) -> Node:
	var caminho := "res://assets/sons/%s.mp3" % nome
	if not ResourceLoader.exists(caminho):
		push_warning("som não encontrado: " + nome)
		return null
	var s
	if pos == null:
		var p := AudioStreamPlayer.new()
		p.stream = load(caminho)
		p.volume_db = volume_db
		s = p
	else:
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = load(caminho)
		p3.volume_db = volume_db
		p3.unit_size = 6.0
		s = p3
	s.set("pitch_scale", tom)
	get_tree().current_scene.add_child(s)
	if pos != null:
		(s as Node3D).global_position = pos
	s.finished.connect(s.queue_free)
	s.call("play")
	return s

## Música ou ambiente em laço (troca suave)
var _musica: AudioStreamPlayer
func musica(nome: String, volume_db := -8.0) -> void:
	if _musica:
		var velho := _musica
		var tw := create_tween()
		tw.tween_property(velho, "volume_db", -60.0, 1.2)
		tw.tween_callback(velho.queue_free)
	if nome == "":
		_musica = null
		return
	var st = load("res://assets/sons/%s.mp3" % nome)
	if st is AudioStreamMP3:
		st.loop = true
	_musica = AudioStreamPlayer.new()
	_musica.stream = st
	_musica.volume_db = -60.0
	add_child(_musica)
	_musica.play()
	create_tween().tween_property(_musica, "volume_db", volume_db, 1.5)

## Muda o volume da música atual devagar (a trilha que cresce por baixo das falas)
func musica_volume(volume_db: float, tempo := 2.0) -> void:
	if _musica:
		create_tween().tween_property(_musica, "volume_db", volume_db, tempo)

# ---------- salvar ----------
func salvar() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_var({"segredos": segredos, "finais": finais_vistos})

func carregar() -> void:
	if FileAccess.file_exists(SAVE):
		var d = FileAccess.open(SAVE, FileAccess.READ).get_var()
		if d is Dictionary:
			segredos.assign(d.get("segredos", []))
			finais_vistos.assign(d.get("finais", []))
