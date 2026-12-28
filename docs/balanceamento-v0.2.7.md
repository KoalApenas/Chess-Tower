# Mudanças da versão 0.2.7

## Chess Tower v0.2.7 · Um turno para reagir

Baixe **Chess-Tower-v0.2.7-win64.zip**, extraia a pasta inteira e abra **Chess Tower.exe**. LÖVE 11.5 e Stockfish 19 estão incluídos. Para jogar online, atualize os dois clientes e o servidor para a v0.2.7.

### Combate

- **Vírus zombie** deixa a peça rival com 1 de vida e uma marca **Z** quando o dano viral seria fatal. O dono recebe um turno completo para reagir. Isso vale para Vírus, Vírus poderoso e Pandemia, inclusive se a infecção chegou a 1 de vida por Terremoto ou Martelada.
- A marca acompanha a peça mesmo quando ela muda de casa. A captura elimina a marca. Dose temporária cancela todas as infecções e permite reinfecção. Vacina cura e protege a peça. Remendo adia a conversão ao recuperar vida.
- A conversão ocorre no início de um turno do defensor, depois da oportunidade de resposta. Um lance extra não consome outro turno. Controle de mentes não pode gastar a resposta do dono.
- O jogo verifica as conversões uma a uma, incluindo os ataques de peças paradas. Se faltar uma jogada legal de defesa, a conversão espera outra rodada. As recompensas por perda ou morte viral só entram quando a peça cai de fato.
- A posição, a vida, as marcas e os prazos permanecem ao salvar e retomar. O servidor e os clientes aplicam a mesma regra pelo **protocolo 8**. Versões anteriores são incompatíveis em rede.

### Loja e interface

- Dentro de um pacote de gambitos, a loja prioriza cartas diferentes na raridade sorteada. Uma repetição só ocorre quando as alternativas elegíveis dessa raridade acabam. É possível acumular cópias na mão, nas avulsas e entre pacotes.
- A troca de uma opção comum lembra a primeira carta escolhida, inclusive após vendê-la e retomar a loja. Continuam valendo a garantia de lendária e o limite de revenda pelo preço pago.
- O painel de detalhes ganhou textos maiores e mantém as alternativas visíveis. RookMan e Torres de ouro avisam quando EvilRookMan elimina os alvos. As dicas em português e inglês explicam veneno, vírus, cura, imunidade e a próxima perda de vida.
- O menu explica as três partidas por ante e as três vidas. O histórico mostra a origem dos avanços diagonais de A Falange e agrupa movimentos extras do mesmo lado com setas.
- O resultado offline e no treino mostra o tempo usado pelo jogador nas rodadas 1–10, 11–30 e 31 em diante. Os totais ficam no computador. Rapid, Blitz e Bullet continuam com 10, 5 e 2 minutos. Juros, preços, pesos de evolução e raridades permanecem iguais.

### Validação em ambiente privado

- Em 122 posições de abertura nas duas cores, a conversão imediata permitia mate em 102. Limitar a uma por rodada ainda permitia 62. A v0.2.7 não permitiu mate imediato em nenhuma das 122 posições.
- Em 36.000 pacotes de gambitos, o total com repetições caiu de 3.573 para zero. Nos 72.000 pacotes de ambas as famílias, nenhuma revenda imediata superou o preço pago.
- 120 campanhas automatizadas com compras reais da loja, mais 12 campanhas de regressão com 599 retomadas. Testamos 132 cartas, 16 tokens, Stockfish, clientes TCP, salvamento e interface em sete resoluções.
- **Ponto de atenção**. Com a cópia da Gráfica, mudar o centro do segundo Terremoto derrubou a dama em 20 de 20 posições dirigidas. Mantivemos a espera de três rodadas. Esses ensaios não estimam a frequência do ataque em partidas comuns.

![Aviso de conversão na dama de d8](conversao-v0.2.7.png)

## Como os resultados foram medidos

### Aberturas e defesa

Cada cor atacou uma vez na posição inicial com Terremoto e Vírus, depois de cada um dos 20 movimentos iniciais do adversário com a mesma dupla, e depois das 20 respostas à abertura com Vírus ou Pandemia. Os dois coringas eram Vírus poderoso e Vírus zombie. No ensaio espelhado, as pretas iniciaram a sequência correspondente. As posições foram preparadas para estudar a mecânica.

| Posições com algum mate no lance crítico | Imediata | Uma por rodada | Com resposta |
|---|---:|---:|---:|
| Terremoto e Vírus, 42 posições | 30 | 30 | 0 |
| Vírus, 40 posições | 32 | 32 | 0 |
| Pandemia, 40 posições | 40 | 0 | 0 |
| **Total** | **102** | **62** | **0** |

O teste percorreu todos os lances legais do ataque, incluindo promoções. No controle imediato, por exemplo, após Pandemia em d8 e 1.d4 f5, tanto a promoção em dama como a promoção em torre davam mate em f8. A v0.2.7 impediu a conversão prematura. Avaliamos 3.080 lances nessa versão. O teste continuou com um lance de abertura definido por linha e escolhas do motor até a primeira resolução e a resposta. Nesse ponto houve de 1 a 26 lances legais por posição, média de 4,54. Uma defesa disponível não garante igualdade de material nem vitória.

Também testamos a ordem inversa, duas Marteladas, escudo, imunidade permanente, cura em área, reinfecção, dupla jogada, controle, captura, movimento da peça marcada e conversão de várias peças. O teste de rede comparou FEN, relógios, turno, efeitos e resultado a cada ação de cinco cenários espelhados com dois clientes e o árbitro TCP.

### Economia

![Seis cartas e painel de detalhes em 880 px](pacote-v0.2.7.png)

Usamos as sementes 60001 a 62000 em cada combinação de tamanho, família e configuração da loja. O controle usou a loja da v0.2.6. Em ambos os casos, as duas famílias somaram 72 mil pacotes. Os totais de cada raridade coincidiram nas 36 combinações. Alternamos a ordem e o critério de escolha, vendemos parte do pacote grande, restauramos a loja e verificamos o preço normal após avançar uma partida simulada.

| Pacotes de gambitos | v0.2.6 | v0.2.7 |
|---|---:|---:|
| Opções distintas somadas por pacote | 128.306 | 132.000 |
| Pacotes com repetição | 3.573 | 0 |
| Cartas mantidas pelo perfil | 34.675 | 34.959 |
| Escolhas não aproveitadas | 27,76% | 27,17% |
| Custo líquido por carta mantida | $4,13 | $4,11 |

O perfil do colecionador conserva gambitos que sabe usar e vende ou pula as demais opções. A taxa usa 48 mil escolhas possíveis, incluindo as segundas escolhas dos pacotes grandes. O custo considera o preço dos pacotes menos a revenda e o reembolso. Manter uma carta não implica que ela foi jogada.

### Frequência em campanha

Em 120 campanhas offline, o perfil priorizou comprar e guardar as cartas virais sem inserir cartas, alterar o saldo ou forçar ofertas. Foram 1.440 partidas, 1.320 visitas e 1.514 pacotes. Na semente 270046, o perfil encontrou Vírus poderoso, Vírus zombie e Vírus em três pacotes de $4, $4 e $6. O conjunto ficou completo antes do Bullet do ante 4. O gasto total da campanha até a compra foi $54. As combinações completas com Pandemia, Terremoto ou duas Marteladas não apareceram nessa amostra. Os resultados dependem da estratégia de compras.

### Segundo Terremoto

Em dez pares de aberturas com cores invertidas, o segundo ataque partiu do mesmo estado salvo em cada comparação. A dama tinha saído da área original. Repetindo o centro, a dama sobreviveu aos 20 impactos e o atacante venceu 17 partidas. Escolhendo o centro de maior ganho material líquido, a dama caiu nos 20 impactos e o atacante venceu as 20 partidas. As perdas líquidas médias foram 6,75 e 12,50 pontos de material. O efeito é forte mesmo com a espera da Gráfica Clandestina.

### Limites e reprodução

Os testes usaram relógio programado a 100× em uma área de trabalho isolada e sem áudio. O tempo real depende da busca. As três séries de campanhas rodaram a 86,60×, 73,10× e 72,58×, incluindo a comparação de centros na primeira série. A força foi limitada por nós, sem aferição de Elo. O tempo programado das simulações não mede a velocidade de jogadores humanos. O resumo local permite observar o uso real do relógio nas próximas partidas sem transmitir dados.

[Registros de teste](https://github.com/KoalApenas/Chess-Tower/tree/v0.2.7/playtests/v0.2.7) · [Como reproduzir no laboratório](https://github.com/KoalApenas/Chess-Tower/tree/v0.2.7/lab) · [Plano da versão anterior](https://github.com/KoalApenas/Chess-Tower/blob/v0.2.7/playtests/v0.2.6/PLANO-POS-RELEASE.md)
