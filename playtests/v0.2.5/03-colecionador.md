# 03 · Colecionador

## Antes da primeira loja

Quero descobrir se dá tempo de montar uma combinação antes de perder as três vidas. Sei que os coringas ficam comigo, que os gambitos acabam e que o token muda na virada do ante. No tabuleiro sei abrir o centro e tentar um ataque rápido em f7. Meu ponto fraco é pegar a peça cara sem calcular a resposta.

Vou comparar duas decisões com o mesmo saldo inicial de $4. Em uma campanha vou abrir pacotes cedo, procurando renda e poderes que funcionem em toda partida. Na outra, vou guardar dinheiro para a medalha da vitrine. Se já estiver na última visita do ante e o saldo ainda for insuficiente, vou gastar em cartas.

## Primeiras duas campanhas · semente base 73500

**Pacotes.** Empate por afogamento, $7 em caixa. Abri um pacote de $4. Vieram RookMan e Espelho Quebrado. Pulei porque não confiava em capturar uma torre e não queria depender de trocar damas. Foi caro demais. Fiquei com $3 e perdi o primeiro dólar de juros do Blitz. No ante seguinte reservei Oferenda por $7 e nunca mais tive o valor. Perdi as três partidas desse ante por mate.

**Poupança.** Cheguei ao primeiro Bullet com $11. Comprei o Token do reroll por $10 e fiquei com $1. Mesmo com o desconto, a renovação custava $3. No segundo ante repeti o erro de me comprometer com a medalha. Com uma vida e $10, escolhi Ampulheta da Vitrine e deixei Oferenda reservada. Meu relógio zerou após 78 meios-lances, ainda com 42 s nas pretas. Acabou a campanha antes que a reserva ficasse mais barata.

As duas terminaram com três empates e três derrotas. A mesma semente base não garantiu adversários nem vitrines idênticos. A primeira partida durou 57 meios-lances no percurso dos pacotes e 104 no da poupança.

## Segunda rodada · semente base 73600

**Pacotes.** Abri um pacote médio de coringas por $6. Entre Porteiro, Casa Forte, Torres de ouro e Caderneta, escolhi Torres de ouro. No Blitz fiquei com $1 no bolso. Vieram 5.Qxh8 e 10.Bxa8, $5 por torre, e terminei com duas promoções, 63.g8=Q e 65.h8=Q#. Com a recompensa e os juros saí com $18. Foi a parte mais divertida da escalada. O dinheiro já entrava mesmo enquanto eu trocava a dama.

Nas quatro partidas seguintes à compra, Torres de ouro rendeu $10, $10, $5 e $5. Antes do segundo Bullet abri outro pacote médio e peguei EvilRookMan em vez de Oferenda. Ótimo começar sem as duas torres adversárias, mas também fiquei sem os dois alvos que sustentavam minhas compras. Mantive Torres de ouro ocupando a quinta vaga. Nas três partidas restantes, nenhuma renda durante a partida. Empatei pelo relógio e levei dois mates.

Uma torre ainda pode surgir por promoção. Eu gostaria que a loja destacasse essa interação quando as duas cartas aparecem juntas. Algo como “As torres iniciais saem antes da primeira captura” já me faria pensar em vender o coringa antigo.

**Poupança.** Sobrevivi a cinco empates seguidos. Paguei $10 por Correio Real e cheguei à terceira medalha sem ter usado um único gambito para recomprar. O desconto foi mais fácil de perceber. O pacote pequeno caiu de $4 para $2 e a Ampulheta de $10 para $5. Economizei $7 nessas compras depois de pagar $10 pelo desconto. Levei mate antes da próxima loja.

## Balanço

| Semente base | Prioridade | Vitórias | Empates | Derrotas | Última fase | Saldo final |
| --- | --- | ---: | ---: | ---: | --- | ---: |
| 73500 | Pacotes | 0 | 3 | 3 | Bullet 2 | $4 |
| 73500 | Poupança | 0 | 3 | 3 | Bullet 2 | $3 |
| 73600 | Pacotes | 1 | 4 | 3 | Blitz 3 | $4 |
| 73600 | Poupança | 0 | 5 | 3 | Blitz 3 | $3 |

Foram 28 partidas, 3.374 meios-lances e 6 compras de tokens. Das 12 derrotas, 7 vieram por mate e 5 pelo relógio. Quatro dos 15 empates vieram com o relógio zerado. O rival já não tinha material para dar mate.

Pulei 9 dos 14 pacotes abertos. Minha lista de preferências era estreita, e deixei de pegar cartas para revender. Valeria mostrar o valor de revenda na escolha e comparar com a opção de pular. Também testaria mostrar o último gambito elegível junto de Correio Real antes da compra, inclusive quando ainda não há nenhum. Com essas escolhas não cheguei a usar gambitos ou comprar evoluções. A amostra diz pouco sobre a força deles.

### Como joguei

O perfil automatizado em `lab/profiles/colecao.lua` jogou quatro campanhas offline desde o início, sem reposição de vidas, dinheiro ou cartas. Cada partida usou a semente base somada ao número da fase. Só as pretas consultaram Stockfish, com orçamento de 350 nós dividido entre os ramos de busca. As brancas priorizaram capturas, promoção e aproximação ao rei, com bônus para a abertura conhecida e para algumas cartas. Cada decisão das brancas consumiu 3 s e cada resposta das pretas, 2 s. O laboratório registrou 8.464 s simulados em 84,647 s reais, ou 99,99×. As partidas variam entre execuções.
