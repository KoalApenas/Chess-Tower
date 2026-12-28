# Chess Tower v0.2.6 · Plano após a publicação

**Prioridade máxima para a próxima versão.** Garantir uma resposta à conversão por Vírus zombie. O problema aparece até quando a peça convertida fica parada. Em 18 partidas de Pandemia o lance que encerrou o jogo foi um simples desenvolvimento do cavalo de b1 para d2.

A [v0.2.6 publicada](https://github.com/KoalApenas/Chess-Tower/releases/tag/v0.2.6) contém as [mudanças já testadas](../../docs/balanceamento-v0.2.6.md). As propostas abaixo continuam em avaliação. Os testes posteriores usaram as regras distribuídas e ficaram registrados localmente.

## O que aconteceu

| Ataque | Resposta disponível | Resultado observado |
|---|---|---|
| Terremoto em c7, Vírus em d8, Vírus poderoso e Vírus zombie | As pretas ainda não tiveram a vez | A dama original mudou de lado. 1.Dxc8# na posição inicial. |
| Mesma combinação pelas pretas, em c2 e d1 | Cada uma das 20 aberturas brancas sem gambito | 14 permitiram ...Dxc1#. Ca3, Cc3, e3, e4, f3 e f4 evitaram esse mate. |
| Vírus em d8 com os dois coringas, seguido de 1.d4 | Cada uma das 20 respostas pretas sem gambito | 14 permitiram 2.Dxc8#. Ca6, Cc6, e5, e6, f5 e f6 deram defesa. |
| Pandemia em d8 com os dois coringas, seguida de 1.d4 | As mesmas 20 respostas pretas sem gambito | 20 mates no segundo lance branco. 18 com Cd2# e dois com exf8=D# após f5 ou f6. |

A notação dos arquivos usa as iniciais em inglês. Os números cobrem posições montadas e aberturas distintas. A probabilidade de obter esse conjunto de cartas em campanha não foi medida. Algumas defesas só impedem o mate imediato. Por exemplo, desenvolver o cavalo de b8 pode liberar a torre de a8 para recapturar em c8.

Nos duelos TCP o atacante venceu antes da primeira ação das pretas nas séries 1, 3 e 5. Houve um mate espelhado depois de 1.d4 na série 6. Todos ocorreram na etapa 3. A reprodução isolada dispensou Livro Proibido e Gráfica Clandestina. Duas Marteladas no lugar do Terremoto também prepararam a conversão. Inverter a ordem de Vírus e Terremoto mudou o resultado. Fênix não impediu o ataque.

### O que o defensor consegue fazer

- Na linha instantânea, Vacina permanente na dama já estava ativa e impediu a conversão em seis de seis cenários. Um Remendo preventivo também funcionou quando as brancas tiveram a vez antes do ataque.
- Na linha de três cartas com Vírus, as pretas puderam agir após 1.d4 e antes de ...d5 ou ...e5. Dose temporária e Vacina curaram a infecção. Remendo absorveu o próximo dano e adiou a conversão. Antídoto trata veneno e não pôde ser usado contra o vírus.
- Repetindo as duas respostas com um segundo Vírus, a dama curada por Dose virou inimiga nas duas. Vacina bloqueou a reinfecção. Com Remendo, a peça ainda estava infectada e não era alvo válido para outro Vírus. O escudo não confere imunidade.
- Na variante de Pandemia, as conversões coletivas deixaram o rei preto atacado ao terminar a própria jogada. A posição antes do lance branco está em [area026.tsv](area026.tsv). A coluna `mate_por_d8c8` verifica somente esse lance. Para o resultado geral, consulte `reason`, `plies` e `SAN`.

## 1 · Dar uma resposta real à conversão

**Experimento recomendado.** Quando o dano viral seria fatal e o rival tem Vírus zombie, manter a peça com 1 de vida e marcar a conversão pendente. O dono original deve receber uma vez completa com a ameaça visível, inclusive se o efeito começou ao fim do próprio lance. Permitir cura, proteção, deslocamento ou captura da peça. Resolver pendências em um momento definido antes da próxima ação do defensor, com ele na vez para responder a um eventual xeque. A marca acompanha a peça e some na cura ou captura.

Comparar com uma segunda regra mais simples que limita a uma conversão por atacante por rodada e adia as demais. Medir quantas ações defensivas existem depois da conversão. Proibir apenas o deslocamento da nova dama deixaria ativos os ataques dos peões e do bispo. O teste com Pandemia exige considerar as casas atacadas.

**Critérios para aceitar**

1. Nas duas cores, zero mates antes da primeira oportunidade de resposta. Nenhum rei termina o próprio turno sob ataque de peças que acabaram de mudar de lado. Toda ameaça deve dar ao defensor ao menos uma ação legal sem exigir uma carta específica na mão.
2. Repetir as 20 respostas contra cada linha, registrando o resultado de qualquer lance de mate, inclusive promoção. Verificar Terremoto nas duas ordens, duas Marteladas, reinfecção, vacina permanente, escudo, cura em área e conversões simultâneas.
3. Testar com e sem gambitos, com jogador local, Stockfish e dois clientes TCP. Conferir posição, vida, ameaças, vez, relógio e resultado após cada efeito e restauração. Preservar o ganho de material de uma conversão bem preparada.
4. Contar em campanhas naturais quantas vezes o conjunto fica disponível, em qual ante e com que custo. Separar esses resultados dos duelos com cartas escolhidas.

## 2 · Preservar as melhorias da loja e do combate

- Nos quatro ensaios do estrategista, a dama saiu de d8 e a cópia em c7 retirou oito pontos, contra 17 ou 18 na v0.2.5. O atacante ainda venceu os quatro. Próximo teste com o segundo centro escolhido depois da fuga, alternando as cores.
- Manter o teto de revenda. A [amostra de 72 mil pacotes](pacotes.csv) anterior à publicação passou de 10.999 operações lucrativas a zero. Repetir as mesmas sementes com escolhas diferentes, venda parcial e retomada de loja. Preservar o preço individual na loja seguinte.
- Avaliar uma oferta sem repetição de gambitos dentro do mesmo pacote quando houver opções na mesma raridade. Preservar cópias na mão e entre pacotes. Medir diversidade, taxa de descarte e custo por carta aproveitada. O colecionador viu repetições de Passo de Caranguejo e Torre Torta.
- Preservar juros, preços e pesos de evolução por enquanto. A rota dirigida confirmou oito evoluções e 61 restaurações em 12 partidas. O teste não estima a frequência natural de evolução.

## 3 · Relógio e leitura da partida

- O estrategista completou quatro campanhas. As três derrotas ocorreram por tempo no Bullet da etapa 9, sempre com 78 meios-lances e três segundos fixos por ação de tabuleiro. A dois segundos, as duas campanhas adicionais venceram essa etapa em 101 e 119 meios-lances. Também mudaram os lances e as compras. Medir tempos humanos por fase da partida antes de alterar o Bullet.
- Mostrar a origem em avanços diagonais de A Falange, por exemplo a2 → b3. Agrupar movimentos consecutivos da mesma peça no turno correto. Explicar as três partidas de cada ante e o efeito de perder uma vida na primeira visita.
- Avisar sobre alvos perdidos ao combinar EvilRookMan e RookMan. Destacar a diferença entre veneno e vírus, a duração de uma cura e a próxima perda de vida. Conferir o texto da carta selecionada em 880 px e evitar que a dica cubra as alternativas.

## Evidência das 367 partidas posteriores à publicação

| Registro | Partidas | Observação |
|---|---:|---|
| [Iniciante](01-iniciante.md) | 6 | Decisões próprias e continuação automática. Parou com duas vidas e $9. |
| [Estrategista](02-estrategista.md) | 52 | 48 em campanha e quatro ensaios de Terremoto. |
| [Colecionador](03-colecionador.md) | 57 | 29 com a política original e 28 com mais opções de compra e uso. |
| [Atacante](04-atacante.md) e [contra-ataque](05-contra-ataque.md) | 72 | Seis séries TCP contadas uma vez. A teve 42 vitórias, cinco empates e 25 derrotas. [Lances](duelos.csv). |
| [Rotas de evolução e teste de ritmo](partidas.txt) | 38 | 12 de tokens e 26 de ritmo. O arquivo também reúne os três primeiros perfis, totalizando 153. |
| [Isolamento da combinação](evitar026.tsv) | 66 | 11 variantes e seis situações por variante. |
| [Aberturas sem defesa por carta](saidas026.tsv) | 40 | 20 em cada linha de Vírus. |
| [Cura](cura026.tsv) e [reinfecção](reinfeccao026.tsv) | 16 | Dez controles e defesas, mais seis tentativas de nova infecção. |
| [Pandemia](area026.tsv) | 20 | Todas as respostas pretas sem carta depois de 1.d4. |

São simulações e perfis de decisão assistidos, com posições repetidas. O modo privado manteve o áudio desligado. O agendamento foi de 100×, com velocidade efetiva de 99,96× no primeiro lote do estrategista, 16,46× com a busca mais pesada e 21,88× no teste de ritmo. A busca limitada por nós não mede Elo real. Os 300 jogos de impacto e os 109 da regressão anteriores à publicação ficam fora desta soma.

Os roteiros adicionais estão nesta pasta. Para repetir, copie o perfil desejado para `lab/profiles` e use o [executor privado](../../lab/README.md) com um nome de saída inédito. O perfil de duelos adicionais requer também `escolhasA.lua` e `escolhasB.lua`. Os arquivos de laboratório não integram o ZIP distribuído.
