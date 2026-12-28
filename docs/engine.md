# Stockfish no Chess Tower

O LÖVE inicia o Stockfish em outro processo. A comunicação usa UCI em uma thread própria, sem janela de console. O conector usa a API do Windows via LuaJIT. A distribuição mantém o executável original do Stockfish.

O jogo procura `tools/stockfish/stockfish.exe` e depois `stockfish.exe` na raiz do projeto ou ao lado do jogo empacotado. A variável de ambiente `STOCKFISH_PATH` tem precedência e deve apontar para o arquivo executável.

## Ciclo da partida

- Crie o conector com `local engine = require("src.engine").new()`.
- Chame `engine:position(board, nil, rules)` ao entrar em uma posição humana, inclusive na partida em rede. A análise contínua usa `go infinite` no xadrez comum.
- Para pedir um lance, passe o nível numérico ou `"max"` no lugar de `nil`.
- Consulte `engine:update(dt)` a cada quadro. O retorno contém um lance UCI apenas na vez do bot. O retorno especial `"pass"` só pode ocorrer se a segunda jogada for opcional.
- `engine.depth` mostra a maior profundidade alcançada na posição. `engine.score` estima a vantagem em centipeões do ponto de vista do lado da vez, com valores próximos de ±100000 para mate. O coringa Monitoramento em tempo real usa essa avaliação.
- `engine.hint` recebe o melhor lance em UCI. Para a face de erro de Cara ou coroa, `rules.needBadHint = true` habilita MultiPV nas buscas humanas e preenche `engine.badHint` com a opção pior avaliada entre os outros lances. Se só há um lance possível, as duas dicas coincidem. Os campos são limpos ao trocar de posição.
- `engine:stop()` interrompe buscas na pausa ou ao fim da partida. `engine:close()` libera o processo na saída. Sempre que uma posição é substituída, o conector descarta a resposta anterior antes da próxima busca.

O motor recebe a posição em FEN. A contagem de repetições e a decisão final de empate pertencem ao árbitro em Lua.

## Níveis

No início, o conector lê os limites de `UCI_Elo` anunciados pelo Stockfish. No Stockfish 19 local, o intervalo vai de 1320 a 3190. Dentro dele, o bot usa `UCI_LimitStrength`. Abaixo do piso, usa `Skill Level 0` e às vezes só considera dois candidatos legais sorteados. A frequência dessas distrações cresce quando o nível cai. O sorteio ocorre uma vez entre os lances iniciais do bot. Todas as respostas legais do rival continuam disponíveis para avaliar os candidatos.

No máximo, a limitação de força fica desligada. O bot ainda tem um orçamento de 1,4 segundo por lance comum. Os números do jogo representam dificuldades aproximadas. A força real varia com hardware e tempo de reflexão. Consulte a [documentação de força do Stockfish](https://official-stockfish.github.io/docs/stockfish-wiki/Stockfish-FAQ.html).

## Regras das cartas

`Effects.rules(run)` reúne as marcas e os passivos dos dois lados. O árbitro `src/chess.lua` recebe essa tabela em `legal`, `play`, `moveInfo`, `attacked`, `inCheck` e `result`.

Na v0.2.3, `src/movements.lua` descreve trocas, saltos, movimentos emprestados e permissões de uso único. Gêmeos e Preço do Salto podem usar as mesmas coordenadas que um avanço comum. A análise envia a posição resultante dessas ações ao motor. O árbitro verifica o caminho do rei na Ponte Levadiça, o ataque do bispo sobrevivente em Viúva e os limites de Fumaça. O planejador aplica Toque de Recolher às respostas da cor atingida.

Tira-Teima e Casa de Fuga usam cópias da posição, dos relógios e dos efeitos para calcular respostas legais. Quando o primeiro lance permite continuação, a simulação considera a opção de passar. Nenhuma dessas previsões consome cartas extras ou avança os sorteios da partida.

- `frozen`, `intangible`, `pawnLeap`, `yin`, `yang` e `mistress` são mapas por casa, como `{frozen = {g8 = true}}`. Uma peça congelada permanece defendendo suas casas. Uma peça intangível permite passagem e pode ser capturada se for inimiga.
- O Gambito do peão e Yin substituem os movimentos e ataques do peão pelos saltos do cavalo até o fim do turno, inclusive no lance extra. O peão pode capturar no salto. Avanços, capturas diagonais e en passant ficam desativados. A peça continua sendo um peão para promoção, recompensas e o coringa Peão tunado.
- `queenKnight`, `emperor`, `rookMan`, `doublePawn`, `doubleKnight` e `extraPawn` são mapas por cor, como `{doublePawn = {w = true}}`. O campo `cavalier` distingue o salto temporário da dama do efeito permanente. RookMan transforma a peça que tomou a torre antes de calcular o xeque.
- Um primeiro lance sem xeque pode abrir uma segunda jogada. `board.again` guarda a casa de chegada, `againSame` permite repetir a peça e `againPawn` permite mover qualquer peão após mover uma peça de outro tipo. As autorizações se combinam sem conceder um terceiro lance. `board:pass()` encerra o turno e preserva o alvo de en passant do primeiro lance. A forma antiga `{again = "g1"}` continua válida para uma peça específica.
- `board:moveInfo(uci, rules)` informa a casa da captura, inclusive en passant, e o deslocamento da torre no roque. Transformações entre lances usam `board:setPiece(casa, peça)` e `board:refresh()` para reiniciar o histórico de repetição após a alteração.

## Limites da análise

O adaptador `src/engine_turn.lua` restringe `searchmoves` à interseção entre os lances permitidos pelas cartas e os lances ortodoxos. Um movimento exclusivo da variante é aplicado em uma cópia do tabuleiro. O Stockfish recebe a FEN resultante e o adaptador inverte o sinal da avaliação quando muda a cor da vez. Quando há uma jogada extra, também avalia o tabuleiro intermediário com o mesmo lado na vez e as opções legais da continuação.

Contra uma peça congelada ou uma zona de ataque ampliada, o adaptador restringe as respostas legais de cada candidato. Contra poderes do adversário, compara a resposta convencional com uma ameaça especial selecionada por material, xeque e mate, inclusive ataques em duas jogadas. Essa previsão é aproximada. A busca mais profunda segue o xadrez comum. O efeito futuro de veneno, vírus, dinheiro e novas cartas não entra no cálculo.

O Stockfish 19 rejeita posições nas quais seria possível capturar o rei adversário, há peões nas fileiras extremas ou o material excede as promoções possíveis. Nesses casos a análise tenta primeiro as posições após cada lance legal. Se a FEN continuar incompatível, o árbitro examina as respostas legais do adversário e seleciona a ameaça mais forte por material e xeque. Uma captura pode restabelecer uma posição compatível com a UCI. Caso contrário, o árbitro estima a vantagem localmente, incluindo mate e afogamento.

A partir da v0.2.6, o jogador automático avalia quais peças podem cair se o adversário repetir um Terremoto no mesmo centro. A previsão usa a região atingida, o turno do impacto, a vida e a proteção públicas. Considera a segurança de uma retirada legal e, quando há tempo, a possibilidade de abrir uma saída para a jogada seguinte. A análise exibida ao jogador continua em centipeões e a preferência por fuga não suplanta um mate forçado.

A geração de variantes usa uma corrotina com pausas entre quadros. Durante a vez humana, buscas com vários ramos repetem rodadas com orçamentos crescentes. Uma troca de posição cancela a análise anterior e descarta respostas atrasadas.

## Lendárias

O árbitro calcula xeques, cravadas e fugas com Bateria Imperial e A Falange. No portal, o destino UCI é a saída e a notação da partida registra a entrada. O planejador examina a resposta pelas duas pontas enquanto o portal estiver ativo. Em Ultimato, avalia a posição após o dano, incluindo escudo e lance extra. A partida real conserva a última palavra sobre os efeitos de fim de turno.

O Stockfish continua sendo o motor original. A avaliação das continuações especiais tem horizonte limitado e não antecipa a escolha de cartas ainda na mão. Quando faltam peões para justificar as peças criadas pelo Conselho nas regras tradicionais, o planejador usa as opções legais e o material enquanto não puder enviar uma posição compatível.

## Verificação

```powershell
.\lab\run.ps1 -Name motor -Suite chess,engine,effects,danger,impact
```

Os testes verificam as regras comuns, as cartas, a compatibilidade UCI dos candidatos e as sugestões. O teste de engine abre o Stockfish real e cobre níveis de força, mate, cancelamento, bloqueio, segunda jogada, posições incompatíveis e ausência do executável.
