# Perfil B · Mobilidade e contra-ataque

Usei a política automática de `lab/profiles/teamB.lua` em seis séries de 12 partidas TCP. A política simula os lances, desconta o risco de recaptura e procura evitar mate na resposta. Ao abrir um Buraco de Minhoca, já escolhe a travessia. Antes de buscar um lance, porém, pode gastar gambitos na ordem programada. Isso importa quando a defesa precisa ser imediata.

| Série | Minha cor nas etapas ímpares | Condição | Vitórias | Empates | Derrotas |
| --- | --- | --- | ---: | ---: | ---: |
| 1 | Pretas | Livro Proibido na etapa 12 | 4 | 2 | 6 |
| 2 | Brancas | Livro Proibido na etapa 12 | 6 | 0 | 6 |
| 3 | Pretas | Ultimato na etapa 12 | 5 | 2 | 5 |
| 4 | Brancas | Ultimato na etapa 12 | 5 | 0 | 7 |
| 5 | Pretas | Escolhas fixas | 4 | 0 | 8 |
| 6 | Brancas | Escolhas fixas | 1 | 1 | 10 |

## Séries 1 a 4 · Cartas emprestadas e loja

Fechei as primeiras 48 partidas com **20 vitórias, 4 empates e 24 derrotas**. Recebi quatro coringas e quatro gambitos por etapa, com espaço para manter uma carta de cada tipo. As vidas foram restauradas para completar as séries.

**Etapa 7.** Perdi as quatro mesmo atravessando o portal em todas. Na série 3, congelei em d5, usei Pandemia em c2, promovi em d7 e abri o portal de d7 para c3. No fim veio `Nd7>c3 Ne6 Nxc7#`. Meu cavalo chegou ao destino, mas o do rival teve dois movimentos até o mate. Ao avaliar a saída, eu verificaria também se o rival pode dar mate com o segundo salto. A política examina as respostas imediatas separadamente.

**Etapa 11.** Ganhei as quatro. De pretas usei Remendo em um dos cavalos marcados por Ultimato e Pandemia em c2. A Falange entrou em ação nas duas partidas. Na primeira, a sequência inteira foi `G3 f6 Nc3 b4 h6#`. Na terceira, o final mudou para `g5#`. De brancas precisei de 58 e 63 movimentos e usei também a Rosa dos Ventos.

**Etapa 12.** Com Livro Proibido fiz uma vitória e uma derrota. Com Ultimato ganhei as duas. De pretas, repeti a promoção em d7 e a travessia da dama por c6 até e4. Na série 2 recebi `Nc5#` no movimento 33. Na série 4 marquei d1 e a1 com Ultimato e terminei com `Qb3#` no movimento 56. O quinto coringa também mudou, de Relíquia para Colecionador. Para isolar o efeito da troca de gambito, eu repetiria com as demais cartas fixas.

## Séries 5 e 6 · Sem compras nem cartas herdadas

Escolhi cinco coringas e cinco gambitos por etapa. Repeti cada confronto com as cores invertidas. Nas etapas 1 a 4 levei Dose temporária, Antídoto e Remendo contra Vírus poderoso e Vírus zombie. Evitei gambitos lendários que a política poderia priorizar antes da cura. O resultado desse bloco foi **3 vitórias, 1 empate e 4 derrotas**.

- **Etapa 1.** Nas duas cores usei Remendo contra Ultimato e depois a Dose. A voltou a infectar a dama na mesma casa. Perdi no quarto movimento nas duas, por `Qxc8#` e `Qxc2#`. A Dose cura a infecção atual e deixa a peça vulnerável à próxima.
- **Etapa 2.** Usei Dose, Antídoto numa torre e Remendo na dama. De brancas ganhei com `Nf5#`. De pretas empatei pela regra dos 50 lances após 273 movimentos registrados. Sucessão e Ponta de Lança foram ativadas nas duas.
- **Etapa 3.** De pretas, A usou Livro Proibido, Terremoto em c7 e Vírus em d8. Veio `Qxc8#` antes da minha primeira ação. De brancas abri com `d4` e recebi a combinação espelhada, com `Qxc1#`. Nenhuma das três cartas de defesa teve oportunidade de uso após a infecção. Eu testaria uma proteção preventiva da dama antes de abrir com o peão.
- **Etapa 4.** Ganhei nas duas cores, mesmo com a segunda infecção da dama. Usei Dose, Remendo e Carga de Cavalaria. De pretas, a partida terminou em `c1=Q Kd6 Qc5#`. Vale comparar com a etapa 1, em que o Ultimato rival já exigia uma defesa simultânea.

Nas etapas 5 a 12 explorei mobilidade e fiz **2 vitórias e 14 derrotas**. Errei na seleção da etapa 6 ao combinar EvilRookMan com RookMan. Retirei as duas torres adversárias que seriam os alvos naturais da transformação em dama. Na etapa 12, de brancas consegui proteger a dama promovida em d2 com Remendo e venci com `Qf8#`. De pretas atravessei de d7 para e4 com o bispo e perdi com `Qc8#`. Eu testaria recusar a travessia quando a saída deixa o rei exposto.

Os registros de B ficam em `build/lab/pvp026_1/base-duelo-B.log` até `build/lab/pvp026_6/base-duelo-B.log`. Conferi as cartas adversárias nos arquivos correspondentes de A. Os movimentos seguem a contagem de `END`, que inclui ações que encerram a vez. As séries repetem posições e sequências. Os resultados descrevem esses confrontos entre políticas automáticas.
