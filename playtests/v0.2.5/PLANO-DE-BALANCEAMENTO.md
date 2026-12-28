# Chess Tower · Plano de balanceamento da v0.2.5

**Primeiro teste proposto** — Dar ao adversário uma oportunidade de responder ao dano em área e medir se ainda compensa abrir pacotes só para revender. Preservar o prazer de descobrir combinações fortes, como promover um peão logo na abertura.

Este plano nasceu dos cinco diários. As mudanças abaixo são propostas. A versão jogável permanece intacta.

## De onde vêm os resultados

| Sessões | Partidas | O que foi observado |
|---|---:|---|
| [Primeira subida](01-iniciante.md) | 2 | Escolhas manuais e piloto de clube para completar a partida. Duas vitórias. |
| [Estrategista](02-estrategista.md) | 52 | 48 partidas em quatro campanhas naturais e 4 com cartas escolhidas para testar uma interação. |
| [Colecionador](03-colecionador.md) | 28 | Quatro campanhas naturais, 1 vitória, 15 empates e 12 derrotas. |
| [Ataque](04-atacante.md) contra [mobilidade](05-contra-ataque.md) | 48 | Quatro séries TCP de 12, duas com escolhas revistas pelos agentes. A obteve 23 vitórias, 5 empates e 20 derrotas. |
| [Evoluções](rotas.txt) | 12 | Quatro rotas dirigidas. As oito melhorias foram compradas, com 61 restaurações de estado. |
| [Repetição técnica](campanhas.txt) | 26 | Stockfish compartilhado entre as cores, 23 vitórias e 1 derrota nas campanhas naturais, mais duas provas de Terremoto. |
| **Total** | **168** | Cada duelo conta uma vez. A repetição das duas partidas do iniciante para depurar o laboratório está excluída. |

São perfis simulados. Os resultados medem como suas decisões interagem com as regras. As buscas curtas mudam a força efetiva do Stockfish. Os duelos usam cartas emprestadas, uma loja parcial e vidas repostas para alcançar todos os andares. As séries reutilizam estratégias, então as observações são correlacionadas. O desempenho dos perfis não estima a taxa de vitória dos jogadores.

## 1 · Prioridade alta — Resposta ao dano na abertura

**Gráfica Clandestina + Terremoto.** O primeiro impacto em c7 no turno 1 deixa marcas. A cópia no turno 3 eliminou entre 17 e 18 pontos de material nas seis provas dirigidas. A dama caiu nas seis. Um cavalo que sai de b8 para c6 continua dentro da área. Há tempo de reação, mas o bot não reconheceu o risco.

**Terremoto + Martelada.** A conseguiu 7 vitórias e 1 empate nas etapas 1, 3, 10 e 12 das séries originais com a dupla e Gráfica. Na etapa 4, sem Gráfica, trocar Congelar por Terremoto adiantou a Martelada da ação de índice 8 para 4 e 2. Duas derrotas viraram uma vitória e uma derrota. A hipótese merece um teste maior.

**O caso mais extremo** está na [série 4, etapa 3](duelos.csv). B promoveu o peão de c2 com uma carta e moveu o cavalo duas vezes. A rachou a região de c2, retirou a dama de d1 com Martelada e converteu a dama de c2 usando Vírus, Vírus poderoso e Vírus zombie. A primeira jogada de tabuleiro das pretas foi `Qxc1#`. O registro tem três meios-lances e dez ações de cartas. Contar só lances esconde a causa do mate.

### Experimento proposto

1. Preservar a versão atual como controle. Primeiro sinalizar as casas que podem cair no próximo impacto e fazer o bot avaliar a retirada das peças ameaçadas. A ameaça deve ser calculada a partir de informação pública, sem revelar a mão rival.
2. Se a perda continuar alta, comparar duas alterações separadas. Na primeira, apenas a cópia gratuita de Terremoto espera uma rodada adicional para atingir as mesmas peças. Na segunda, uma peça atingida por Terremoto sobrevive com 1 de vida se Martelada for usada contra ela no mesmo turno. Manter a Martelada normal nas demais situações.
3. Repetir cada variante em 30 pares de partidas com cores invertidas, incluindo c7, f7 e posições sem dama na área. Usar adversários com e sem defesa e registrar material perdido até o terceiro turno, mates antes da segunda resposta e uso da carta depois da abertura.

**Critério proposto** — Preferir o menor ajuste que leve a perda mediana até o terceiro turno a no máximo 9 pontos contra defesa informada. Verificar se a dupla ainda decide posições de meio-jogo. Se o aviso resolver, preservar os efeitos atuais.

## 2 · Prioridade alta — Quanto vale abrir um pacote só para vender?

O colecionador pulou 9 dos 14 pacotes. Testei a alternativa em [24.000 aberturas independentes](pacotes.csv), com 2.000 por combinação de categoria e cenário. A cada abertura, havia espaço livre, saldo suficiente e nenhum histórico de garantia. Escolhi a carta com maior valor de revenda e vendi na hora. Os tokens foram concedidos para isolar o efeito. O custo para montar a combinação fica fora da conta.

| Pacote pequeno de coringas | Preço pago | Revenda média | Lucro líquido médio | Aberturas com lucro |
|---|---:|---:|---:|---:|
| Sem bônus | $4 | $3,70 | −$0,30 | 29,6% |
| Fundo Falso II | $4 | $4,70 | +$0,70 | 51,75% |
| Sorte II | $4 | $5,28 | +$1,28 | 60,6% |
| Desconto II | $1 | $1,08 | +$0,08 | 7,75% |
| Sorte II e Desconto II | $1 | $1,22 | +$0,22 | 22% |

O pacote de gambitos com Sorte II devolveu $2,27 em média por $4. Com Desconto II, todos os 2.000 pacotes de gambitos devolveram o dólar pago. O problema se concentra nos coringas, especialmente quando a abertura também avança a garantia de lendária.

**Teste proposto.** No pacote pequeno, limitar a revenda imediata ao preço pago até jogar uma partida com a carta. Depois da partida, restaurar a regra atual. Para pacotes com duas escolhas, testar um teto compartilhado pelo pacote e verificar venda em ordem inversa, troca de posições e recarga do save. Manter os valores de compra e as chances de raridade durante esse teste.

**Critério proposto** — Revender tudo na mesma loja deve render no máximo o custo do pacote. Mostrar a revenda prevista e o reembolso de pular antes da escolha. Conferir separadamente se o coringa Enxadrista de Café (C30) continua útil. Em 1.440 de 2.000 pacotes pequenos de coringas com ele, a revenda atual superou o reembolso de $2.

## 3 · Prioridade média — Economia da campanha e tokens

- **Correio Real.** O estrategista recomprou Veneno seis vezes por $1 ou $2 em uma campanha. Nas rotas dirigidas, Correio II com desconto ofereceu dois gambitos a $1 cada. Mostrar as cartas elegíveis e o valor efetivo antes de comprar o token. Medir quantas lojas consecutivas vendem o mesmo gambito. Se uma recompra dominar, testar um acréscimo de $1 só a partir da terceira visita consecutiva com a mesma escolha.
- **Juros e renda.** Na primeira comparação, poupar rendeu $50 de juros contra $26 na estratégia agressiva. A renda dentro das partidas foi de $33 contra $96. As ofertas diferiram. Manter a curva atual até comparar as políticas com as mesmas lojas e desfechos de xadrez.
- **Torres de ouro.** O colecionador recebeu $30 em quatro partidas e depois perdeu os alvos da renda com EvilRookMan. Sinalizar quantas peças o efeito pode atingir antes da compra. Preservar a escolha entre renda e poder de combate.
- **Evoluções.** Manter os pesos relativos 100 e 75 e o requisito de possuir o original. Espaço II abriu a quarta oferta, Reroll II reduziu a primeira rolagem para $1, Fundo Falso II mostrou seis opções sem aumentar as duas escolhas e a reserva de $7 passou por $6, $5 e $3. O colecionador comprou seis tokens básicos e nenhuma melhoria. Medir as etapas em que a melhoria apareceu, coube no orçamento e foi escolhida, separadamente, antes de mexer nas chances.

## 4 · Preservar descobertas e esclarecer decisões

**Amante secreta.** A sequência do iniciante foi `axa7 c6 axb8=Q Qb6 Rxa8 Qc5 Qxc8#`. A descoberta da promoção foi o destaque do diário. Testar o texto “Neste lance, um peão seu pode se mover ou capturar como dama”. Não antecipar a solução. Repetir contra defesas que protegem b8 antes de propor mudança de raridade.

**Buraco de Minhoca e Ultimato.** B perdeu a etapa 12 nas duas cores com Livro Proibido. Ao substituí-lo por Ultimato, venceu no tempo em 115 meios-lances e por mate em 27. Nos dois casos, abriu o portal antes de usar Ultimato. A composição extra e as compras também mudaram. Manter os preços e repetir a partir de inventários iguais.

**Relógio e aprendizado.** Cinco das doze derrotas do colecionador vieram pelo tempo. Quatro empates também ocorreram com relógio zerado e material insuficiente do outro lado. Exibir o ritmo da próxima partida na loja e explicar o motivo do empate no resultado. Os tempos de decisão simulados foram fixos. Preservar 10, 5 e 2 minutos até comparar com decisões humanas.

## Ordem de validação

1. Reproduzir os casos de c7, c2 e da promoção em b8 com estados fixos, nas duas cores. Confirmar os mesmos resultados no cliente e no árbitro TCP.
2. Comparar controle, informação de risco e cada ajuste de dano individualmente. Medir o que se perde em criatividade e em possibilidade de resposta.
3. Repetir a amostra de pacotes com o teto de revenda. Depois rodar campanhas completas com orçamento natural e cartas adquiridas na loja.
4. Rever dados e diários antes de escolher ajustes. Nenhuma alteração de carta, token, regra ou bot foi aplicada nesta etapa.

## Registros e limites

O [laboratório](../../lab/README.md) usa um relógio virtual de 100×. Uma calibração registrou 150 segundos em 1,499 segundo real. O colecionador atingiu 99,99×. As duas séries do estrategista atingiram 50,34× e 51,91×. A prova com um único processo do motor atingiu 35,89×. A busca e o cálculo de movimentos especiais limitam a velocidade efetiva.

O [resumo das campanhas](campanhas.txt) preserva os logs disponíveis. A primeira série do estrategista, de 4.000 nós, foi registrada no diário antes de o segundo teste reutilizar a pasta. A falha de leitura de Correio no primeiro log do novato ocorreu no adaptador do laboratório após a segunda partida. O adaptador foi corrigido e a repetição terminou com êxito, com outra sequência de ofertas. As compras de Correio foram validadas separadamente nas rotas dirigidas.

**Verificação após fechar a amostra.** O simulador de loja tentava reabrir um estado com relógio zerado, rejeitado corretamente pelo jogo. A prévia da loja passou a usar uma cópia em memória. Uma nova sequência de 12 partidas confirmou a passagem pela derrota por tempo, as oito evoluções e 61 restaurações válidas. Esse teste de regressão ficou fora das 168 partidas do plano.
