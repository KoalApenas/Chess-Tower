# Balanceamento das dez novas lendárias · Chess Tower 0.2.4

**É possível vencer uma partida com conhecimento básico de xadrez.** Em seis tentativas do primeiro ante, o jogador que priorizava capturas e não calculava respostas conseguiu dois resultados concretos com a loja normal. Venceu por mate no nível 500 com Turno adicional, Cavaleira e Congelar. Em outra tentativa venceu pelo relógio com Reforço temporal. Também venceu duas partidas sem cartas. O teste mostra que o perfil pode ganhar. Não demonstra que as cartas aumentam essa probabilidade.

Os [controles e efeitos das dez lendárias](cards.md) estão disponíveis em Modo teste → Montar baralho. Na [galeria](cartas-v0.2.4.png), a primeira fileira mostra os coringas C1 a C5 e a segunda mostra os gambitos G1 a G5. Os preços de base são $20 e $10, respectivamente. A chance de lendária e a garantia no décimo pacote permanecem iguais às da [v0.2.3](balanceamento-v0.2.3.md).

## Resultados dos cinco perfis

V, E e D indicam vitórias, empates e derrotas. A coluna de terceira derrota mostra onde uma campanha comum acabaria. Nos ensaios prolongados, a reposição de vidas só existe nos roteiros. Os dois adversários da rede compartilham as mesmas partidas.

| Perfil e condições | V | E | D | 3ª derrota | Saldo final |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1. Enxadrista em primeiro contato, loja normal | 9 | 0 | 3 | 12ª | $5 |
| 2. Técnico com assistência do motor e combinações emprestadas, confirmação | 11 | 1 | 0 | Nenhuma | $24 |
| 3. Especialista em cartas com xadrez básico, sem itens | 1 | 4 | 7 | 8ª | $86 |
| 3. Mesmo perfil, loja normal | 1 | 5 | 6 | 6ª | $65 |
| 3. Mesmo perfil, Arsenal emprestado | 0 | 7 | 5 | 10ª | $83 |
| 3. Mesmo perfil, Cerco emprestado | 7 | 5 | 0 | Nenhuma | $106 |
| 4. Técnico atacante, último duelo TCP | 6 | 1 | 5 | 6ª | $39 |
| 5. Técnico de defesa e contra-ataque, último duelo TCP | 5 | 1 | 6 | 7ª | $10 |

**Primeiro contato.** Um agente novo, sem histórico da conversa, começou pelas telas do jogo. Escolheu os 16 primeiros lances das brancas, as compras e os gambitos. Na campanha completa, escolheu diretamente 59 dos 382 lances brancos. Uma rotina de desenvolvimento e tática básica escolheu os demais. Só o adversário usou Stockfish. Não recebeu cartas ou vidas extras. O roteiro parou ao imprimir uma compra. A repetição preservou os 31 meios-lances da primeira partida e sorteou outra loja. A contagem considera essa partida uma única vez. A verificação posterior conferiu 755 meios-lances, 12 usos de gambito, posições finais, saldos e vidas.

O agente associou gambito a sacrifício de material. A distinção entre as famílias ficou mais clara ao usar as cartas. O trecho preferido foi ganhar $5 por um garfo com Fotografia, pegar o bispo em f8 e resgatar o cavalo com Rota de Fuga. Ele só entendeu a duração da torre ao ver os doze marcadores. O menu offline agora explicita quatro antes de três partidas.

**Técnico.** O agente usou uma segunda instância do Stockfish na força máxima, escolheu compras e recebeu combinações dirigidas desde o início. Os testes tentaram reproduzir abusos da abertura. O primeiro roteiro venceu 12 de 12. A confirmação venceu 11 e empatou por repetição na etapa 8. Nem todos os itens vieram da loja. Os resultados não medem a facilidade de obter esses baralhos em uma campanha comum.

**Especialista em cartas.** As brancas escolhem capturas de maior valor, promoções e proximidade do rei. Não verificam mate, defensores ou o lance seguinte. Na série de 12 com loja, a vitória pelo relógio ocorreu na etapa 9, depois da terceira derrota. Por isso o teste separado do primeiro ante usou seis sementes, três partidas por tentativa e nenhuma reposição necessária. Foram 2 V, 13 E e 3 D com compras e 2 V, 12 E e 4 D sem cartas. Os relógios eram simulados.

- **Arsenal** combinou Bateria, Falange, Gráfica, Fênix e RookMan com Livro, Terremoto, Ultimato, portal e Promoção forçada. Vantagem material não assegurou mate. As brancas permitiram repetições e afogamentos.
- **Cerco** combinou Gráfica, Bateria, Falange, Vírus zombie e Vírus poderoso com dois Terremotos, duas Pandemias e um Livro. É uma montagem extrema. Na última série o primeiro mate veio em cinco meios-lances. Ainda merece acompanhamento em partidas humanas.

### A vitória por promoção

Na quarta tentativa com loja, as brancas entraram no Bullet com Turno adicional e Cavaleira. Jogaram Congelar em d8 antes de abrir com e4. Depois de perder a primeira dama promovida, um segundo peão chegou a e8 e deu mate. O registro abaixo segue a ordem das ações. Turno adicional permite dois lances seguidos do mesmo lado.

```text
e4 c5 e5 a6 Bxa6 e6 f6 exd7+ Qxd7 Bxb7 c4 e5 Bxa8 g4 Qc7
Be4 g5 Nc6 Bxc6+ Qxc6 gxf6 Bd7 fxg7 Kd8 gxh8=Q Qe6 Qxg8
d4 cxd4 Qxe6+ Bxe6 Qxd4+ Bd5 cxd5 e4 Qxe4 d6 Be7 dxe7+ Kd7 e8=Q#
```

O arquivo `cartas-ante.log` contém os lances das duas vitórias, nos pares 4 e 5. O relógio descontou 2,5 s por lance ou carta das brancas e 2 s por lance das pretas. Só as pretas usaram o Stockfish, com 28 ms de busca divididos entre as variantes e um mínimo de 2 ms por variante.

### Duelo técnico

Os clientes usaram duas estratégias independentes, com cores alternadas, loja real e cartas de ensaio. Conferiram posição, turno, saldo, inventário e resultado durante a comunicação com o servidor local. Na primeira disputa o atacante ganhou por 10 a 2. Ao repetir as mesmas estratégias com os ajustes, o placar continuou em 10 a 2. Depois, cada técnico revisou as decisões. O atacante passou a conter peões e prevenir infecções. O defensor priorizou promoção, infiltração com cavalo e proteção das saídas dos portais. O resultado foi 6 a 5 com um empate. A mudança de estratégia impede atribuir a diferença exclusivamente às cartas.

## Mudanças após as partidas

| Evidência | Regra adotada e verificação |
| --- | --- |
| Bateria + Congelar em a8 + RookMan permitiam ganhar 10 pontos de material até o terceiro meio-lance. | A torre que atira através de outra peça fica imóvel no próximo turno do dono. O teste rejeita a captura imediata em a8 e permite a captura depois da recarga. |
| Gráfica repetiu um Terremoto em d7 e removeu 14 pontos de material. Livro com Terremoto chegou a remover 18 antes da primeira resposta. | A proteção acompanha a peça por duas rodadas. O jogador pode usar a cópia em outra área. Nos testes com alvo inicial g7, o ganho imediato do segundo impacto caiu de 14 para zero. |
| Na etapa 10 do primeiro duelo, Terremoto, Pandemia e Vírus zombie produziram 1.b3#. Depois de impedir a sobreposição na mesma vez, dois Terremotos pagos ainda eliminaram seis peças e a estratégia Cerco venceu oito partidas em três meios-lances. | A proteção é compartilhada por Terremoto e Pandemia do mesmo jogador, inclusive cartas pagas, em qualquer ordem. Em sobreposições parciais só os alvos elegíveis são afetados. Na repetição da etapa 10 com as estratégias iniciais, o adversário pôde responder. |
| Controle de mentes seguido de Ultimato permitia mover um peão adversário e eliminar os dois cavalos sem escolha do rival. | O árbitro preserva Ultimato na mão quando há controle pendente. O motor avalia a perda de peças, o escudo e o lance extra. Um teste dedicado confirmou a escolha de salvar uma dama em vez de um cavalo. |
| A formação de peões, o portal e a troca da dama podiam abrir novas linhas de ataque. | Os testes cobrem separação da Falange, promoção normal, xeque descoberto, bloqueio das extremidades, recusa de alvos inválidos e preservação do próprio rei. O Conselho não ativa Fênix nem Sucessão. |

As regras impedem as aberturas abusivas reproduzidas acima. Outras combinações ainda podem dar mate rápido. No duelo final houve um mate em três meios-lances envolvendo Vírus, Vírus zombie, Martelada e uma torre convertida. A amostra não sustenta uma promessa de equilíbrio competitivo.

## Cobertura das dez cartas

O registro `mestre_confirmacao.log` permite localizar cada efeito em uma partida completa. As suítes `legend_moves`, `legend_actions` e `legend_economy` testam os casos de borda.

| Carta | Etapa | Comportamento observado |
| --- | ---: | --- |
| C1 Bateria Imperial | 1 | Disparo e recusa de a7–a8 na vez da recarga. |
| C2 A Falange | 2 | Dois movimentos exclusivos da formação com Peão tunado. |
| C3 Gráfica Clandestina | 3 | Recebeu o segundo Terremoto e precisou mudar o alvo de d7 para g7. |
| C4 Fênix | 7 | A dama retornou. Outra série confirmou a tentativa bloqueada por uma segunda dama. |
| C5 Tríplice Coroa | 4 a 6 | Roque nas três modalidades. Testes separados conferiram $8, uma rara sem revenda e 90 s. |
| G1 Rosa dos Ventos | 10 | Giro horário em b6 e troca da vez. |
| G2 Conselho de Guerra | 8 | Divisão em d3, e3 e c3. O valor passou de 39 para 41. |
| G3 Ultimato | 11 | Recusado durante Controle de mentes e aceito depois em g8 e b8. |
| G4 Buraco de Minhoca | 9 | Portal c3–f5 e travessia de cavalo confirmada pelo árbitro. |
| G5 Livro Proibido | 12 | Escolha de Terremoto e limitação de dano com a Gráfica. O teste TCP também usou a dupla temporária com a mão cheia. |

## Método e limites

Foram **384 execuções de partidas de balanceamento**, contando repetições e versões intermediárias. Os 36 duelos contam uma vez cada. A conferência da primeira campanha e os testes aleatórios de regressão ficam fora desse total.

| Série | Partidas |
| --- | ---: |
| Primeiro contato | 12 |
| Três campanhas do técnico | 36 |
| Três séries de quatro campanhas do especialista em cartas | 144 |
| Duas repetições adicionais de Cerco | 24 |
| Seis tentativas do primeiro ante com e sem loja | 36 |
| Três disputas TCP de 12 partidas | 36 |
| Doze aberturas dirigidas em dois níveis, com e sem a carta, em duas versões | 96 |

As aberturas dirigidas usaram os níveis 1000 e 1800, com Stockfish nos dois lados depois da sequência inicial. As campanhas usaram os doze níveis de 100 a 2800. Os ensaios aceleraram a busca do motor e simularam os relógios. As respostas podem variar entre execuções. Os níveis exibidos não representam Elo humano medido.

A suíte de regras cobre as 132 cartas. A validação de interface testa a escolha dos alvos, a prévia do giro, as páginas do Livro, a sexta vaga, a promoção, a loja, a retomada e a partida em rede. Os roteiros de balanceamento e seus registros ficam separados do executável.
