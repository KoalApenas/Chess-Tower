# Chess Tower 0.2.7

Xadrez roguelike em Lua para Windows x64. Sobreviva a 12 partidas, monte um baralho e conquiste a torre com pelo menos uma vida.

**[Baixar Chess Tower v0.2.7 para Windows x64](https://github.com/KoalApenas/Chess-Tower/releases/download/v0.2.7/Chess-Tower-v0.2.7-win64.zip)** · [Mudanças e testes](docs/balanceamento-v0.2.7.md) · [Guia da loja](docs/cards.md#tokens-e-evoluções)

## Vírus zombie e Pandemia

Um **Z** marca a peça que pode mudar de lado. O dono conserva a peça com 1 de vida por um turno completo para reagir. Dose temporária e Vacina cancelam a conversão. Remendo dá mais tempo. A conversão só acontece no início de uma vez do defensor, se ainda houver um lance legal.

![Dama marcada após Terremoto e Vírus](docs/conversao-v0.2.7.png)

Gambitos do mesmo pacote são diferentes enquanto houver outra opção da raridade sorteada. Você ainda pode acumular cópias na mão. As descrições agora ocupam o outro painel do inventário para manter as escolhas visíveis.

## Resposta ao Terremoto e revenda de pacotes

Uma exclamação indica as peças que podem cair com a repetição de um Terremoto. Passe o mouse para ver o risco. O bot procura rotas de fuga, e a cópia da Gráfica Clandestina precisa esperar três rodadas para atingir de novo a mesma peça. Terremoto e Martelada usados juntos no mesmo turno deixam pelo menos 1 de vida.

Na loja, compare a revenda de cada escolha com o reembolso por pular. A revenda imediata das cartas do mesmo pacote tem como limite o preço pago pelo pacote. Após uma partida, volta a valer o preço individual.

![Duas escolhas com um limite compartilhado](docs/pacote-v0.2.7.png)

## Tokens e evoluções

Recompre gambitos com **Correio Real**, encontre opções extras no **Fundo Falso**, espere uma carta reservada ficar mais barata com **Ampulheta da Vitrine** ou troque uma avulsa com **Contraproposta**. As oito famílias têm dois níveis, que você pode experimentar em **Modo teste → Montar baralho → Tokens**.

![Os oito tokens e suas evoluções](docs/tokens-v0.2.5.png)

Veja também as galerias das [dez lendárias da v0.2.4](docs/cartas-v0.2.4.png) e das [69 cartas da v0.2.3](docs/cartas-v0.2.3.png). Para jogar em rede, use a v0.2.7 nos dois clientes e no servidor.

## Jogar

No pacote portátil, extraia o ZIP e abra **Chess Tower.exe**. Mantenha a pasta `tools` e as DLLs junto ao jogo.

No projeto, abra **Jogar.cmd**. Na primeira execução, o script baixa [LÖVE 11.5](https://github.com/love2d/love/releases/tag/11.5) e [Stockfish 19](https://github.com/official-stockfish/Stockfish/releases/tag/sf_19) se estiverem ausentes. Os arquivos ficam em `tools`. Depois disso, a campanha offline e o treino funcionam sem internet.

- **Multiplayer** pareia dois jogadores no mesmo ante e jogo. Um jogador pode hospedar a partida pelo menu. O outro informa o IPv4 e a porta. Há também um servidor dedicado. Consulte o [guia de rede](docs/multiplayer.md).
- **Offline** começa com as brancas contra o Stockfish. A dificuldade aumenta conforme a tabela.
- **Modo teste** permite escolher cor, relógio, nível e baralho. Clique no número para digitar um valor de 100 a 3190. A posição final do controle seleciona Máximo. Em **Montar baralho**, escolha cartas livremente. Para experimentar os tokens, entre na **Loja de teste** com $50. Após a partida, volte à loja com $50 para testar a recompra e o desconto da reserva. A campanha e as estatísticas ficam intactas.
- **Continuar** retoma a campanha local. Passe o mouse sobre a opção para ver a etapa, o saldo e as vidas.

| Ante | Rapid · 10 min | Blitz · 5 min | Bullet · 2 min |
| --- | ---: | ---: | ---: |
| 1 | 100 | 300 | 500 |
| 2 | 500 | 750 | 1000 |
| 3 | 1000 | 1400 | 1800 |
| 4 | 1800 | 2200 | 2800 |

Cada lado tem seu próprio relógio, sem incremento. No modo offline e no treino, o resultado mostra quanto tempo você gastou nas rodadas 1–10, 11–30 e 31 em diante. Uma rodada engloba uma vez de cada cor, incluindo os movimentos extras. Os níveis são alvos de dificuldade. Abaixo de 1320, o jogo simula erros graduais. No Máximo, a limitação de força fica desligada. A [integração do Stockfish](docs/engine.md) analisa a posição durante a partida. Monitoramento em tempo real libera a barra de avaliação. Cheat e Cara ou coroa liberam sugestões.

## Controles

| Ação | Controle |
| --- | --- |
| Mover peça | Clique na peça e no destino ou arraste |
| Usar gambito | Antes de mover, clique na carta e no alvo ou arraste até a casa. Cartas sem alvo funcionam com um clique |
| Encerrar turno com lance extra disponível | Clique em Passar ao lado do relógio |
| Ver detalhes | Passe o mouse sobre a carta para ler a descrição no painel da direita. Também funciona em peças com efeito |
| Comprar ou vender | Clique na carta e confirme no botão abaixo dela ou arraste entre loja e inventário |
| Reservar uma avulsa | Selecione a carta e clique em Reservar. Clique em Liberar para devolver a vaga aos sorteios |
| Escolher no pacote | Clique na carta e em Escolher ou arraste para o inventário. É possível vender com o pacote aberto |
| Reordenar | Na loja ou no editor, solte uma carta sobre outra do mesmo grupo |
| Cancelar seleção | Botão direito |
| Promover | Clique na peça ou use Q, R, B ou N |
| Ver lances anteriores | Roda do mouse |
| Pausar ou voltar | Esc. A tecla P também abre a pausa |
| Navegar nos menus | Mouse ou setas e Enter |
| Editar nome e tema | Clique no avatar ou entre em Opções e Personalizar |
| Alternar janela e tela cheia sem bordas | F11 |

A vez passa automaticamente após um lance válido, salvo quando um coringa oferece um movimento extra. Há roque, en passant, promoção, xeque, mate e afogamento. A partida empata automaticamente por material insuficiente, terceira repetição ou 50 lances de cada lado sem captura ou avanço de peão. Se o relógio zerar, o adversário vence quando tem material para mate.

## Campanha e loja

Comece com três vidas e $4. Toda partida avança uma etapa. Derrotas custam uma vida. A torre termina ao perder a última vida ou concluir o Bullet do ante 4. Uma nova campanha substitui o progresso anterior ao iniciar a primeira partida.

Rapid paga $1, Blitz $2 e Bullet $3. Some $3 por vitória por mate, $2 por vitória no tempo ou $1 por empate. Cada $4 em caixa antes do pagamento rende $1 de juros, até $5.

A loja abre entre partidas. Há 67 gambitos, 65 coringas, 16 tokens e 6 pacotes. Você pode carregar até cinco gambitos e cinco coringas. O Livro Proibido admite uma sexta carta temporária. Um token fica à venda por ante. Cada evolução ocupa a vaga do token original. Reroll começa em $5 a cada visita e sobe $1 por uso. Veja as [regras das cartas e da loja](docs/cards.md).

## Salvamento

O jogo alterna duas cópias locais em `%APPDATA%\LOVE\ChessTower`. O modo offline grava lances, efeitos, posição, repetições, conversões pendentes, tempo gasto por fase e a segunda jogada pendente. A loja preserva compras, ofertas e pacotes abertos. O jogo lê campanhas da versão 0.1.1. A partida online continua durante a pausa. Sair de uma partida online em andamento conta como derrota. Cancelar a busca antes do pareamento preserva a campanha.

Use `--profile Nome` para separar os arquivos de jogadores no mesmo computador. Use letras sem acentos e números para o identificador. O nome exibido pode ter acentos.

## Desenvolver e validar

No PowerShell, a partir da raiz do projeto, prepare os executáveis e rode as suítes de regras, progressão, rede e motor.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Setup.ps1
.\lab\run.ps1 -Name regras -Suite calibration,chess,run,coverage,card_art,matches,net,engine,danger,impact,response_net,resale,tokens,infection
```

O [laboratório privado](https://github.com/KoalApenas/Chess-Tower/tree/v0.2.7/lab) roda sem som em uma área de trabalho separada. A verificação de interface usa um perfil temporário. Ela compara os textos com os glifos das fontes na resolução final e testa o alinhamento das casas, cliques, arraste, promoção, configurações, compra, venda, pacotes, queima, baralho, turno extra e dois clientes em loopback. No projeto, ela grava as telas e as galerias das cartas em `build/lab/tela/captures`.

```powershell
.\lab\run.ps1 -Name tela -Visual
```

Para criar a pasta portátil e o ZIP em `dist`, execute o comando abaixo.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Build.ps1
```

Com uma versão anterior aberta, acrescente `-SideBySideVersion 0.2.7` ao comando para gerar a pasta `dist\Chess Tower v0.2.7` em paralelo.

## Nitidez da interface

O jogo usa coordenadas de 1280 × 720 para posicionar os elementos. `src/viewport.lua` converte essas posições para pixels inteiros da janela. `src/typography.lua` desenha as fontes TrueType no tamanho final de cada texto. Jersey 10 mantém as bordas da pixel art. Chakra Petch preserva a suavização nos textos menores. O logo e as peças usam ampliação por vizinho mais próximo.

## Estrutura e créditos

- `src/chess.lua` aplica as regras e gera a notação dos lances. `src/stages.lua`, `src/run.lua` e `src/storage.lua` controlam progressão e salvamento.
- `src/game.lua` coordena os modos. `src/app.lua`, `src/menu.lua`, `src/options.lua` e `src/battle.lua` ligam a interface aos controles.
- `src/cards.lua` e `src/expansion.lua` contêm preços, raridades e textos em português e inglês. `src/shop.lua` controla a loja. `src/effects.lua`, `src/gambits.lua`, `src/passives.lua` e `src/movements.lua` resolvem os efeitos em todos os modos. `src/tactics.lua` calcula as previsões do tabuleiro.
- `src/card_art.lua` desenha as cartas em uma grade de 60 × 80 pixels. As medalhas usam 60 × 60 pixels e os quatro novos emblemas ficam em `src/art_tokens.lua`. As ilustrações da expansão ficam em `src/art_gambits_common.lua`, `src/art_jokers_common.lua`, `src/art_uncommon.lua`, `src/art_rare.lua` e `src/art_legendary.lua`. Os efeitos de inclinação, brilho e queima ficam em `src/card_fx.lua` e `src/card_ui.lua`.
- `src/engine*.lua` adapta o protocolo UCI e avalia as restrições de movimento das cartas. `src/server.lua` valida as partidas online.
- As peças, o logo e os ícones são desenhados em Lua em `src/art.lua`. Os efeitos são sintetizados em `src/audio.lua`. O cenário `assets/tower.png` foi criado com ImageGen integrado. O [prompt original](docs/art-prompt.txt) acompanha o projeto.
- Jersey 10 e Chakra Petch usam a SIL Open Font License. As licenças estão em `assets/fonts` e no pacote portátil.
- O jogo chama o Stockfish 19 como processo independente. A distribuição inclui o executável oficial, o código fornecido pelo projeto, a GPL v3 e os créditos em `tools/stockfish`. A licença do LÖVE está em `licenses/love.txt` no pacote.
