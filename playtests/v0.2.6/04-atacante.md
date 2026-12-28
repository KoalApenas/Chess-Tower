# Perfil A · Atacante técnico

**Em seis séries TCP, o perfil A teve 42 vitórias, 5 empates e 25 derrotas em 72 partidas.** O formato mudou depois da quarta série.

## Séries 1 a 4

Joguei com a política automática de `lab/profiles/teamA.lua`. Em 48 partidas, fiz **24 vitórias, 4 empates e 20 derrotas**. Ganhei 12 das 24 de cada cor. Os conjuntos de cartas eram emprestados e a loja podia acrescentar um gambito. Esse teste mede a execução dos ataques com as cartas disponíveis. Ele não mede a facilidade de montar a combinação durante uma campanha.

| Série | Cor nas etapas ímpares | Carta na etapa 4 | Vitórias | Empates | Derrotas |
| --- | --- | --- | ---: | ---: | ---: |
| 1 | Brancas | `freeze` | 6 | 2 | 4 |
| 2 | Pretas | `freeze` | 6 | 0 | 6 |
| 3 | Brancas | Terremoto | 5 | 2 | 5 |
| 4 | Pretas | Terremoto | 7 | 0 | 5 |

## Decisões e resultados

**O ataque mais curto começou com a dama em d8.** De brancas na etapa 3 das séries 1 e 3, usei Grimório, Terremoto em c7 e Vírus em d8. O único movimento foi `d8c8` (`Qxc8#`). De pretas ganhei também, mas precisei de 89 e 31 movimentos registrados. No último caso o mate veio de uma promoção, `d1=Q#`. Quero testar se o mate imediato depende das cartas em torno de Zumbi e Vírus ou se reaparece com outros conjuntos.

**Eu repetiria o ataque da etapa 10.** Ganhei as quatro. De pretas, usei `dose` antes do Grimório e segui com Terremoto em c2, Vírus em d1 e Martelo em b1. De brancas, consegui usar Terremoto em c7 e g7 antes do Martelo em b8. As etapas 1, 3 e 7 também renderam quatro vitórias cada. Juntas, essas quatro etapas concentraram 16 das minhas 24 vitórias.

**Abrir o portal não bastou.** Usei `wormhole` nas oito partidas das etapas 7 e 11. Ganhei todas na 7 e perdi todas na 11. Na série 3, etapa 7, entrei por c3, saí em d5 e perdi o cavalo para `Nxd5`. O outro cavalo fez `Nf3`, `Nd4`, `Ne6` e `Nxc7#`. Na etapa 11, nas duas vezes de brancas, usei Ultimato em b8 e g8 e abri o mesmo portal. O registro mostra `b1c3` sem travessia e derrota no quinto movimento. Eu verificaria se o cavalo ainda pode atravessar na hora de movê-lo. A política testa a travessia ao escolher o portal, mas volta a avaliar os lances depois de usar cartas.

**Troca na etapa 4.** Com `freeze` perdi as duas. Com Terremoto, perdi de pretas em 42 movimentos e ganhei de brancas em 14, com `Nxf7#`. Nenhuma das quatro registrou ativação de `tripleCrown`. A única vitória veio de um ataque de cavalo. Ainda é cedo para atribuí-la à troca de gambito.

## Hipótese depois das quatro séries

Usei Grimório em 48 de 48 partidas. Minha política dá prioridade às curas disponíveis e depois ao livro, salvo quando já vê uma finalização. Isso limita o que posso concluir sobre o valor de guardar a carta. Para investigar o mate em c8, manteria cor, posição, adversário e alvos fixos, retirando um componente por vez. As 48 partidas incluem repetições exatas, como as duas linhas de `Qxc8#`. A contagem mede o que aconteceu nessas séries e não estima a taxa de vitória contra outros jogadores.

## Séries 5 e 6 · Escolhas próprias

Escolhi 12 conjuntos de cinco coringas e quatro gambitos. Repeti cada confronto com as cores invertidas, sem compras e sem carregar recursos entre partidas. Fiz **8 vitórias e 4 derrotas na série 5**, depois **10 vitórias, 1 empate e 1 derrota na série 6**. Cada célula abaixo traz meu resultado e o número de movimentos registrados.

| Etapa | Combinação em teste | Série 5 | Série 6 |
| ---: | --- | --- | --- |
| 1 | Zumbi e Vírus com Ultimato | V 4 | V 4 |
| 2 | Zumbi e Vírus com peões e veneno | D 88 | E 273 |
| 3 | Zumbi e Vírus com Terremoto e torres | V 1 | V 2 |
| 4 | Zumbi e Vírus com portal e cavalos | D 132 | D 96 |
| 5 | Peões com Terremoto e Martelo | V 89 | V 86 |
| 6 | `tripleCrown` com Ultimato e Terremoto | V 72 | V 15 |
| 7 | Portal com cavalos e Ultimato | V 24 | V 10 |
| 8 | Torres com `compass` e Terremoto | V 35 | V 47 |
| 9 | `council` com `sacrifice` e `check` | V 53 | V 76 |
| 10 | Portal com falange, cavalos e Terremoto | V 60 | V 55 |
| 11 | `council` com `tripleCrown` e cavalos | D 35 | V 62 |
| 12 | Torres com Ultimato e Terremoto | D 36 | V 12 |

**O mate reapareceu nas duas cores.** Na etapa 3, troquei `C25` por `rookMan` em relação às séries anteriores. De brancas repeti `d8c8`. De pretas, depois de `d4`, usei Grimório, Terremoto em c2 e Vírus em d1. A resposta foi `d1c1` com mate. Na etapa 1, sem Terremoto, também consegui mates de dama em quatro movimentos, com `Qxc8#` e `Qxc2#`. Minha prioridade de revisão seria conferir a oportunidade de resposta à tomada da dama nas duas aberturas. As etapas 2 e 4 somaram um empate e três derrotas com o mesmo trio `zombie`, `strongVirus` e `virus`. Como os confrontos mudam por etapa, os dados não isolam o efeito de uma carta.

**Voltaria a combinar o portal com peões.** Na etapa 10, consegui duas travessias e três movimentos especiais de falange de pretas, com mate em `b6#`. De brancas, uma travessia e dois movimentos de falange precederam `c4#`. Foi a combinação que eu repetiria para explorar mates de peão sem depender da captura imediata pela dama.

Registros de A em `build/lab/pvp026_1/base-duelo-A.log` até `build/lab/pvp026_6/base-duelo-A.log`. Os números de movimentos são os da linha `END`, sem convertê-los em lances completos de xadrez. Na série 5 joguei de brancas nas etapas ímpares e na série 6, nas pares.
