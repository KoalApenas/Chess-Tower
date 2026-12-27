# Chess Tower v0.2.2 · Relatório de balanceamento

O maior desequilíbrio da v0.2.1 foi a renda acumulada durante a partida. No duelo, um dos jogadores ganhou $191 em cartas em um empate. Ao mesmo tempo, o outro abriu 19 pacotes sem encontrar uma lendária. A atualização limita os ganhos repetitivos, dá uma saída para sequências longas de azar e permite guardar uma carta cara.

## Cinco jogadores na v0.2.1

Cada agente definiu suas próprias decisões de compra e de jogo. Três enfrentaram o Stockfish 19. Os dois últimos disputaram a mesma campanha entre si, alternando cores em um servidor TCP local. Eles analisaram as seis primeiras partidas e ajustaram a estratégia antes de continuar dos mesmos inventários.

Foram 48 partidas distintas, com 60 participações. Os scripts de teste repuseram as vidas entre partidas. A coluna de eliminação indica onde a terceira derrota teria encerrado a campanha com as regras normais. Os resultados seguintes medem as etapas finais mesmo para quem teria sido eliminado. O jogo continua com três vidas.

| Jogador | Ante 1 | Ante 2 | Ante 3 | Ante 4 | V / E / D | 3ª derrota | Saldo final |
| --- | --- | --- | --- | --- | --- | --- | ---: |
| Ataque iniciante | VVV | DEE | DDD | DDD | 3 / 2 / 7 | 8ª | $86 |
| Economia | VVV | VVD | VVD | DVD | 8 / 0 / 4 | 10ª | $439 |
| Técnico | VVV | VVV | VVV | VVV | 12 / 0 / 0 | Nenhuma | $45 |
| Duelo A | VDV | VVV | DDV | EDE | 6 / 2 / 4 | 8ª | $321 |
| Duelo B | DVD | DDD | VVD | EVE | 4 / 2 / 6 | 4ª | $154 |

### Cartas que apareceram

Cada linha conta as cartas vistas pelo jogador, inclusive avulsas de rerolls e escolhas recusadas nos pacotes. Os valores separam raras e lendárias. Os jogadores compraram quantidades diferentes de pacotes e usaram tokens distintos.

| Jogador | Avulsas | Raras | Lendárias | Opções nos pacotes | Raras | Lendárias |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ataque iniciante | 23 | 1 | 1 | 50 | 5 | 1 |
| Economia | 61 | 6 | 2 | 42 | 7 | 1 |
| Técnico | 74 | 4 | 1 | 48 | 7 | 3 |
| Duelo A | 62 | 4 | 1 | 36 | 3 | 1 |
| Duelo B | 136 | 7 | 1 | 46 | 9 | 0 |

### Conclusões individuais

- **Ataque iniciante.** Venceu o primeiro ante e perdeu as seis últimas partidas. Cavalo tunado apareceu cedo e exigiu técnica para aproveitar a segunda jogada. A primeira vitrine tinha Cavaleira por $10, acima dos $9 disponíveis mesmo após mate. Pediu reserva e menos cartas de cura contra o bot.
- **Economia.** As cartas renderam $505, contra $106 de pagamentos das partidas. Check valioso rendeu $50 só na oitava. As três lendárias vistas vieram depois da eliminação virtual. Pediu um teto de renda e um motivo para gastar $5 em Yin, cujo efeito era idêntico ao do Gambito do peão de $2.
- **Técnico.** Ganhou as 12 partidas. Após a compra de Turno adicional, as quatro últimas terminaram em 34, 22, 19 e 22 meios-lances. Em um teste separado, Oferenda, Sacrifício necessário e Peças valiosas pagaram $27 pela perda de um peão. Pediu uma restrição ao lance extra e as chances de raridade no pacote.
- **Duelo A.** Venceu três seguidas com Imperador, mas terminou as nove partidas com a carta em 4 vitórias, 2 empates e 3 derrotas. Em um empate por repetição, 14 xeques renderam $70. Recomendou limitar o prêmio por xeque e manter o Antídoto na rede, onde conseguiu usá-lo contra o rival.
- **Duelo B.** Tinha $135 após cinco derrotas em seis partidas. Ganhou $599 em cartas e gastou $419 em 57 rerolls ao longo da campanha. Encontrou uma lendária avulsa e nenhuma nas 46 opções de 19 pacotes. Pediu garantia e reserva de oferta.

## Mudanças aplicadas

| Carta ou sistema | Regra da v0.2.2 |
| --- | --- |
| Check valioso | $3 por cada um dos três primeiros xeques. A sequência de 14 xeques agora rende $9. |
| Oferenda e Sacrifício necessário | Só o maior prêmio é pago, com limite de $6 por peça e $12 por partida entre os dois. A mesma troca de peões passou de $27 para $6. O pagamento continua separado das capturas do adversário. |
| Rainha de ouro | $5 por dama capturada. O valor material da dama e o pagamento de Toque de Midas permanecem $9 antes de modificadores. |
| Yin | O salto em L rende $3 por captura, inclusive na segunda jogada. |
| Turno adicional | Permite mover um peão após mover outra peça que não seja peão. Peão tunado continua permitindo repetir o mesmo peão. |
| Pandemia | Infecta rivais vulneráveis em uma área de 3 × 3, indicada antes da confirmação. Antes podia infectar 15 peças na abertura. Na repetição intermediária, o jogador técnico conseguiu mate em sete meios-lances com a versão de alcance global. |
| Reserva | Uma avulsa permanece na mesma vaga entre rerolls e visitas, até compra, liberação ou substituição da reserva. |
| Pacotes | Após nove pacotes consecutivos sem lendária, o décimo revela pelo menos uma. A descrição mostra as chances com os tokens atuais e a distância até a garantia. |
| Loja offline | As quatro defesas contra vírus e veneno saíram dos sorteios contra o Stockfish. Permanecem disponíveis na rede e no modo teste. |
| Bot abaixo de 1320 | Quando o bot simula uma distração, sorteia os lances iniciais do próprio lado. Uma carta que divide a análise em várias posições não restringe indevidamente as respostas do jogador. |

### Verificação dos sorteios

Simulamos 10 mil sequências de 11 visitas para cada cenário, antes e depois da mudança. Cada visita teve duas avulsas. A simulação usa a loja real, sem tokens ou rerolls, com saldo suficiente para abrir os pacotes e pular as escolhas. Com um pacote por visita, as famílias se alternam. Os percentuais mostram campanhas completas **sem nenhuma lendária** em nenhuma origem.

| Pacotes abertos por visita | v0.2.1 | v0.2.2 |
| --- | ---: | ---: |
| Nenhum | 79,94% | 79,94% |
| Um | 25,69% | 0% |
| Dois | 7,97% | 0% |

Em 10 mil sequências com um pacote por visita, só 22 terminaram sem rara nem lendária na versão anterior. Por isso, mantivemos as chances básicas de raras e lendárias. A garantia só interfere no último sorteio do décimo pacote se as opções anteriores ainda não incluírem uma lendária. Quem abre menos de dez pacotes pode terminar a campanha sem ver nenhuma.

## Repetição com as regras novas

Repetimos as 48 partidas com as estratégias dos cinco agentes. Na nova versão, Pandemia passou a receber uma casa de destino. As estratégias automáticas não usaram a nova reserva. O teste de interface exercitou reservar, liberar e comprar.

| Jogador | V / E / D na repetição | Renda de cartas anterior | Renda de cartas nova | Saldo final novo |
| --- | --- | ---: | ---: | ---: |
| Ataque iniciante | 6 / 2 / 4 | $96 | $193 | $186 |
| Economia | 8 / 0 / 4 | $505 | $203 | $157 |
| Técnico | 12 / 0 / 0 | $150 | $55 | $34 |
| Duelo A | 4 / 0 / 8 | $411 | $76 | $25 |
| Duelo B | 8 / 0 / 4 | $599 | $164 | $46 |

A renda de cartas dos dois duelistas caiu de $1.010 para $240 somados. A estratégia iniciante ainda terminou com $186, usando vários coringas de captura e nenhum reroll. A economia continua favorecendo quem soma recompensas por muitas capturas em partidas longas.

### Como interpretar a dificuldade

O iniciante privilegiou capturas e xeques, com erros intencionais em parte das decisões. O econômico usou uma heurística tática e priorizou juros. O técnico usou um segundo Stockfish no máximo com 24 ms por análise. Os adversários offline usaram os níveis de campanha, com buscas aceleradas de 120, 55 e 60 ms, respectivamente. O duelo usou dois clientes locais, dois segundos por lance e meio segundo por carta no relógio simulado.

As decisões automáticas, o tempo de CPU, os sorteios e as posições mudam entre execuções. Uma campanha por estratégia em cada versão não permite estimar a taxa de vitória de pessoas nem calibrar Elo. Por isso, mantivemos os 12 níveis e os relógios originais. Os resultados mais confiáveis são as regras reproduzíveis de pagamento, a disponibilidade de cartas e os testes de movimentação.
