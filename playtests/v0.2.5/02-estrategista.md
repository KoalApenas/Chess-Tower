# Jogador 2 · Estrategista

Quis descobrir se dava para financiar o meio da torre com juros, quanto custava correr atrás de combos cedo e se uma loja com Correio Real sustentava o mesmo ataque em partidas seguidas.

Joguei de brancas por meio de uma política automatizada, com dois processos do Stockfish. Nas campanhas alternei 1.e4, 1.d4, 1.c4 e 1.Cf3 quando legais. Para as decisões seguintes usei o nível máximo nas brancas e os níveis da campanha nas pretas. Debitei 3 segundos por ação de tabuleiro e 1 por gambito. Os níveis indicam a configuração dos adversários. Esta amostra não mede força Elo real.

As duas campanhas começam no primeiro Rapid com $4, três vidas e inventário vazio. O perfil escolhe entre as cartas que sabe usar, o que aumenta a frequência de pacotes pulados. As sementes controlam os sorteios do jogo. O Stockfish pode escolher outros lances quando roda de novo.

## Exploração inicial · 4.000 nós por busca

Com 4.000 nós divididos entre os ramos e mínimo de 100 por ramo, a exploração levou 70,678 segundos para simular 3.558 segundos. A velocidade medida foi de 50,34×. Repeti os percursos com uma busca menor para chegar mais perto de 100×. As anotações abaixo são da exploração inicial.

### Rodada 1 · Juros, semente 250271

Tentei deixar $20 no caixa até a nona loja para receber o teto de $5 de juros. Abri exceções para geradores de renda e Desconto.

- Passei pelas duas primeiras lojas sem comprar. Entrei no primeiro Bullet com $16, ganhei $4 de juros e saí com $26. A primeira compra foi um pacote médio de coringas por $6. Escolhi Sucessão.
- Na quarta loja paguei $4 por Fotografia e $4 pelo pacote que trouxe Casa Alugada. Os dois coringas renderam $6 na quinta partida e outros $6 na sexta. Contra 750, o cavalo deu o garfo em c7 com xeque e tomou a torre de a8 logo depois. O par já tinha pago os $8 investidos.
- O décimo pacote seguido sem uma lendária anterior trouxe Livro Proibido. Na oitava loja custou $2 com a Caderneta. No Bullet contra 1800 escolhi Vírus e marquei a dama de d8 antes de 1.e4. Dei mate em 53 meios-lances, com 37 segundos no relógio.
- Terminei com 12 mates em 636 meios-lances, $50 de juros, $33 de ganhos durante as partidas e saldo de $23.

### Rodada 2 · Compras agressivas, semente 250272

- Gastei $7 dos primeiros $9 em Oferenda. Ela pagou $6 na segunda partida e $10 na terceira. Comprei Sorte e Sorte II em visitas consecutivas. Nos dois pacotes pequenos de gambitos logo após a evolução saíram Ultimato e Pandemia. É uma sequência favorável demais para estimar probabilidades.
- Usei Pandemia em c7 antes de abrir contra 750. O mate veio em cinco lances das brancas, com a sequência registrada pelo jogo em notação inglesa `1.e4 Nc6 2.d4 e6 3.d5 a6 4.dxe6 h6 5.Qd7#`.
- Saí da sétima loja zerado. Na oitava paguei $1 por Toque de Midas graças a Linha de Frente. Dourei a dama em d1 e, somando os ganhos com Oferenda, recebi $27 durante o Bullet contra 1800. Com $39 na loja seguinte, comprei Desconto por $8 e dois pacotes por $1 cada.
- Terminei com 12 mates em 492 meios-lances, $26 de juros, $96 de ganhos durante as partidas e saldo de $53. Nesta corrida, a renda das cartas compensou os $24 a menos em juros. As ofertas e os adversários jogaram de formas diferentes, por isso não dá para atribuir a vantagem só à política de compras.

### Rodada 3 · Ensaio dirigido, semente 250273

Comecei no Rapid do quarto ante com Correio Real, Gráfica Clandestina e um Terremoto marcado como pago. Concedi esses três itens sem descontar o custo inicial de $35. A recompra entre partidas saiu do caixa normal.

Nos dois jogos apliquei Terremoto em c7 antes de 1.e4. Guardei a cópia grátis até o terceiro turno das brancas para respeitar o intervalo de duas rodadas. Depois de `1.e4 e5 2.Nf3 d5`, o segundo impacto derrubou o material preto de 39 para 22. Dei mate em 29 meios-lances contra 1800. Recompra por $5 e, contra 2200, veio `1.e4 e5 2.Nf3 Nf6`. O segundo impacto deixou as pretas com 21 pontos. Mate em 25 meios-lances. A dama, o bispo de c8 e o cavalo de b8 caíram juntos nas duas partidas.

## Repetição com 600 nós por busca

O perfil salvo usa 600 nós divididos pelos ramos, mantendo o mínimo de 100 por ramo. As mesmas sementes produziram outras partidas e ofertas. O laboratório confirmou a conclusão com janela, áudio e som desativados. Foram 3.918 segundos simulados em 75,480 segundos de parede, ou 51,91×. A espera do simulador mira 100×, mas não consegue recuperar o tempo gasto quando a busca e o processamento excedem o intervalo disponível.

| Percurso | Resultado das brancas | Meios-lances | Juros | Ganhos durante o jogo | Caixa final |
| --- | --- | ---: | ---: | ---: | ---: |
| Juros | 12 mates | 590 | $47 | $31 | $22 |
| Compras agressivas | 11 mates e 1 vitória no tempo | 642 | $37 | $135 | $50 |
| Ensaio dirigido | 2 mates | 66 | $2 | $0 | $10 |

Na rota de juros, recomprei Veneno seis vezes pelo Correio Real, cinco por $2 e uma por $1. Na agressiva, o Correio permitiu duas recompras de Toque de Midas por $1 cada. A nona partida foi a única decidida no relógio. Usei Tempo extra aprimorado+ com 50 meios-lances e terminei com 116 segundos quando o relógio rival zerou. No ensaio dirigido, a cópia em c7 retirou 17 pontos em cada partida, mesmo depois de o adversário desenvolver o cavalo de b8 para c6, ainda dentro da área atingida.

## O que eu testaria a seguir

Nas quatro partidas dirigidas, a dama ficou em d8 até cair no terceiro turno branco. Uma prévia da área ameaçada e uma resposta defensiva do bot ajudariam a medir o impacto contra quem entende o risco. Se a perda continuar alta, testaria uma rodada adicional de proteção contra a cópia. Na loja, acompanharia em separado o preço das recompras sob desconto. Um efeito forte de $1 repetível concorre com quase qualquer outra compra. Só duas campanhas por estratégia, todas com o motor no máximo nas brancas e sem cartas do adversário, são insuficientes para estimar o desempenho de jogadores humanos.
