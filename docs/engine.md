# Stockfish no Chess Tower

O LÖVE inicia o Stockfish em outro processo. A comunicação usa UCI em uma thread própria, sem janela de console. O conector usa a API do Windows via LuaJIT. A distribuição mantém o executável original do Stockfish.

O jogo procura `tools/stockfish/stockfish.exe` e depois `stockfish.exe` na raiz do projeto ou ao lado do jogo empacotado. A variável de ambiente `STOCKFISH_PATH` tem precedência e deve apontar para o arquivo executável.

## Ciclo da partida

- Crie o conector com `local engine = require("src.engine").new()`.
- Chame `engine:position(board, nil, rules)` ao entrar em uma posição humana, inclusive na partida em rede. A análise contínua usa `go infinite` no xadrez comum.
- Para pedir um lance, passe o nível numérico ou `"max"` no lugar de `nil`.
- Consulte `engine:update(dt)` a cada quadro. O retorno contém um lance UCI apenas na vez do bot. O retorno especial `"pass"` só pode ocorrer se a segunda jogada for opcional.
- `engine.depth` mostra a profundidade alcançada. `engine.score` é uma estimativa em centipeões do ponto de vista do lado da vez, com sentinelas próximas de ±100000 para mate. Evite mostrar o valor ao jogador durante uma partida competitiva.
- `engine:stop()` interrompe buscas na pausa ou ao fim da partida. `engine:close()` libera o processo na saída. Sempre que uma posição é substituída, o conector descarta a resposta anterior antes da próxima busca.

O motor recebe a posição em FEN. A contagem de repetições e a decisão final de empate pertencem ao árbitro em Lua.

## Níveis

No início, o conector lê os limites de `UCI_Elo` anunciados pelo Stockfish. No Stockfish 19 local, o intervalo vai de 1320 a 3190. Dentro dele, o bot usa `UCI_LimitStrength`. Abaixo do piso, usa `Skill Level 0` e às vezes só considera dois candidatos legais sorteados. A frequência dessas distrações cresce quando o nível cai.

No máximo, a limitação de força fica desligada. O bot ainda tem um orçamento de 1,4 segundo por lance comum. Os números do jogo representam dificuldades aproximadas. A força real varia com hardware e tempo de reflexão. Consulte a [documentação de força do Stockfish](https://official-stockfish.github.io/docs/stockfish-wiki/Stockfish-FAQ.html).

## Regras opcionais

O adaptador `src/engine_turn.lua` converte as restrições em posições e listas `searchmoves`. As regras ficam inativas na campanha básica.

- `{frozen = {g8 = true}}` bloqueia a origem g8. Se pertencer ao adversário, cada candidato gera uma posição para analisar a resposta dele com o bloqueio.
- `{again = "g1"}` admite uma continuação com a mesma peça. Além da busca convencional, o adaptador avalia as posições intermediárias com o mesmo lado na vez. Quando já existe uma segunda jogada pendente, também avalia passar.

Com vários ramos, a análise humana repete rodadas de busca com orçamentos crescentes. As restrições valem para o turno afetado e a resposta imediata com bloqueio. Os lances posteriores seguem xadrez comum. Nenhuma carta é necessária para testar essa interface.

## Verificação

```powershell
.\tools\love-11.5-win64\lovec.exe . --test engine
```

O teste abre o Stockfish real. Exercita análise, níveis de força, mate, cancelamento, bloqueio, segunda jogada e ausência do executável.
