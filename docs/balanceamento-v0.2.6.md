# Mudanças da versão 0.2.6

## Chess Tower v0.2.6 · Tempo de resposta

Baixe **Chess-Tower-v0.2.6-win64.zip**, extraia a pasta completa e abra **Chess Tower.exe**. LÖVE 11.5 e Stockfish 19 estão incluídos. Para jogar online, atualize os dois clientes e o servidor para a v0.2.6.

### Combate e Stockfish

- Uma exclamação destaca peças que podem cair com outro Terremoto na região atingida. Passe o mouse para consultar o risco e a vida.
- O bot avalia as rotas de fuga, o perigo de captura no destino e a possibilidade de abrir uma saída para o próximo lance. Usa apenas informação pública. A análise do jogador mantém a avaliação do Stockfish.
- A cópia de Terremoto gerada pela Gráfica Clandestina espera três rodadas para repetir o dano na mesma peça. O Terremoto comum continua com duas. A proteção acompanha a peça mesmo quando ela se move. Casas sobrepostas ainda podem conter alvos válidos.
- Terremoto e Martelada usados juntos no mesmo turno deixam pelo menos 1 de vida, em qualquer ordem. Se a Martelada seria bloqueada, a carta fica na mão. O alvo volta a ser válido no turno seguinte. Outras fontes de dano conservam suas regras.
- As prévias de alvo, a seleção por clique e o arraste distinguem a cópia da carta comum.

### Loja e campanha

- O total de revenda imediata das cartas de cada pacote fica limitado ao preço pago pelo pacote, incluindo descontos. Nos pacotes grandes as duas escolhas dividem o mesmo saldo. Cada pacote tem seu próprio limite.
- O limite acompanha as cartas ao trocar de posição, vender em outra ordem, reabrir um pacote salvo ou retomar a loja. Depois da partida volta a valer a revenda individual.
- A loja mostra a revenda de cada opção, o saldo compartilhado, o valor após uma partida e o reembolso oferecido pelo Enxadrista de Café ao pular. Uma carta com saldo esgotado pode ser descartada por $0.
- Correio Real e a evolução mostram os gambitos elegíveis e os preços antes da compra, com os descontos aplicáveis.
- Torres de ouro informa quantos alvos existem e avisa sobre a perda das torres com EvilRookMan. As dicas esclarecem vida, dano, peças douradas e as capturas de Amante secreta.
- A loja indica o ritmo e a duração da próxima partida. O resultado explica o empate quando o tempo acaba e o outro jogador não tem material para dar mate.
- Textos e dicas em português e inglês, com ajustes de posicionamento e de legibilidade em telas pequenas.

### Compatibilidade e testes

- O protocolo de rede passou de 6 para 7 para que os dois clientes e o árbitro apliquem as mesmas regras. Servidores antigos precisam ser atualizados.
- As campanhas antigas continuam legíveis. Cartas já escolhidas antes da atualização preservam a revenda anterior quando o save não registra o pacote de origem.
- Preços de tokens, pesos de evolução, juros, preços do Correio Real, raridades e relógios permanecem os mesmos.
- O repositório inclui testes de combate, loja, saves, rede e interface, além de um laboratório privado para Windows com áudio desligado, captura de tela isolada e relógio de simulação a 100×. O laboratório fica fora do ZIP jogável.

### Validação antes da publicação

- 300 partidas em cinco configurações de combate, 30 pares com cores invertidas por configuração. Na combinação de Terremoto, Gráfica e Martelada, a perda mediana por cartas até o terceiro turno do atacante passou de 18 para 9 pontos. Até o quarto turno ainda chegou a 14.
- 72.000 aberturas de pacotes. A revenda imediata de todas as escolhas gerou lucro em 10.999 controles e em nenhum caso com o novo teto.
- 132 cartas e 16 tokens cobertos. A regressão de campanha completou 109 partidas, 6.173 ações e 681 retomadas. Também foram testados o motor, a interface e dois clientes com árbitro TCP nas duas cores.

![Aviso público após um Terremoto](risco-v0.2.6.png)

![Valores das escolhas com teto compartilhado](pacote-v0.2.6.png)

## Como escolhemos os ajustes

As cinco séries usaram os mesmos seis cenários e cinco sementes por cor. O teste compara uma repetição no mesmo centro. O atacante é instruído a tentar a segunda onda no primeiro turno permitido e a usar Martelada contra a dama, se disponível. As duas cores consultam Stockfish com busca limitada. Medimos perdas de material causadas pelas cartas separadamente das capturas de xadrez. As posições dirigidas deixam o atacante em vantagem. As vitórias dessas séries não estimam a chance de vitória de jogadores humanos.

| Série | Só Terremoto e cópia em c7/c2 até o 3º turno | Com Martelada até o 3º | Com Martelada até o 4º |
|---|---:|---:|---:|
| Controle | 17 | 18 | 18 |
| Defesa informada | 8 | 15 | 15 |
| Defesa e espera maior da cópia | 0 | 9 | 14 |
| Defesa e proteção contra Martelada | 8 | 14,5 | 14,5 |
| v0.2.6 | 0 | 9 | 14 |

Com a defesa informada, o bot pode tirar a dama do alcance do segundo impacto. A Martelada ainda podia eliminá-la antes da primeira resposta. Protegê-la por um turno resolveu esse caso, mas o segundo impacto ainda era forte no terceiro turno. A combinação dos ajustes garante a oportunidade de uma resposta e atinge a meta de até nove pontos nesse turno. O valor de 14 na rodada seguinte merece acompanhamento. Nos dez testes de meio-jogo da configuração final, o atacante venceu oito e o dano mediano até o quarto turno foi de 2,5 pontos.

Na loja, o pacote pequeno de coringas com Sorte II custava $4 e rendia em média $5,28 ao revender a carta mais valiosa imediatamente. Agora rende $3,57. O reembolso do Enxadrista de Café foi mais vantajoso que vender em 1.408 de 2.000 pacotes pequenos de gambitos. Nos pequenos de coringas, empatou em 560 casos e rendeu menos em 1.440.

Em 1.000 pares de simulações com a mesma renda e 11.000 lojas idênticas, manter reserva resultou em média em $52 de juros e 16,88 pacotes, contra $28,58 e 17,93 pacotes sem reserva. A comparação não inclui o efeito das cartas compradas. Cobrar $1 a mais a partir da terceira recompra consecutiva reduziu as compras nessa faixa de 1.747 para 1.737. Mantivemos os preços.

Os [registros da comparação](https://github.com/KoalApenas/Chess-Tower/tree/v0.2.6/playtests/v0.2.6) incluem os dados de combate, pacotes e ofertas.
