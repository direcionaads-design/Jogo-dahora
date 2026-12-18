# Quaresma: projeto Godot 4

Este pacote é o ponto de partida para levar o Quaresma do navegador para a Godot. Ele traz todos os arquivos do jogo atual (78ª leva) já convertidos, o mapa inteiro no lugar e os sistemas básicos funcionando. O roteiro das fases ainda precisa ser portado, fase por fase. Para isso servem o `CLAUDE.md` e a versão do navegador (em `referencia/`).

## O que vem no pacote

| Pasta | Conteúdo |
|---|---|
| `assets/modelos/` | Os 123 modelos do jogo em `.glb` normal: personagens com esqueleto e animações, móveis, casas, matadouro, lobisomem etc. A compactação do navegador foi desfeita (16 bits → float, sem gzip). |
| `assets/mundo/` | A geometria que o navegador monta em código: chão com os morros, estradas, casas feitas à mão, cercas, matadouro, labirinto do milharal, árvores, moitas e capim. Já vem em coordenadas de mundo e dividida em pedaços de 80 m. |
| `dados/instancias.json` | Onde fica cada modelo GLB no mapa: 235 objetos, com a matriz, a altura do morro, se está visível e quais peças internas estão escondidas ou mexidas. |
| `assets/sons/` | 109 sons em mp3: passos, rugidos, uivos, portas, telefone, músicas, rádios, ambiente de dia e de noite etc. |
| `assets/texturas/` | Grama e terra do chão, reboco, atlas das árvores, milho, madeira e céu. |
| `assets/img/` | Imagens dos segredos: diários, caderno do Osmair, jornal, foto, santinho, bilhete, fiado, retrato, placa, máscara do Lucas e pegadas. |
| `scripts/` | `estado.gd` (estado global e sons), `jogador.gd` (Mateus em 1ª pessoa), `mundo.gd` (monta o mapa), `ui.gd` (falas, pensamentos, escolhas, tarefas, pós-processamento), `interagivel.gd` (o "[E] Fazer tal coisa"), `npc.gd` (anima e move personagens) e `main.gd` (luz, céu, neblina e uma cena de exemplo). |
| `shaders/` | Chão com grama e terra misturadas, cor de vértice com reboco, folhagem com recorte e pós-processo (grão, vinheta, tinta vermelha). |
| `referencia/index.html` | O jogo do navegador inteiro, com ~13 mil linhas de código. É a fonte de verdade para falas, tempos, posições e mecânicas. |

## Passo a passo

1. **Instale a Godot 4.3 ou mais nova**, versão "Standard" (não precisa da .NET). Baixe em godotengine.org. É só descompactar e abrir, sem instalador.
2. **Junte as partes do pacote.** Descompacte as 3 partes do zip na mesma pasta: `parte1` traz o projeto, `parte2` e `parte3` trazem os modelos. No fim deve existir `quaresma_godot/project.godot` e `quaresma_godot/assets/modelos/` com 123 arquivos `.glb`.
3. **Abra o projeto.** Na Godot, clique em **Importar**, escolha o `project.godot` e clique em **Importar e editar**.
4. **Espere a importação.** Na primeira vez a Godot converte todos os modelos, sons e texturas. Leva alguns minutos (a barra aparece embaixo). Ela cria a pasta `.godot/` sozinha.
5. **Rode o jogo** com **F5** ou o botão ▶ no canto de cima. A cena principal (`cenas/main.tscn`) já está marcada. O Mateus aparece no terreiro, de frente pra casa dos avós, com o vô na varanda e o Billy deitado. Chegue perto do vô e aperte E para ver a conversa de exemplo, com escolha.
   - Controles: WASD anda, Shift corre, E (ou clique) interage e avança as falas, F liga a lanterna, Esc solta o mouse.
6. **Continue o porte com o Claude Code** dentro da pasta do projeto:
   - Copie o `CLAUDE.md` do Project "Jogo" do claude.ai (o arquivo grande, com a história toda) para `docs/HISTORIA.md`. O `CLAUDE.md` deste pacote aponta para ele.
   - Instale as skills (comandos no `CLAUDE.md` do Project: router, godot, disciplines e godot-genre-horror).
   - Peça uma fase por vez, por exemplo: *"Leia o CLAUDE.md e o docs/HISTORIA.md. Porte a fase 0 (chegada) usando a função f0 do referencia/index.html como base."*

## Como as coisas se encaixam

- **Coordenadas:** são as mesmas do navegador. A casa dos avós fica em (0, 0) e a frente aponta para +z. O curral fica em (30, -14), o milharal em x -39,8 a 11,4 e z 44,8 a 96, e o matadouro em (-108, -121). O resto está no `CLAUDE.md`, seção 9. Uma posição tirada do código do navegador funciona igual aqui.
- **Morros:** no navegador a altura do morro é somada no shader. Aqui ela já vem "assada" no mundo, e cada modelo recebe a altura do chão onde está. Para pôr algo novo no chão, use `mundo.chao(x, z)`.
- **Estado do mapa:** o mapa foi exportado como ele fica quando o jogo abre (fase 0, de tarde). Objetos que aparecem e somem por fase estão no `instancias.json` com `"vis": false` e entram na cena escondidos. Personagens não estão no mapa: cada fase cria os seus com `mundo.criar("vo_monteiro_hd", posição)`.
- **Animações:** os personagens (vô, vó, Lucas, Osmair, Antônio, Roberto, Ana, pais, policiais, dançarinos) têm `Parado_loop`, `Andando_loop`, `Correndo_loop`, `Falando_loop`, `Sentado_loop`, `Desmaiado_loop`, `Assustado_loop`, `Escondido_loop`, `Dancando_par_loop`, `Dancando_solo_loop` e `Dirigindo_loop`. O lobisomem tem `Parado`, `Andando`, `Farejando`, `Rugido`, `Atacar`, `JumpScare`, `Ficar_de_quatro`, `Parado_quatro`, `Correndo` e `Levantar`. No navegador, `Parado` vira `Parado_de_pe`. O Billy tem `Latindo_loop`, `Rosnando_loop`, `Comendo_loop`, `Deitado_loop`, `Caido_loop` e outras.
- **Colisão:** o chão, as casas e as cercas feitas à mão ganham colisão automática (trimesh). Os modelos GLB ainda não têm. Na importação, dá para marcar *Physics → Generate* em cada modelo, ou adicionar `-col` no nome do nó. As paredes do milharal e os limites invisíveis (G.limite) precisam ser refeitos.

## O que este pacote NÃO faz (ainda)

- **As fases, cenas e finais não estão portados.** As cerca de 13 mil linhas de lógica do navegador (fases 0 a 10, os 8 finais, minigames, IA do lobisomem no matadouro, cerco, fuga do milharal, telefone de disco, segredos, galeria) precisam ser reescritas em GDScript. O pacote entrega a base: mapa, modelos, sons, jogador, falas, interação e pós-processo. O porte é o trabalho seguinte, fase por fase.
- Ficaram de fora alguns elementos visuais: placas e cartazes pintados em canvas (texto desenhado em código), o céu com nuvens do navegador (aqui é um céu procedural simples) e o relevo de madeira dos GLB (WOOD_MAT).
- O som sintetizado do navegador (passos de reserva, blips das falas, susto de gente) não vira arquivo. Os sons gravados estão todos aqui.

## O que foi testado e o que não foi

- **Testado:** os 123 modelos foram convertidos e conferidos (estrutura do glTF válida, sem compactação, tamanhos certos e esqueletos e animações mantidos). Abri alguns na biblioteca trimesh e o tamanho bateu, por exemplo o lobisomem com 2,15 m. O mundo foi exportado do jogo rodando e conferido numa vista de cima. Os sons foram extraídos e são mp3 válidos.
- **Não testado:** não tenho a Godot aqui. O projeto e os scripts **não foram abertos na Godot**. Pode aparecer algum erro pequeno de script na primeira vez. Se aparecer, cole a mensagem no Claude Code, que ele corrige.
