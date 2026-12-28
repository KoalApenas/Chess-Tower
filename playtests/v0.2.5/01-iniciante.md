# 01 — Primeira subida de quem já joga xadrez

Conheço xadrez e entrei sem consultar as regras de Chess Tower. Fiz minhas escolhas em uma sessão de laboratório sem janela e sem áudio. Vi capturas de referência do menu, da partida e da loja. Elas mostram situações diferentes das que joguei. Indico onde deleguei lances ao piloto automático. O relógio do laboratório é simulado, por isso não consigo avaliar a pressão do tempo real.

## Antes do primeiro lance

Na imagem do menu, meu olho foi direto ao botão dourado de novo jogo. Na partida identifiquei minha cor, a vez, o relógio e o último lance de imediato. O que eu não saberia explicar a outro jogador é o que preciso vencer. Vejo “Ante 1 / 4”, “Rapid 1/3”, três corações e uma barra com vários quadradinhos. Achei que seriam três partidas rápidas. Também fiquei na dúvida se “Gambitos” eram aberturas que eu desbloquearia jogando. Eu teria gostado de ler algo como “Vença para entrar na loja e comprar cartas” no espaço vazio dos gambitos.

## 1. Stockfish 100 · 10 minutos · 3 vidas · $4

Abri com 1.e4. Depois de ...f6, fui atrás da fraqueza em f7 com 2.Dh5+ g6 3.Dd5 g5. Até tentei voltar a h5, esquecendo que o peão em g5 estava no caminho. O tabuleiro permaneceu igual e perdi 3 segundos no laboratório. Corrigi para 4.Bc4. Joguei até 7.Dxh7, já com uma torre a mais. Deleguei o restante e veio 15.Df7#. Ganhei $5, fiquei com $9 e as três vidas.

Sem cartas, a partida inteira me pareceu xadrez normal. O adversário me deu tempo de errar e refazer o plano, bom para a estreia. O primeiro momento realmente novo veio na loja.

## Primeira loja

Devolução oferecia tempo e Porteiro dependia de rocar e de achar uma diagonal útil no turno seguinte. Nenhum me animou. O reroll custava o mesmo que a vitória inteira. Resolvi usar $4 em cada pacote pequeno e fiquei com $1.

- Entre tirar de um peão rival o avanço duplo e poder mover um peão meu como dama, escolhi Amante secreta na hora. Queria saber se “mova” também permitia capturar. Já estava calculando uma promoção antes de sair da loja.
- Entre Estilhaço e Ouro em dobro, fiquei com Estilhaço porque eu sabia como perder uma torre. Não sabia de onde viriam peças douradas, quanto ouro elas rendiam nem se 2 de dano bastavam para derrubar um cavalo. Faltou uma maneira de comparar os dois efeitos na hora da escolha.

## 2. Stockfish 300 · 5 minutos · 3 vidas · $1

O relógio caiu de 10 para 5 minutos. Aquela minha leitura de três rápidas já não fazia sentido. Usei Amante secreta no peão de a2. Escolhi a coluna da torre porque, se a torre preta pegasse meu peão em a7, eu podia recapturar. Deu ainda mais certo do que esperava.

| Lance | Brancas | Pretas |
| --- | --- | --- |
| 1 | a2 captura em a7, com a carta | ...c6 |
| 2 | axb8=D | ...Db6 |
| 3 | Txa8 | ...Dc5 |
| 4 | Dxc8# pelo piloto automático | |

Gostei muito de planejar uma armadilha na loja e poder testá-la já no primeiro lance. A captura como dama funcionou. O peão voltou a agir como peão, comeu o cavalo e virou dama. Foi a melhor descoberta até aqui. As pretas ignoraram a promoção e depois a torre. Eu experimentaria a mesma ideia contra um adversário mais forte antes de reduzir o poder da carta. Ganhei os mesmos $5 do primeiro mate e cheguei a $6, com três vidas.

A loja seguinte mostrou Desvio por $1 e Veneno dourado por $7. Eu queria experimentar Desvio. O laboratório encerrou ao listar o Correio Real, com erro em `tests/novato.lua:31` na seção `mail`. O resultado da partida já tinha sido registrado. Não dá para atribuir essa interrupção à interface do jogo.

## Retomada e sugestões

Após o ajuste do laboratório, repetir o arquivo de escolhas não reproduziu a subida. A segunda partida recomeçou com 1.Cc3 Cc6 e terminou em 16.De5#. Vi Troca de Tinta e Sentinela na loja, com Token da sorte no lugar do Correio Real. Encerrei ali. Não somei a repetição às partidas jogadas e não consegui verificar o Correio Real depois do ajuste.

Se eu pudesse mudar três coisas antes de voltar a jogar, seriam estas.

1. Mostrar no primeiro tabuleiro algo como “Partida 1 de 3 deste andar · 10 min · próxima 5 min”. Eu queria saber quanto tempo iria ter antes de recusar uma carta de relógio.
2. Na escolha de coringas, deixar consultar o significado de “dano” e “douradas” sem fechar o pacote. Uma indicação de quantas peças minhas aproveitariam Ouro em dobro também já me ajudaria.
3. Em Amante secreta, escrever “Neste lance, um peão seu pode se mover ou capturar como dama”. Deixaria a ideia da promoção por conta do jogador. Descobrir a combinação foi a melhor parte da subida.
