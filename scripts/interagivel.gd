extends Node3D
class_name Interagivel
## Ponto de interação: o aviso "[E] texto" aparece quando o jogador olha pra ele de perto.
## Ligue o sinal "usado" (ou passe uma função em "ao_usar") pra fazer a ação.
## segurar > 0: precisa segurar E/clique esse tanto de segundos (desvirar roupa, girar manivela...).

signal usado(jogador)

@export var texto := "Usar"
@export var alcance := 2.0     # metros
@export var raio := 0.4        # tamanho do objeto (pro ângulo de mira)
@export var segurar := 0.0
@export var uma_vez := false
var ativo := true
var ao_usar: Callable

func _ready() -> void:
	add_to_group("interagivel")

func usar(jogador) -> void:
	if uma_vez:
		ativo = false
	usado.emit(jogador)
	if ao_usar.is_valid():
		ao_usar.call(jogador)

## Atalho pra criar em código: Interagivel.criar(self, Vector3(...), "Pegar o balde", func(j): ...)
static func criar(pai: Node, pos: Vector3, txt: String, acao: Callable, alc := 2.0, seg := 0.0) -> Interagivel:
	var n := Interagivel.new()
	n.texto = txt
	n.alcance = alc
	n.segurar = seg
	n.ao_usar = acao
	pai.add_child(n)
	n.global_position = pos
	return n
