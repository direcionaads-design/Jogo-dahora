extends RefCounted
class_name NPC
## Ajudante pros personagens em GLB (vô, vó, Lucas, Osmair, lobisomem, Billy...).
## Os modelos têm as mesmas animações do navegador: Parado_loop, Andando_loop,
## Correndo_loop, Falando_loop, Sentado_loop, Desmaiado_loop... (o lobisomem:
## Parado_de_pe, Andando_de_pe, Correndo, Farejando, Rugido, Atacar, JumpScare...).
##
##   var vo := NPC.new(mundo.criar("vo_monteiro_hd", Vector3(2, 0, 8)))
##   vo.tocar("Falando_loop")
##   await vo.andar_ate(Vector3(0, 0, 5), 1.2)

var no: Node3D
var anim: AnimationPlayer

func _init(n: Node3D) -> void:
	no = n
	anim = n.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		for nome in anim.get_animation_list():   # tudo que termina em _loop fica em laço
			if nome.ends_with("_loop") or nome in ["Parado", "Andando", "Correndo", "Parado_quatro", "Farejando"]:
				anim.get_animation(nome).loop_mode = Animation.LOOP_LINEAR

func animacoes() -> PackedStringArray:
	return anim.get_animation_list() if anim else PackedStringArray()

func tocar(nome: String, mistura := 0.22, vel := 1.0) -> void:
	if anim and anim.has_animation(nome):
		anim.play(nome, mistura, vel)

## Anda em linha reta até o ponto (sem desvio de obstáculo; pra perseguição use NavigationAgent3D)
func andar_ate(alvo: Vector3, vel := 1.2, anim_andar := "Andando_loop") -> void:
	tocar(anim_andar)
	var d := alvo - no.global_position
	d.y = 0
	if d.length() > 0.01:
		no.rotation.y = atan2(d.x, d.z)
	var tw := no.create_tween()
	tw.tween_property(no, "global_position", Vector3(alvo.x, no.global_position.y, alvo.z), d.length() / vel)
	await tw.finished
	tocar("Parado_loop")

func olhar(p: Vector3) -> void:
	var d := p - no.global_position
	no.rotation.y = atan2(d.x, d.z)
