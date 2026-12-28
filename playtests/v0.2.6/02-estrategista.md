# Jogador 2 · Estrategista

Repeti as duas políticas de compra e o ensaio da [v0.2.5](../v0.2.5/02-estrategista.md) com o perfil automatizado `mestre`. Quis saber se ainda valia a pena guardar dinheiro quando uma boa carta de renda aparece cedo e se a dama preta tinha tempo de escapar do segundo Terremoto em c7.

As campanhas começam com $4 e três vidas. Na rota de reserva, tento preservar $20 até a nona loja e $10 na décima, com exceções para Desconto e cartas de renda. Na agressiva, posso gastar tudo. As brancas alternam `1.e4`, `1.d4`, `1.c4` e `1.Nf3` quando possível. Depois da abertura programada, o Stockfish joga no máximo pelas brancas e no nível da campanha pelas pretas. Cada ação de tabuleiro consome três segundos e cada gambito consome um. Os orçamentos de busca são divididos entre os ramos, com mínimo de 100 nós por ramo. Os níveis identificam as partidas e não medem Elo real.

## Diário · 600 nós por busca

### Reserva de caixa · 250271

Na primeira loja abri uma exceção à meta de $20 e paguei $4 por Torres de ouro. Fiquei com $5 e passei pela segunda loja sem comprar. No primeiro Bullet o peão de c7 tomou a torre em d8 com promoção e a nova dama comeu a outra em a8. Os $10 das duas capturas somados aos $11 de entrada já garantiram o teto de $5 de juros. Pude comprar Correio Real por $10 e sair da terceira loja com $22.

O Correio ficou sem uso imediato. Só consegui aproveitar a recompra na sétima loja, quando já tinha usado Veneno e Vírus. Repeti Vírus por $5 nas lojas sete e oito. Enquanto a reserva continuasse acima do teto de juros, valia mais marcar a dama adversária na abertura do que acumular dinheiro.

No Bullet contra 1800 perdi no tempo com $43 ao chegar à loja e três segundos no relógio rival. O dinheiro comprou Desconto e baixou Vírus para $3. Nas últimas duas lojas ainda recomprei Toque de Midas por $1 e Vírus por $3. O estoque de dinheiro garantiu as compras, mas teria sido melhor entrar naquele Bullet com uma carta de tempo.

### Compras agressivas · 250272

Reservei Ultimato na primeira loja. Os pacotes deixaram o caixa em $1, $2 e $0 nas três primeiras visitas. Só na quinta loja consegui pagar os $10 da reserva. Usei a carta nos dois cavalos e dei mate contra 1000 em 37 meios-lances. Passei a campanha inteira sem renda durante as partidas. Fundição ocupou um espaço desde a primeira loja e a política do perfil não faz fusões.

Minha melhor oportunidade desperdiçada foi contra 1400. Depois de `5.dxc5 Qxc5`, congelei a dama em c5 e joguei `6.Be3 e6 7.Bxc5`. Mesmo com a dama a mais, as brancas repetiram xeques até o empate. Na partida seguinte, outra queda de bandeira contra 1800. No último Bullet contra 2800, ativei Tempo extra aprimorado++ depois de 52 meios-lances. Desta vez o tempo do adversário acabou e ainda sobravam 239 segundos.

### Ensaio dirigido · 250273

Comecei o quarto ante com Correio Real, Gráfica Clandestina e Terremoto concedidos pelo perfil. Paguei $5 para recomprar Terremoto entre as duas partidas. Em ambas, ataquei c7 antes de mover. As pretas responderam com `1.e4 c5 2.Nf3 Qa5`, abrindo a diagonal d8–a5 e tirando a dama do alcance. Contra 1800 veio `3.Bc4 Nc6`, contra 2200 veio `3.Be2 d6`. As casas c6 e d6 ainda ficavam na área atingida. A cópia antes do quarto lance branco tirou oito pontos nos dois casos. Precisei de 51 e 57 meios-lances para dar mate.

## Diário · 4.000 nós por busca

### Reserva de caixa · 250271

Na quarta loja comprei Sorte, Cavalos de ouro e Fotografia. Deixei o caixa cair de $32 para $14. Recebi um dólar a menos de juros na partida seguinte, mas voltei a sair da loja com $20. No Rapid contra 1000, o garfo de `12.Nxd5` ameaçou a dama de e7 e o cavalo de f6. Fotografia pagou mesmo com a resposta imediata `12...Rxd5`. A receita das cartas chegou a $11.

Na sétima loja, troquei Casa Alugada por A Falange. Na oitava, Oferenda tomou o lugar de Casa Forte. Ao renovar a vitrine, deixei passar Reforço temporal, que daria um minuto extra. O perfil não atribui valor a esse coringa. Perdi o Bullet de 1800 por tempo, embora as cartas tenham rendido $21. Na loja seguinte enfim consegui Tempo extra aprimorado+. Acabei a campanha com ele na mão. Contra 2800, usei Veneno em d8 e a cópia da Gráfica em a8. Dei mate com 52 segundos de sobra, acima do limite de 45 segundos para usar a carta de tempo.

### Compras agressivas · 250272

Gastei $8 dos $9 da primeira loja em dois pacotes. Saí com Veneno e A Falange. A jogada que melhor justificou a compra veio no Rapid contra 500. Depois de `1.Nf3 d5 2.Nc3 Nf6 3.d4 c6 4.Bg5 Qa5`, a notação mostra `5.b3 Na6 6.Rxa5`. Com A Falange, o peão de a2 pôde ir para b3 sem captura e a torre de a1 ganhou a coluna aberta para tomar a dama. O registro só diz a casa de chegada do peão. Mostrar a origem nesses avanços diagonais facilitaria rever a partida.

A dama dourada pelo Toque de Midas rendeu $4 nessa partida. Comprei o Token de espaço por $10 e repeti Toque de Midas por $2. No Blitz seguinte, o retorno da carta foi zero.

Na oitava loja, gastei os $12 em Veneno e dois pacotes que trouxeram Livro Proibido e Cavaleira. No Bullet contra 1800, envenenei a dama de d8 e usei Vírus do Livro na torre de a8. Veio `1.e4 d5 2.exd5 Bg4 3.Qc3 Nf6 4.Qxc7#`. Cavaleira fez a diferença duas vezes. Primeiro a dama saltou de d1 para c3. Depois, em c7, deu xeque de cavalo ao rei em e8. Só essa campanha venceu o nono confronto. Sobraram 105 segundos.

### Ensaio dirigido · 250273

As pretas também jogaram `1...c5` e `2...Qa5` nas duas partidas. Com `3...Nc6`, o cavalo saiu da casa de origem e continuou no raio do segundo impacto. A cópia eliminou o cavalo de c6, o bispo de c8 e os peões de b7 e d7. A soma foi de oito pontos. Contra 1800, promovi em d8 antes do mate em 59 meios-lances. Contra 2200, a dama só voltou de a5 para d8 após `11.b4`. Dei mate em 39 meios-lances.

## Resultado e comparação

Concluí as quatro campanhas com vitória. Em 48 partidas naturais, foram 42 mates a favor, uma vitória no tempo, dois empates por repetição e três derrotas no tempo. Os quatro mates dos ensaios dirigidos completam 52 partidas e 2.678 meios-lances no total.

| Nós | Rota | Vitórias | Empates | Derrotas | Meios-lances | Juros | Renda em jogo | Saldo |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 600 | Reserva | 11 | 0 | 1 | 561 | $52 | $73 | $46 |
| 600 | Agressiva | 10 | 1 | 1 | 758 | $2 | $0 | $6 |
| 600 | Dirigida | 2 | 0 | 0 | 108 | $2 | $0 | $10 |
| 4.000 | Reserva | 10 | 1 | 1 | 577 | $51 | $97 | $53 |
| 4.000 | Agressiva | 12 | 0 | 0 | 576 | $9 | $22 | $23 |
| 4.000 | Dirigida | 2 | 0 | 0 | 98 | $2 | $0 | $10 |

**Terremoto.** Na v0.2.5, as quatro cópias em c7 pegaram a dama em d8 e retiraram 17 ou 18 pontos antes do terceiro lance branco. Agora as quatro retiraram oito pontos antes do quarto lance. A defesa funcionou, embora o atacante ainda tenha vencido todas. A soma dos meios-lances nos quatro ensaios subiu de 120 para 206. O roteiro já espera o quarto turno. Ele mostra o que acontece quando a cópia é usada, sem verificar uma tentativa antecipada. A próxima comparação que me interessa é enfrentar um atacante que muda o centro do segundo impacto após ver a fuga da dama.

**Caixa.** Na v0.2.5, a política agressiva gerou $135 e $96 durante as partidas com 600 e 4.000 nós. Agora foram $0 e $22. Nenhuma das duas campanhas agressivas conseguiu Oferenda ou Correio Real. A rota de reserva manteve os juros próximos dos anteriores, de $47 e $50 para $52 e $51. As seis vendas foram de coringas adquiridos em lojas anteriores. O teto novo de revenda imediata não explica a diferença observada. Houve variação de ofertas e lances mesmo repetindo as sementes.

**Relógio.** As três derrotas ocorreram contra 1800, após 78 meios-lances, com 0 e 3 segundos nos relógios. O débito fixo faz as brancas esgotarem o tempo primeiro em partidas longas sem bônus. Eu testaria priorizar Reforço temporal antes do Bullet e conservar uma carta de tempo para os dois últimos Bullets, antes de sugerir mudanças no relógio do jogo.

As duas execuções do laboratório privado terminaram com `LAB OK`, sem janela ou áudio. Em `perito026`, 4.307 segundos simulados levaram 43,087 segundos reais (99,96×). Em `perito4k026`, 3.771 segundos simulados levaram 229,100 segundos reais (16,46×). O agendamento mira 100×, mas o trabalho de busca e planejamento também consome tempo real. O perfil automatizado só valoriza parte das cartas e não testa a apresentação visual das mudanças.
