# Quaresma em Godot 4: instruções para o Claude Code

Leia primeiro `docs/HISTORIA.md`. É o CLAUDE.md completo do Project "Jogo", com a história, as fases, os finais e o detalhe de cada leva. O usuário copia esse arquivo para cá. Depois leia o `LEIA-ME.md`, que explica o pacote.

## Regras
- Godot 4.3+, GDScript. Comente o código em português. O usuário está começando com engines, então explique onde clicar no editor.
- A fonte de verdade das falas, dos tempos, das posições e das mecânicas é `referencia/index.html`, o jogo do navegador (78ª leva). Antes de portar uma fase, procure a função dela lá: f0, f0b, f1, f2, f3a, f3b, f4, f5, f6, f7, f7b, f8, f9a, f9b, f9c, f10, fRuim, fVolta, finalSina, finalHeranca... Mantenha as falas iguais, com o jeito mineiro.
- Mateus e Ana são menores de idade: nada de romance. Também nada de gore explícito.
- As coordenadas são as do navegador. Use `mundo.chao(x, z)` para a altura do chão.
- Para modelos, use `mundo.criar(chave, pos, rot_y)` e `NPC.new(no)`. As chaves são os nomes em `assets/modelos/`.
- Para interações, use `Interagivel.criar(pai, pos, "Texto", func(j): ...)`. `segurar > 0` faz o jogador ter que segurar o botão.
- Falas: `await ui.falar(nome, texto)`, `await ui.pensar(texto)` e `await ui.escolher([...])`.
- Tarefas: `Estado.set_objetivos([...])` e `Estado.concluir(texto)`.
- Sons: `Estado.tocar(nome, pos)` e `Estado.musica(nome)`.
- Escolhas que mudam o final ficam em `Estado`: grosso_osmair, gentil_osmair, medalha_billy, pau_pego...

## Ordem sugerida do porte
1. Colisão dos modelos GLB (casa_avos, móveis, matadouro_itens) e limites invisíveis.
2. Fase 0 (chegada, vendinha, bolinho, lendas da vó, céu), depois a 0B (madrugada).
3. Fases 1 a 3B (tarefas, minigames de lenha e mandioca, pipa, tapera, câmera do Roberto).
4. Fase 4 (festa e dança), 5 e 6 (milharal: as paredes do labirinto vêm no mundo, mas a colisão do milho e o MZ.pass precisam ser refeitos).
5. Fases 7 a 9C (cerco, casa do Osmair e do Roberto, matadouro com a IA no grafo matNos, luta, Billy).
6. Fase 10 e os finais 1 a 8, galeria e segredos.

Teste cada fase rodando (F5) antes de passar para a próxima.
