extends Node3D
## Cena principal: luz, céu, neblina, o mapa, o Mateus e uma cena de exemplo
## (conversa com o vô na varanda) mostrando como montar as fases.
##
## Daqui pra frente, cada fase do roteiro (CLAUDE.md, seção 7) vira uma função
## ou um script em scripts/fases/, seguindo a versão do navegador (referencia/index.html).

var mundo   # Node3D com mundo.gd
var ui      # CanvasLayer com ui.gd
var jogador # CharacterBody3D com jogador.gd
var sol: DirectionalLight3D
var amb: WorldEnvironment

func _ready() -> void:
	_ambiente()
	mundo = Node3D.new()
	mundo.name = "Mundo"
	mundo.set_script(load("res://scripts/mundo.gd"))
	add_child(mundo)
	ui = CanvasLayer.new()
	ui.name = "UI"
	ui.set_script(load("res://scripts/ui.gd"))
	add_child(ui)
	jogador = CharacterBody3D.new()
	jogador.name = "Mateus"
	jogador.set_script(load("res://scripts/jogador.gd"))
	add_child(jogador)
	# espera a colisão do mundo ficar pronta pra pôr o Mateus no chão do terreiro
	if not mundo.esta_pronto:
		await mundo.pronto
	jogador.global_position = Vector3(1.0, mundo.chao(1.0, 11.0) + 0.05, 11.0)
	jogador.rotation.y = 0.0   # olhando pra casa (-z)
	hora("tarde")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--foto="):   # ferramenta de teste (teste/foto.gd): só tira fotos
			var foto := Node.new()
			foto.set_script(load("res://teste/foto.gd"))
			add_child(foto)
			return
	if "--bot" in OS.get_cmdline_user_args():
		var bot := Node.new()
		bot.set_script(load("res://teste/bot.gd"))
		add_child(bot)
	_rodar_fases()

# ---------- fases ----------
## Ordem das fases já portadas. Cada uma é um script em scripts/fases/ (extends Fase).
## Pra testar uma fase direto: Projeto > Configurações do Projeto > Geral > Aplicação > Executar,
## ou rode com o argumento "--fase=f0" (Depurar > Personalizar argumentos de execução).
const FASES := ["f0", "f0b", "f1", "f2", "f3a", "f3b", "f4", "f5", "f6", "f7", "f7b", "f8", "f9a"]

func _rodar_fases() -> void:
	var inicio := 0
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--fase="):
			inicio = max(0, FASES.find(a.trim_prefix("--fase=")))
	for i in range(inicio, FASES.size()):
		Estado.fase = FASES[i]
		var f: Fase = load("res://scripts/fases/%s.gd" % FASES[i]).new()
		f.name = FASES[i]
		add_child(f)
		f.iniciar(self)
		Segredos.colocar(f)   # os papéis escondidos desta fase (scripts/segredos.gd)
		await f.rodar()
		var desvio := f.desvio
		f.queue_free()
		if desvio == "final":   # acabou num final: os créditos já passaram
			print("BOT: FINAL")
			if "--bot" in OS.get_cmdline_user_args():
				get_tree().quit()
				return
			await ui.card("Fim", "Feche o jogo e aperte F5 pra jogar de novo.", 600.0)
			return
		if desvio != "":   # outro caminho, que ainda não foi portado
			print("BOT: DESVIO ", desvio)
			if "--bot" in OS.get_cmdline_user_args():
				get_tree().quit()
				return
			await ui.card("Continua...", "Esse caminho (o Final 4, saindo cedo da festa) ainda não foi portado.", 600.0)
			return
	if "--bot" in OS.get_cmdline_user_args():
		print("BOT: FIM DAS FASES")
		get_tree().quit()
		return
	# o resto ainda não foi portado
	await ui.card("Continua...", "A fase 9B (dentro do matadouro: as peças de roupa e a espingarda) é a próxima a ser portada.", 600.0)

# ---------- luz e neblina ----------
func _ambiente() -> void:
	amb = WorldEnvironment.new()
	var env := Environment.new()
	var ceu := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	ceu.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = 0.012
	env.ssao_enabled = true
	amb.environment = env
	add_child(amb)
	sol = DirectionalLight3D.new()
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 80.0
	add_child(sol)

## Horários do navegador (TIMES): tarde, manha, noite, madrugada, matadouro
func hora(qual: String) -> void:
	var env := amb.environment
	var mat := env.sky.sky_material as ProceduralSkyMaterial
	match qual:
		"tarde", "manha":
			sol.rotation_degrees = Vector3(-38, 35 if qual == "tarde" else -120, 0)
			sol.light_energy = 1.1
			sol.light_color = Color(1.0, 0.93, 0.8)
			mat.sky_top_color = Color(0.42, 0.58, 0.8)
			mat.sky_horizon_color = Color(0.75, 0.78, 0.74)
			env.fog_light_color = Color(0.7, 0.74, 0.7)
			env.fog_density = 0.008
			env.ambient_light_energy = 0.8
			jogador.lanterna.visible = false
		"fimtarde":   # o fim da tarde: sol baixo, laranja, e a sombra comprida
			sol.rotation_degrees = Vector3(-9, 70, 0)
			sol.light_energy = 0.85
			sol.light_color = Color(1.0, 0.66, 0.38)
			mat.sky_top_color = Color(0.32, 0.38, 0.6)
			mat.sky_horizon_color = Color(0.95, 0.62, 0.4)
			env.fog_light_color = Color(0.75, 0.55, 0.42)
			env.fog_density = 0.01
			env.ambient_light_energy = 0.55
			jogador.lanterna.visible = false
		"noite", "madrugada", "matadouro":
			sol.rotation_degrees = Vector3(-50, 60, 0)
			sol.light_energy = 0.06 if qual != "matadouro" else 0.02
			sol.light_color = Color(0.55, 0.62, 0.85)
			mat.sky_top_color = Color(0.01, 0.015, 0.03)
			mat.sky_horizon_color = Color(0.03, 0.04, 0.05)
			env.fog_light_color = Color(0.02, 0.025, 0.03)
			env.fog_density = 0.05
			env.ambient_light_energy = 0.08
			jogador.lanterna.visible = true
