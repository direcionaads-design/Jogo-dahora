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
	await get_tree().physics_frame
	await get_tree().physics_frame
	jogador.global_position = Vector3(1.0, mundo.chao(1.0, 11.0) + 0.05, 11.0)
	jogador.rotation.y = 0.0   # olhando pra casa (-z)
	hora("tarde")
	Estado.musica("dia", -14.0)
	_cena_exemplo()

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

# ---------- cena de exemplo ----------
## Mostra como juntar modelo animado + interação + fala com escolha + tarefas.
## Falas tiradas da fase 1 (curral) do navegador.
func _cena_exemplo() -> void:
	Estado.set_objetivos(["Conversar com o vô na varanda"])
	var vo := NPC.new(mundo.criar("vo_monteiro_hd", Vector3(2.6, mundo.chao(2.6, 7.4), 7.4), PI))
	vo.tocar("Parado_loop")
	var billy := NPC.new(mundo.criar("billy", Vector3(3.75, mundo.chao(3.75, 6.4), 6.9), PI * 0.7))
	billy.tocar("Deitado_loop")
	var ponto := Interagivel.criar(mundo, vo.no.global_position + Vector3(0, 1.5, 0), "Conversar com o vô", Callable(), 2.5)
	ponto.raio = 0.6
	ponto.uma_vez = true
	ponto.ao_usar = func(_j):
		jogador.pode_mover = false
		jogador.olhar_para(vo.no.global_position + Vector3(0, 1.55, 0))
		vo.olhar(jogador.global_position)
		vo.tocar("Falando_loop")
		await ui.falar("Mateus", "Vô, o senhor comprou cavalo? Ouvi trote de madrugada.")
		await ui.falar("Vô", "Cavalo? Faz anos que num tem cavalo nessa fazenda, Mateus. E ninguém aqui por perto tem.")
		await ui.falar("Vô", "Num duvida não, ainda mais na quaresma. Ontem eram sete galinhas, hoje tem seis.")
		var r: int = await ui.escolher(["Ah, vô...", "Tá falando sério?", "(Ficar calado)"])
		match r:
			0: await ui.falar("Vô", "Pode rir. Na sua idade eu também ria.")
			1: await ui.falar("Vô", "Sério como missa de domingo, menino.")
			2: await ui.pensar("...")
		vo.tocar("Parado_loop")
		Estado.concluir("Conversar com o vô na varanda")
		jogador.pode_mover = true
		await ui.pensar("Isso é história de vô... né?")
