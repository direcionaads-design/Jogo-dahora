extends RefCounted
class_name NPC
## Ajudante pros personagens em GLB (vô, vó, Lucas, Osmair, lobisomem, Billy...).
## Os nomes das animações seguem os do navegador (Parado_loop, Andando_loop, Falando_loop...).
## Atenção: na importação a Godot tira o "_loop" do nome (vira "Parado") e já deixa em laço.
## Por isso tocar() aceita os dois jeitos: "Parado_loop" ou "Parado".
##
##   var vo := NPC.new(mundo.criar("vo_monteiro_hd", Vector3(2, 0, 8)))
##   vo.tocar("Falando_loop")
##   await vo.andar_ate(Vector3(0, 0, 5), 1.2)

## Animações que tocam uma vez só (o resto fica em laço)
const UMA_VEZ := ["JumpScare", "Atacar", "Levantar", "Ficar_de_quatro", "Rugido", "Atacando", "Cabeca_virando"]

var no: Node3D
var anim: AnimationPlayer
var mundo: Node3D        # pra andar seguindo a altura do chão (opcional)
var _tw: Tween           # a caminhada em andamento

func _init(n: Node3D, m: Node3D = null) -> void:
	no = n
	mundo = m
	anim = n.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		for nome in anim.get_animation_list():
			if not nome in UMA_VEZ:
				anim.get_animation(nome).loop_mode = Animation.LOOP_LINEAR

func animacoes() -> PackedStringArray:
	return anim.get_animation_list() if anim else PackedStringArray()

func _nome(nome: String) -> String:
	if anim == null:
		return ""
	if anim.has_animation(nome):
		return nome
	var curto := nome.trim_suffix("_loop")
	return curto if anim.has_animation(curto) else ""

func tocar(nome: String, mistura := 0.22, vel := 1.0) -> void:
	var n := _nome(nome)
	if n != "" and (anim.current_animation != n or not anim.is_playing()):
		anim.play(n, mistura, vel)

## Anda até o ponto em linha reta, seguindo a altura do chão (sem desviar de nada;
## pra perseguição use NavigationAgent3D ou o grafo do matadouro)
func andar_ate(alvo: Vector3, vel := 1.2, anim_andar := "Andando_loop") -> void:
	tocar(anim_andar)
	var d := alvo - no.global_position
	d.y = 0
	if d.length() > 0.01:
		no.rotation.y = atan2(d.x, d.z)
	var y_fim := alvo.y
	if mundo:
		y_fim = mundo.chao(alvo.x, alvo.z)
	if _tw and _tw.is_valid():
		_tw.kill()
	var tw := no.create_tween()
	_tw = tw
	tw.tween_property(no, "global_position", Vector3(alvo.x, y_fim, alvo.z), max(d.length() / vel, 0.05))
	await tw.finished

## Anda por uma lista de pontos (Vector2 x/z), como o walk() do navegador
func caminho(pontos: Array, vel := 1.2, anim_andar := "Andando_loop") -> void:
	for p in pontos:
		await andar_ate(Vector3(p.x, 0, p.y), vel, anim_andar)
	tocar("Parado_loop")

func olhar(p: Vector3) -> void:
	var d := p - no.global_position
	if Vector2(d.x, d.z).length() > 0.001:
		no.rotation.y = atan2(d.x, d.z)

## Põe o personagem no chão em (x, z), olhando pra (lx, lz) se der
func por(x: float, z: float, olhar_p = null) -> void:
	if _tw and _tw.is_valid():   # cancela uma caminhada que ainda estava andando
		_tw.kill()
	no.visible = true
	no.global_position = Vector3(x, mundo.chao(x, z) if mundo else no.global_position.y, z)
	if olhar_p != null:
		olhar(Vector3(olhar_p.x, 0, olhar_p.y))
