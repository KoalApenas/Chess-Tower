# Chess Tower 0.1.1

Xadrez roguelike em Lua para Windows x64. Vença 12 partidas para conquistar a torre.

## Jogar

No pacote portátil, extraia o ZIP e abra **Chess Tower.exe**. Mantenha a pasta `tools` e as DLLs junto ao jogo.

No projeto, abra **Jogar.cmd**. Na primeira execução, o script baixa [LÖVE 11.5](https://github.com/love2d/love/releases/tag/11.5) e [Stockfish 19](https://github.com/official-stockfish/Stockfish/releases/tag/sf_19) se estiverem ausentes. Os arquivos ficam em `tools`. Depois disso, a campanha offline e o treino funcionam sem internet.

- **Multiplayer** pareia dois jogadores no mesmo ante e jogo. Um jogador pode hospedar a partida pelo menu. O outro informa o IPv4 e a porta. Há também um servidor dedicado. Consulte o [guia de rede](docs/multiplayer.md).
- **Offline** começa com as brancas contra o Stockfish. A dificuldade aumenta conforme a tabela.
- **Modo teste** permite escolher cor, relógio e nível. Clique no número para digitar um valor de 100 a 3190. A posição final do controle seleciona Máximo. O teste preserva a campanha e as estatísticas.
- **Continuar** retoma a campanha local. Passe o mouse sobre a opção para ver a etapa, o saldo e as vidas.

| Ante | Rapid · 10 min | Blitz · 5 min | Bullet · 2 min |
| --- | ---: | ---: | ---: |
| 1 | 100 | 300 | 500 |
| 2 | 500 | 750 | 1000 |
| 3 | 1000 | 1400 | 1800 |
| 4 | 1800 | 2200 | 2800 |

Cada lado tem seu próprio relógio, sem incremento. Os níveis são alvos de dificuldade. Abaixo de 1320, o jogo simula erros graduais. No Máximo, a limitação de força fica desligada e o motor recebe até 1,4 segundo por lance. A [integração do Stockfish](docs/engine.md) mantém a análise durante a partida e não exibe sugestões de lance.

## Controles

| Ação | Controle |
| --- | --- |
| Mover peça | Clique na peça e no destino ou arraste |
| Cancelar seleção | Botão direito |
| Promover | Clique na peça ou use Q, R, B ou N |
| Ver lances anteriores | Roda do mouse |
| Pausar ou voltar | Esc. A tecla P também abre a pausa |
| Navegar nos menus | Mouse ou setas e Enter |
| Editar nome e tema | Clique no avatar ou entre em Opções e Personalizar |
| Alternar janela e tela cheia sem bordas | F11 |

A vez passa automaticamente após um lance válido. Há roque, en passant, promoção, xeque, mate e afogamento. A partida empata automaticamente por material insuficiente, terceira repetição ou 50 lances de cada lado sem captura ou avanço de peão. Se o relógio zerar, o adversário vence quando tem material para mate.

## Regras provisórias da campanha

Comece com três vidas e $0. Uma vitória rende $5 e libera o próximo jogo. A derrota custa uma vida e mantém a etapa. Empates repetem a partida sem penalidade. O último Bullet do ante 4 encerra a torre. Uma nova campanha substitui o progresso anterior ao iniciar a primeira partida.

A loja abre entre vitórias. O catálogo está vazio nesta versão. Os espaços de gambitos e coringas estão reservados. Não há cartas, pacotes ou tokens utilizáveis. O preço do reroll começa em $5 por visita e sobe $1 após cada renovação bem-sucedida. O botão permanece desativado enquanto não há ofertas.

## Salvamento

O jogo alterna duas cópias locais em `%APPDATA%\LOVE\ChessTower`. O modo offline grava a cada lance, ao pausar e ao sair. O histórico permite reconstruir a posição e as repetições. A partida online continua durante a pausa. Sair de uma partida online em andamento conta como derrota. Cancelar a busca antes do pareamento preserva a campanha.

Use `--profile Nome` para separar os arquivos de jogadores no mesmo computador. Use letras sem acentos e números para o identificador. O nome exibido pode ter acentos.

## Desenvolver e validar

No PowerShell, a partir da raiz do projeto, prepare os executáveis e rode as suítes de regras, progressão, rede e motor.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Setup.ps1
.\tools\love-11.5-win64\lovec.exe . --test chess run net engine
```

A verificação de interface usa um perfil temporário separado. Ela compara os textos com os glifos das fontes na resolução final e testa o alinhamento das casas, cliques, arraste, promoção, configurações, campanha, treino e dois clientes em loopback. No projeto, ela grava as telas em `captures`.

```powershell
New-Item -ItemType Directory -Force captures
.\tools\love-11.5-win64\lovec.exe . --smoke
```

Para criar a pasta portátil e o ZIP em `dist`, execute o comando abaixo.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Build.ps1
```

Com uma versão anterior aberta, acrescente `-SideBySideVersion 0.1.1` ao comando para gerar a pasta `dist\Chess Tower v0.1.1` em paralelo.

## Nitidez da interface

O jogo usa coordenadas de 1280 × 720 para posicionar os elementos. `src/viewport.lua` converte essas posições para pixels inteiros da janela. `src/typography.lua` desenha as fontes TrueType no tamanho final de cada texto. Jersey 10 mantém as bordas da pixel art. Chakra Petch preserva a suavização nos textos menores. O logo e as peças usam ampliação por vizinho mais próximo.

## Estrutura e créditos

- `src/chess.lua` aplica as regras e gera a notação dos lances. `src/stages.lua`, `src/run.lua` e `src/storage.lua` controlam progressão e salvamento.
- `src/game.lua` coordena os modos. `src/app.lua`, `src/menu.lua`, `src/options.lua` e `src/battle.lua` ligam a interface aos controles.
- `src/engine*.lua` adapta o protocolo UCI e avalia as restrições de movimento previstas para as cartas futuras. `src/server.lua` valida as partidas online.
- As peças, o logo e os ícones são desenhados em Lua em `src/art.lua`. Os efeitos são sintetizados em `src/audio.lua`. O cenário `assets/tower.png` foi criado com ImageGen integrado. O [prompt original](docs/art-prompt.txt) acompanha o projeto.
- Jersey 10 e Chakra Petch usam a SIL Open Font License. As licenças estão em `assets/fonts` e no pacote portátil.
- O jogo chama o Stockfish 19 como processo independente. A distribuição inclui o executável oficial, o código fornecido pelo projeto, a GPL v3 e os créditos em `tools/stockfish`. A licença do LÖVE está em `licenses/love.txt` no pacote.
