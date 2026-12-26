# Cartas e loja de Chess Tower

No **Modo teste**, abra **Montar baralho** e clique nas cartas para adicioná-las. Um clique em uma carta do inventário remove a cópia. Para experimentar o efeito de um token, conclua o baralho e entre na **Loja de teste**. Ela abre uma cópia com $50. Voltar descarta as compras. Jogar leva essa cópia para uma partida.

## Consultar e trocar cartas

Passe o mouse sobre uma carta para ver nome, tipo, raridade e descrição ao lado dela. Na loja, clique na carta para manter a descrição aberta e mostrar o botão de ação abaixo. Use Esc, o botão direito ou clique de novo para cancelar a seleção.

Com um pacote aberto, os gambitos e coringas ficam à direita. Se o grupo estiver cheio, clique em uma carta desse grupo e em **Vender**. Depois, selecione a carta do pacote e clique em **Escolher**. Também é possível arrastar a carta do inventário para o lado do pacote para vender ou fazer o caminho inverso para escolher. A venda preserva as opções e o número de escolhas restantes.

Enquanto você tiver um coringa, ele fica fora dos sorteios da loja e dos pacotes. Se você tirar de um pacote um coringa que está na vitrine, a loja troca só a oferta correspondente, priorizando a mesma raridade. Após a venda, o coringa pode voltar a aparecer. Gambitos podem se repetir até na mesma oferta ou no mesmo pacote.

## Durante a partida

- Use um ou mais gambitos antes de mover a primeira peça. Arraste para a casa ou clique na carta e depois no alvo destacado. Esc e botão direito cancelam a mira. Um alvo inválido preserva a carta. Uma carta sem alvo funciona com um clique.
- Os coringas agem automaticamente. O limite é de cinco gambitos e cinco coringas. Gambitos podem se repetir. Coringas e tokens são únicos.
- O primeiro lance entrega o turno, salvo se houver um movimento extra legal. **Passar** encerra a vez. Peão tunado e Cavalo tunado permitem repetir a peça. Turno adicional permite mover qualquer peão. As permissões podem coexistir, com um máximo de dois lances. Dar xeque encerra a vez.
- Controle de mentes permite mover as peças do oponente na vez seguinte, incluindo a continuação opcional. O relógio cobrado é o de quem decide o lance. Ninguém pode usar gambitos nessa vez.
- Passe o mouse sobre uma peça afetada para consultar seus efeitos. Os indicadores seguem a peça durante movimentos, roques e promoções. Um alvo azul está congelado, os cantos dourados indicam Toque de Midas e o contador verde mostra os turnos de veneno restantes.
- A barra do Monitoramento mostra sua posição na parte de baixo. A marca central indica igualdade. A sugestão de Cheat ou Cara ou coroa destaca a origem e o destino no tabuleiro. O lado de erro da moeda escolhe uma alternativa de avaliação baixa. Se houver só um lance legal, a sugestão é a única jogada. Veja os [limites do motor](engine.md).

## Efeitos e decisões de balanceamento

Cada turno termina quando um lado entrega a vez. O relógio dos efeitos avança nesse momento, inclusive no turno da aplicação. Um segundo movimento durante a mesma vez não conta como turno separado.

| Efeito | Regra nesta versão |
| --- | --- |
| Veneno | A peça cai na quarta passagem de turno. Antídoto limpa o estado. |
| Vírus | Cada passagem de turno tira 1 dos 3 pontos de vida. Dose temporária cura todas as infecções e preserva o dano já sofrido. |
| Rachaduras | Cada rachadura consome 1 dos mesmos 3 pontos de vida. Terremoto atinge a área de 3 × 3 centrada na casa escolhida, inclusive aliados. |
| Rei | Não recebe dano, vírus ou veneno. Pode ser congelado. |
| Vacina e Antídoto poderoso | Curam e protegem a peça até o fim da campanha. A imunidade acompanha sua casa de origem, espelhada quando o jogador troca de cor. As demais mudanças nas peças terminam até o fim da partida. |
| Peça dourada | Rende o valor da vítima. Ouro em dobro duplica essa parcela. Prêmios por tipo de peça são somados separadamente. |
| Oferenda | Uma peça movida para uma casa sob ataque e capturada na resposta imediata rende o dobro do valor. Inclui en passant. Sacrifício necessário paga o valor da perda mesmo sem sacrifício. |
| Gambito do peão e Yin | Até o fim do turno, o peão só se move e captura em L como um cavalo, inclusive no lance extra. Não pode avançar, capturar na diagonal ou usar en passant. Ainda pode promover ao atingir a última fileira. |
| Fischer | Embaralha a fileira de peças de valor do rival, mantendo os peões nas casas originais. O lado embaralhado perde o roque. |

O valor normal é $1 para peão, $3 para cavalo ou bispo, $5 para torre e $9 para dama. Valorizar e Desvalorizar têm precedência sobre o valor inicial. Os dois coringas que vieram sem título receberam os nomes **Ouro em dobro** e **Oferenda**.

## Economia

A partida rende seu valor base mesmo em derrota. Os juros usam o saldo anterior ao pagamento, incluindo ganhos das cartas durante a partida. Cada bloco completo de $4 rende $1, até $5. A derrota custa uma vida e o Sádico paga $7. Quem terminar a última etapa com pelo menos uma vida conquista a torre, inclusive após empate ou derrota.

| Raridade | Gambito | Coringa |
| --- | ---: | ---: |
| Comum | $1 | $4 |
| Incomum | $2 | $7 |
| Raro | $5 | $10 |
| Lendário | $10 | $20 |

- A loja tem duas ofertas avulsas e um pacote de cada família. O token de espaço adiciona uma oferta. O reroll troca apenas as avulsas e volta ao preço inicial a cada visita. O token do reroll reduz cada renovação em $2.
- Um token de $10 fica disponível por ante. A mesma oferta permanece até a compra ou a troca de ante. O desconto reduz os preços dos itens pela metade, com arredondamento para cima e mínimo de $1.
- A venda rende metade do preço pago pela cópia, arredondada para baixo e com mínimo de $1. Para cartas de pacote, vale o preço individual vigente na escolha. Tokens não são revendidos.
- Os pacotes pequenos custam $4 e revelam duas opções para uma escolha. Os médios custam $6 e revelam quatro para uma escolha. Os grandes custam $8 e revelam quatro para até duas escolhas. **Pular** descarta as opções restantes. As chances dos tamanhos pequeno, médio e grande são 74%, 20% e 6%.

| Origem da carta | Comum | Incomum | Rara | Lendária |
| --- | ---: | ---: | ---: | ---: |
| Avulsa | 74% | 20% | 5% | 1% |
| Avulsa com sorte | 65,5% | 25% | 7,5% | 2% |
| Pacote | 53,5% | 30% | 12,5% | 4% |
| Pacote com sorte | 35,75% | 37,5% | 18,75% | 8% |

Os bônus de sorte e de pacote se multiplicam. As cartas comuns recebem a chance restante. Quando uma raridade se esgota, o sorteio usa os pesos relativos das demais.

## Arte e interação

Os desenhos são gerados em Lua. A inclinação, o brilho e a queima são efeitos originais em shaders do LÖVE. A opção de animações permite desligá-los. As referências de movimento foram [Defold Card Shader Sample](https://github.com/schlista/Defold-Card-Shader-Sample) e [Balatro Feel](https://github.com/mixandjam/balatro-feel). As referências de superfície foram [Card Burn Effect](https://github.com/appsoluut/defold-balatro-card-burn-effect), [perspectiva em CSS](https://github.com/suniimartens/balatro-cards-effect-css) e [sombreamento de tela](https://gist.github.com/mar1lusk1/4677e482375bff4a01956107aef35699). O filtro de tela atua apenas no cenário para preservar a nitidez do texto.
