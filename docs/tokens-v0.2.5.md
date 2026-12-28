# Chess Tower v0.2.5 · Testes dos tokens

A loja tem [oito famílias de tokens com dois níveis](cards.md#tokens-e-evoluções). A medalha do nível II substitui a primeira no inventário. Na campanha, comprar o token básico libera a evolução para os próximos antes. No editor de treino, você pode escolher qualquer nível diretamente.

![Os oito pares de medalhas](tokens-v0.2.5.png)

## Doze partidas e quatro combinações

A rodada final somou 806 meios-lances, 12 retornos à loja, 8 compras de evoluções e 61 retomadas. Cada percurso começou no Blitz do terceiro ante com dois tokens básicos e $65. As sementes da loja foram escolhidas para garantir que cada evolução pudesse ser comprada. O percurso de Correio Real também recebeu gambitos para testar a recompra.

| Combinação | O que aconteceu nas três partidas |
| --- | --- |
| Espaço e Reroll | A vitrine passou de três para quatro avulsas. A reserva na quarta vaga sobreviveu à renovação e à troca de partida. O primeiro reroll da visita passou de $3 a $1. |
| Fundo Falso e Sorte | O pacote médio mostrou cinco opções para uma escolha. No nível II, o grande mostrou seis opções para duas escolhas. A chance de lendária por sorteio no pacote passou de 8% a 12%. |
| Correio Real e Desconto | A loja permitiu cinco recompras. O gambito mais recente apareceu primeiro. Cada vaga só pôde ser comprada uma vez. Um item de $10 passou a $5 e depois a $3. |
| Contraproposta e Ampulheta da Vitrine | Cinco trocas gratuitas mantiveram a família e a raridade. Enxadrista de Café, reservado por $7, caiu para $6, $5 e $3 em visitas sucessivas. A compra custou $3 e a revenda passou a valer $1. |

O Stockfish jogou dos dois lados, com as brancas no nível máximo e as pretas nos níveis 1400, 1800 e 1800 em cada percurso. O teste limitou a busca e descontou um segundo por lance. As brancas deram mate nas 12 partidas. Como a escolha dos tokens e a força dos lados foram dirigidas, os resultados servem para conferir os efeitos da loja. A taxa de vitórias em campanhas comuns ainda precisa de uma amostra independente.

## Sorteio das evoluções

Depois de comprar apenas Espaço, há sete tokens básicos de peso 100 e uma evolução de peso 75. Em 62.000 simulações da oferta do ante seguinte, Espaço II apareceu 6.070 vezes. A expectativa era 6.000. Os sete básicos apareceram em média 7.990 vezes cada, com expectativa de 8.000. Nenhuma evolução bloqueada apareceu.

## Como conferir

- Em **Modo teste → Montar baralho → Tokens**, selecione **Espaço II**, **Fundo Falso II**, **Correio Real II** e **Ampulheta da Vitrine II**. Acrescente dois gambitos de tempo.
- Entre na **Loja de teste**. Confira as quatro avulsas e reserve uma carta de pelo menos $4. Abra um pacote médio ou grande para conferir as seis opções.
- Jogue a partida e use os dois gambitos. Ao terminar, clique em **Loja de teste**. Confira as duas recompras e os $2 de desconto na reserva. O treino mantém a campanha intacta.

A suíte automática testa também a migração de um inventário antigo, a trava do nível II antes da compra do nível I, o preço mínimo de $1 e as interações com a garantia de lendária. Para rodá-la no projeto, use `tools\love-11.5-win64\lovec.exe . --test tokens`. A opção `--smoke` testa os controles na interface.
