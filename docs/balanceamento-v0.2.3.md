# Chess Tower v0.2.3 · Balanceamento das 69 cartas

**Todos os 34 coringas e os 35 gambitos foram usados e testados.** O [catálogo ilustrado](cartas-v0.2.3.md) liga cada efeito a um perfil que o ativou durante uma partida completa. Olho de Águia ficou de fora. Os códigos C e G identificam as cartas nos registros.

## O que mudou depois das partidas

| Carta | Observação | Decisão |
| --- | --- | --- |
| Relíquia | No Blitz do terceiro ante, um peão que tomou um bispo em e5 copiou a diagonal até h8, capturou a torre e virou dama com mate no oitavo lance. | O movimento emprestado não promove nem leva o peão às fileiras extremas. O avanço ou a captura normal de peão continua permitindo promoção. |
| Coroa de Papel | As duas primeiras transformações da campanha técnica deram xeque. Uma levou a mate já no lance seguinte. | A transformação continua custando uma torre e o turno. Não pode dar xeque imediato. Sem alvo válido, o gambito permanece na mão. |
| Isca | Na primeira série de Ataque e duelos, a carta pagou uma vez em 10 usos. Era fácil adiar a captura. | A janela passou de um para dois turnos rivais. O prêmio continua em 35 s. Na repetição, pagou quatro vezes em 10 usos. |
| Enxadrista de Café | Pular um pacote de $1 descontado consumia o benefício e devolvia $0. | A visita só gasta o benefício quando há pelo menos $1 a devolver. O teste compra pacotes de $1 e $2 na mesma loja e confirma $1 de volta no segundo. |

As duas séries de Isca tiveram posições e decisões diferentes. A comparação indica que o ajuste merece ser mantido em teste. Não permite isolar o efeito da duração sobre a taxa de vitória.

## Regras pedidas e interpretações

- **Fianqueto** concede 30 s por bispo original, uma vez por bispo. Isso permite 60 s na partida. **Revezamento** dá 40 s uma vez. **Sangue Frio** dá 8 s por gambito na primeira queda para 10 s ou menos, até 40 s.
- **Coragem** cura 1 ponto de cada aliado adjacente ao rei a cada captura feita pelo rei. Não dá tempo. **Tira-Teima** vale durante a partida inteira. **Fotografia** paga $5 pelo primeiro garfo válido.
- **Linha de Frente** exige dois peões aliados lado a lado fora da fileira inicial. Dá $2 de desconto por item na visita seguinte até o primeiro reroll. **Caderneta** dá um carimbo na primeira compra de cada visita. O terceiro carimbo dá $2 de desconto nas compras seguintes dessa visita, mesmo após rerolls. Os descontos se somam após o token e respeitam o piso de $1.
- **Espelho Quebrado** reconhece capturas das duas damas originais em turnos consecutivos. Na próxima loja, permite trocar uma carta paga do inventário por outra aleatória da mesma família e raridade. A troca preserva o preço original de revenda.
- **Sucessão** permite manter o peão ou escolher dama, torre, bispo ou cavalo. A promoção antecipada exige a perda da dama original. A primeira chegada elegível é à sexta fileira para as brancas ou à terceira para as pretas.
- **Ponte Levadiça** alcança até cinco casas. O rei precisa sair, passar e chegar em segurança. A troca perde o direito de roque.

## Método

Cinco jogadores automatizados adotaram estratégias próprias. Três jogaram contra o Stockfish 19 e dois se enfrentaram por TCP em localhost, alternando cores. Na primeira disputa em rede, os dois analisaram as seis primeiras partidas e ajustaram as decisões antes de continuar dos mesmos inventários. Cada campanha passa pelos quatro antes com Rapid, Blitz e Bullet, nos 12 níveis de 100 a 2800 do jogo.

Apenas os roteiros de teste repõem vidas entre etapas e emprestam cartas para formar combinações, com até cinco gambitos e cinco coringas por lado. Compras, trocas, efeitos e resultados passam pelo jogo. O produto mantém três vidas. O relógio foi simulado. Ataque e Economia limitaram a busca a cerca de 55 ms por decisão. No Técnico, um segundo Stockfish em força máxima assistiu o jogador, com orçamento de 22 ms contra 40 ms do bot, dividido pelos ramos de análise. O multiplayer usou decisões locais e dois clientes reais, sem depender de servidor externo.

As vitórias medem essas estratégias com cartas selecionadas. Elas não estimam Elo humano, a dificuldade de comprar cada combinação em uma campanha comum ou a taxa de vitória de uma carta isolada.

## Série de cobertura

| Perfil | Ante 1 | Ante 2 | Ante 3 | Ante 4 | V / E / D | 3ª derrota | Saldo final |
| --- | --- | --- | --- | --- | --- | --- | ---: |
| Ataque | VEE | EDD | EDD | DDD | 1 / 4 / 7 | 8ª | $3 |
| Economia | VVV | VDD | VDD | DDD | 5 / 0 / 7 | 8ª | $40 |
| Técnico | VVV | VVV | VVV | VVV | 12 / 0 / 0 | Nenhuma | $21 |
| Duelo A | DDV | DVD | DDV | EVD | 4 / 1 / 7 | 4ª | $80 |
| Duelo B | VVD | VDV | VVD | EDV | 7 / 1 / 4 | 9ª | $14 |

A terceira derrota indica em qual partida a campanha normal teria terminado. Duelo A e B compartilham as mesmas 12 partidas.

### Combinações observadas

- **Ataque** usou Fianqueto nos dois lados e Revezamento para somar 100 s. O rei ativou Coragem em várias capturas. Raio X revelou cravadas que Martelo e Alfinete puderam explorar. Moeda de Prata acertou as cinco apostas dessa campanha esperando uma captura disponível.
- **Economia** usou Gêmeos para alinhar dois peões já na abertura. Linha de Frente economizou $18, Caderneta $4 e Sem Pressa $4. O saldo fechou em $40 com $4 iniciais, $21 de efeitos, $68 de prêmios, $5 de reembolsos, $52 de compras e $6 em rerolls.
- **Técnico** executou os 28 movimentos especiais distintos da expansão em uma única campanha. A sequência de torres exigiu planejamento para usar A Torre e o Sino fora da primeira fileira. Os três gambitos que restringem o movimento inimigo foram verificados separadamente.
- **Duelo A** combinou Gêmeos, Preço do Salto e Coroa de Papel. Em uma das séries, obteve uma segunda dama no terceiro turno e perdeu mesmo assim. A combinação exige gastar três gambitos, além da torre.
- **Duelo B** combinou defesa, controle de casas e recaptura. Na primeira série, Contra-Ataque recuperou Fio da Navalha, permitindo dois pagamentos. Sangue Frio ativou numa vitória por tempo em Bullet.
- **Descontos** forçou Caderneta, Linha de Frente e compras frequentes. Em 11 visitas, Linha de Frente economizou $48 e Caderneta $8. Mochila Leve trocou oito opções e Bazar Noturno trocou dez ofertas. Não houve ciclo ilimitado de dinheiro. O desconto de $2 foi mantido.
- **Reforço** concluiu duas partidas contra o nível 750. Na primeira, Correio Expresso substituiu Martelo por Troca de Tinta. Queima de Arquivo transformou a carta em duas cópias de movimento sem revenda. Último Pedido repetiu Desvio com outro peão e Colecionador liberou a escolha na loja. Na segunda, Terremotos abriram a coluna a. A torre entrou em a7, recebeu o bônus de Invasora e acionou Estilhaço ao ser capturada.

## Verificação final

Depois das correções de Fumaça e da previsão de respostas do motor, os cinco perfis repetiram a torre inteira. Foram mais 48 partidas distintas e 3.152 meios-lances.

| Perfil | Antes 1 a 4 | V / E / D | 3ª derrota | Saldo final | Meios-lances |
| --- | --- | --- | --- | ---: | ---: |
| Ataque | VDV · DED · DDD · DDD | 2 / 1 / 9 | 6ª | $8 | 796 |
| Economia | VVV · VVD · DVD · VDD | 7 / 0 / 5 | 9ª | $48 | 879 |
| Técnico | VVV · VVV · VVV · VVV | 12 / 0 / 0 | Nenhuma | $11 | 560 |
| Duelo A | DDV · DVD · DDV · EDD | 3 / 1 / 8 | 4ª | $75 | 917 |
| Duelo B | VVD · VDV · VVD · EVV | 8 / 1 / 3 | 9ª | $18 | 917 |

A rodada final confirmou o custo de tempo das estratégias mais lentas. Ataque perdeu o Bullet do segundo ante no relógio. Isca pagou em 3 de 10 usos somando Ataque e duelos, contra 4 de 10 na série anterior com a mesma duração. Moeda de Prata converteu 12 de 12 apostas nesses perfis. Mantive os $2 exigidos porque a própria carta é consumida e a recompensa não tem revenda. Vale observar essa escolha quando houver partidas humanas. A vantagem do Técnico também já aparecia na [v0.2.2](balanceamento-v0.2.2.md).

| Perfil | Avulsas vistas | Raras | Lendárias | Opções em pacotes | Raras | Lendárias |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ataque | 22 | 0 | 0 | 32 | 1 | 3 |
| Economia | 33 | 1 | 1 | 30 | 3 | 1 |
| Técnico | 22 | 4 | 0 | 30 | 3 | 1 |
| Duelo A | 28 | 1 | 0 | 0 | 0 | 0 |
| Duelo B | 26 | 1 | 0 | 40 | 7 | 1 |

Os totais de loja contam o que cada jogador viu, incluindo rerolls e opções recusadas. Os perfis fizeram compras diferentes e usaram tokens diferentes. Mantive as probabilidades da loja e a garantia de lendária.

**O balanceamento somou 152 partidas e 9.055 meios-lances.** A conta inclui 39 partidas iniciais de exploração, 48 da série de cobertura, 12 de descontos, 3 de promoção e geometria, 2 de reforço e 48 de confirmação. Cada duelo entra uma vez. Foram 116 partidas contra o motor e 36 em rede local.

### Correções de regras e interface

- O árbitro impede capturar um bispo se a ativação de Viúva deixar o próprio rei em xeque. O planejador também considera a resposta do bispo sobrevivente. O Stockfish recebe apenas lances ortodoxos ou posições resultantes das regras em Lua.
- Fumaça limita o deslocamento das duas peças de Encruzilhada. No Bispo Herege, a distância segue a diagonal percorrida pela borda. Pedra no Sapato impede inclusive o salto pago na fileira inicial. Toque de Recolher expira depois do turno certo e a coluna pode voltar a ser marcada.
- Cartas geradas gratuitamente não rendem dinheiro nem servem de entrada para trocas ou Fundição. A venda de cartas pagas considera o valor registrado por cópia. O desconto de Linha de Frente termina ao rerrolar. Os pacotes gratuitos não alteram a garantia de lendária.
- O protocolo 5 transmite segundos guardados, saldo, origem gratuita, escolhas e ativação de Sangue Frio. Os três participantes da partida precisam da v0.2.3. A simulação de Casa de Fuga permanece local.
- O editor percorre 62 gambitos e 60 coringas. A interface foi exercitada por cliques, arrastes e atalhos. As telas de troca, cravada, previsão de fugas e promoção opcional foram conferidas visualmente.

### Como verificar no pacote

Na pasta do jogo, o primeiro comando valida regras, loja, gatilhos, rede e Stockfish. O segundo exercita a interface com um perfil temporário.

```powershell
& '.\Chess Tower Console.exe' --test chess run effects coverage card_art matches net engine
& '.\Chess Tower Console.exe' --smoke
```

A suíte `coverage` exige a execução e a conferência dos efeitos das 69 cartas. A suíte `matches` separada jogou 113 partidas com 7.275 ações, 614 usos de gambitos, 213 turnos extras e 726 retomadas. Essas partidas aleatórias ficam fora dos totais de balanceamento.
