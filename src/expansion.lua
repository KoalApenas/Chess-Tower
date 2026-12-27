-- Stable IDs match the review catalog. C06 was excluded.
return function(gambit,joker)
    gambit("G01",1,"Passo de Caranguejo","Crab Step",
        "Deslize um peão da fileira inicial uma casa para o lado, sem capturar.",
        "Slide a pawn on its starting rank one square sideways without capturing.")
    gambit("G02",1,"Meia-Volta","About Face",
        "Recue um peão uma casa vazia. Não pode voltar à fileira inicial.",
        "Move a pawn one empty square back, without returning to its starting rank.")
    gambit("G03",1,"Desvio","Detour",
        "Avance um peão na diagonal para uma casa vazia, sem promover.",
        "Advance a pawn diagonally onto an empty square without promoting.")
    gambit("G04",1,"Escudeiro","Squire",
        "Mova um cavalo como rei para uma casa vazia ao lado do seu rei.",
        "Move a knight one king step to an empty square beside your king.")
    gambit("G05",1,"Torre Torta","Crooked Rook",
        "Uma torre pode dar um passo diagonal sem capturar.",
        "A rook may take one diagonal step without capturing.")
    gambit("G06",1,"Troca de Tinta","Fresh Paint",
        "Mova um bispo uma casa horizontalmente sem capturar e troque a cor das suas diagonais.",
        "Move a bishop one empty square sideways to change its color complex.")
    gambit("G07",1,"Marcha Ré","Reverse Gear",
        "Salte com um cavalo duas casas para trás na mesma coluna, sem capturar.",
        "Jump a knight two squares straight back without capturing.")
    gambit("G08",1,"Fio da Navalha","Razor's Edge",
        "Se o peão escolhido capturar uma peça de maior valor neste lance, ganhe 25 s.",
        "If the chosen pawn captures a more valuable piece this move, gain 25s.")
    gambit("G09",1,"Remendo","Patch",
        "Cure 1 de dano de uma peça sua ou proteja uma peça saudável contra 1 de dano. Não acumula. Exceto rei.",
        "Heal 1 damage or shield a healthy ally against 1 damage. Does not stack. Excludes kings.")
    gambit("G10",1,"Pedra no Sapato","Pebble",
        "Um peão rival na fileira inicial perde o avanço de duas casas nesta partida.",
        "Remove the double advance of an enemy pawn on its starting rank for this match.")
    gambit("G11",1,"Fumaça","Smoke",
        "No próximo turno rival, uma torre ou bispo inimigo só pode andar até três casas. Continua defendendo a linha toda.",
        "Limit an enemy rook or bishop to three squares next turn. It still guards its full line.")
    gambit("G12",1,"Sentinela","Sentry",
        "Escolha uma casa vazia. Veja quem a ataca dos dois lados por três turnos seus.",
        "Pick an empty square. See all pieces attacking it for three of your turns.")
    gambit("G13",1,"Casa de Fuga","Escape Square",
        "Simule um lance para ver as fugas legais do rei rival. Depois faça seu lance real.",
        "Preview a move to reveal legal enemy king escapes. Then play your actual move.")
    gambit("G14",1,"Raio X","X-Ray",
        "Revele as peças de ambos os lados cravadas ao próprio rei neste turno.",
        "Reveal pieces pinned to their king on both sides this turn.")
    gambit("G15",1,"Pacto de Silêncio","Vow of Silence",
        "Termine sem capturar nem dar xeque, com um cavalo no centro, para receber $3. Um pagamento por partida.",
        "End without capture or check and with a knight in the center. Earn $3 once per match.")
    gambit("G16",1,"Isca","Bait",
        "Ganhe 35 s se o rival capturar o peão marcado em um dos próximos dois turnos dele.",
        "Gain 35s if the opponent takes this pawn on either of their next two turns.")
    gambit("G17",1,"Pedágio","Toll",
        "Marque uma casa central por três turnos rivais. A primeira visita inimiga custa até 15 s, preservando 1 s.",
        "Mark a center square for three enemy turns. First enemy landing costs up to 15s, leaving at least 1s.")
    gambit("G18",1,"Alfinete","Pinprick",
        "Cause 1 de dano a uma peça rival cravada ao rei ou 2 se já estiver ferida.",
        "Deal 1 damage to an enemy pinned to its king, or 2 if already hurt.")
    gambit("G19",1,"Queima de Arquivo","Paper Trail",
        "Descarte outro gambito pago e receba dois comuns diferentes de movimento. Não podem ser vendidos ou trocados.",
        "Discard another paid gambit for two distinct common movement cards. No resale or exchange.")
    gambit("G20",1,"Correio Expresso","Express Mail",
        "Troque outro gambito comum pago por um entre três comuns diferentes.",
        "Exchange another paid common gambit for one of three different commons.")
    gambit("G21",2,"Cotovelo","Elbow",
        "Uma torre pode andar até duas casas em linha reta e uma perpendicular. Caminho livre. Captura só no destino.",
        "A rook may travel up to two straight, then one perpendicular. Clear path. Capture only on landing.")
    gambit("G22",2,"Salto de Fé","Leap of Faith",
        "Um bispo pode saltar um aliado na diagonal e cair logo depois dele, inclusive capturando.",
        "A bishop may jump one ally and land immediately beyond it, even to capture.")
    gambit("G23",2,"Carga de Cavalaria","Cavalry Charge",
        "Um cavalo pode saltar em L de 3 × 1, inclusive capturando.",
        "A knight may jump in a 3 × 1 L, even to capture.")
    gambit("G24",2,"Encruzilhada","Crossroads",
        "Escolha uma torre e mova-a para o bispo aliado na mesma fileira sem obstáculos. Eles trocam de lugar.",
        "Select a rook, then move onto a friendly bishop on the same clear rank to swap them.")
    gambit("G25",2,"Porta dos Fundos","Back Door",
        "Mova uma torre de uma ponta da fileira à outra, de a para h ou vice-versa. Destino vazio. Perde o roque.",
        "Warp a rook between the a and h files on the same rank. Empty destination. Loses castling rights.")
    gambit("G26",2,"Preço do Salto","Price of Flight",
        "Um peão saudável pode saltar duas casas à frente por 1 de dano. Sem captura, promoção ou en passant.",
        "A healthy pawn may leap two squares forward for 1 damage. No capture, promotion or en passant.")
    gambit("G27",2,"Cavalo de Troia","Trojan Horse",
        "Marque um peão seu por dois turnos rivais. Quem o capturar sofre 2 de dano. Reis são imunes.",
        "Mark your pawn for two enemy turns. Whoever takes it suffers 2 damage. Kings are immune.")
    gambit("G28",2,"Toque de Recolher","Curfew",
        "Escolha uma coluna. No próximo turno, os peões rivais nela não podem avançar em linha reta. Podem capturar.",
        "Choose a file. Enemy pawns there cannot advance straight next turn. Captures remain legal.")
    gambit("G29",2,"Moeda de Prata","Silver Coin",
        "Aposte $2. Capture com bispo ou cavalo neste lance para recuperar a aposta e ganhar um gambito incomum de movimento.",
        "Bet $2. Capture with a knight or bishop this move to get your bet back and an uncommon movement gambit.")
    gambit("G30",2,"Último Pedido","Last Wish",
        "Reutilize um gambito comum de movimento já gasto nesta partida. Escolha um novo alvo.",
        "Replay one spent common movement gambit this match with a new target.")
    gambit("G31",3,"Ponte Levadiça","Drawbridge",
        "Escolha uma torre. Troque seu rei com ela em linha reta, até 5 casas livres de ataques, fora de xeque. Perde o roque.",
        "Select a rook. Swap your king with it along a clear line of up to 5 safe squares. No check or castling rights after.")
    gambit("G32",3,"Gêmeos","Twins",
        "Marque um peão e avance o vizinho da mesma fileira. Os dois andam uma casa. Sem captura, promoção ou xeque no primeiro avanço.",
        "Mark a pawn and push a neighboring pawn on the same rank. Both advance one. No captures, promotions or first-step check.")
    gambit("G33",3,"Sombra da Dama","Queen's Shadow",
        "Jogue como dama com uma torre ou bispo neste lance. A peça fica congelada no seu próximo turno.",
        "Move a rook or bishop like a queen this move. It freezes on your next turn.")
    gambit("G34",3,"Coroa de Papel","Paper Crown",
        "Mova uma torre sobre um peão seu na metade rival. Sacrifique a torre sem prêmio para promover a dama. Sem dar xeque. Encerra a vez.",
        "Move a rook onto your pawn on the enemy half. Trade the rook without a reward to queen the pawn. Cannot give check. Ends your turn.")
    gambit("G35",3,"Rota de Fuga","Escape Route",
        "Transfira um bispo ou cavalo seu para uma casa vazia da sua primeira fileira. Encerra a vez.",
        "Move a bishop or knight to an empty square of your back rank. Ends your turn.")
    joker("C01",1,"Fianqueto","Fianchetto",
        "Cada bispo original que chegar a b2 ou g2 (b7 ou g7 de pretas) rende 30 s uma vez.",
        "Each original bishop earns 30s once on reaching b2 or g2 (b7 or g7 for Black).")
    joker("C02",1,"Casa Alugada","Rent Control",
        "Comece o turno com um cavalo no centro para ganhar $1 por casa inédita, até $3 por partida.",
        "Start a turn with a knight in the center to earn $1 per new square, up to $3 per match.")
    joker("C03",1,"Porteiro","Doorman",
        "No turno após o roque, a torre do roque pode dar um passo diagonal sem capturar.",
        "On the turn after castling, the castling rook may step diagonally without capturing.")
    joker("C04",1,"Linha de Frente","Front Line",
        "Alinhe dois peões lado a lado fora da fileira inicial. Desconto de $2 na próxima loja inteira até o reroll.",
        "Line up two pawns side by side off their starting rank. Save $2 on each item next visit until you reroll.")
    joker("C05",1,"Passaporte","Passport",
        "O primeiro peão a terminar um turno na sexta fileira (terceira de pretas) ganha um avanço diagonal sem captura nem promoção.",
        "Your first pawn to end a turn on rank six (three for Black) gets one diagonal advance without capture or promotion.")
    joker("C07",1,"Invasora","Invader",
        "Termine um turno com uma torre na fileira 7 (2 de pretas) e ganhe $2. Uma vez por partida.",
        "End a turn with a rook on rank 7 (2 for Black) to earn $2. Once per match.")
    joker("C08",1,"Ala Fechada","Closed Wing",
        "Com os peões a e h na posição inicial, seus cavalos na primeira fileira podem avançar uma casa sem capturar.",
        "With your a- and h-pawns at home, your back-rank knights can step forward without capturing.")
    joker("C09",1,"Coragem","Courage",
        "Toda captura com o rei cura 1 de dano dos aliados ao redor dele.",
        "Every king capture heals 1 damage on each adjacent ally.")
    joker("C10",1,"Tira-Teima","Second Opinion",
        "Ao selecionar uma peça, veja os destinos onde o rival pode capturá-la na resposta imediata. Vale a partida toda.",
        "When selecting a piece, see destinations where the opponent could capture it on their first reply. Active all match.")
    joker("C11",1,"Sem Pressa","Take Your Time",
        "Passe os 5 primeiros turnos sem mover a dama. Poupe $2 no primeiro reroll da próxima loja.",
        "Leave your queen unmoved for 5 turns. Save $2 on the first reroll next visit.")
    joker("C12",1,"Revezamento","Relay",
        "Comece 4 turnos seguidos movendo peças diferentes e ganhe 40 s. Uma vez por partida.",
        "Start 4 turns in a row by moving different pieces. Gain 40s once per match.")
    joker("C13",1,"Devolução","Return Fire",
        "A primeira recaptura imediata na mesma casa rende 15 s, ou 25 s se perdeu um peão.",
        "Your first immediate recapture on the same square earns 15s, or 25s if you lost a pawn.")
    joker("C14",1,"Bicolor","Two Tones",
        "Se cada bispo original capturar ao menos uma peça, ganhe um gambito comum grátis. Uma vez por partida.",
        "Get a free common gambit when both original bishops have made a capture. Once per match.")
    joker("C15",1,"Fotografia","Photograph",
        "Ganhe $5 no primeiro garfo de cavalo contra ao menos duas peças rivais que não sejam peões.",
        "Earn $5 on your first knight fork against two or more enemy non-pawns.")
    joker("C16",1,"Mochila Leve","Travel Light",
        "Termine com até dois gambitos para trocar uma opção comum do próximo pacote de gambitos por outro comum.",
        "Finish with at most two gambits to replace a common in the next gambit pack with a different common.")
    joker("C17",1,"Ponta de Lança","Spearhead",
        "Uma vez por partida, um peão passado na metade rival pode andar uma casa para o lado sem capturar.",
        "Once per match, a passed pawn on the enemy half may step sideways without capturing.")
    joker("C18",1,"Caderneta","Stamp Book",
        "A primeira compra de cada visita rende um carimbo. Três carimbos dão $2 de desconto na loja toda.",
        "Get a stamp for the first purchase each visit. Three stamps give $2 off every item.")
    joker("C19",1,"Sangue Frio","Cold Blood",
        "Na primeira vez com 10 s ou menos, ganhe 8 s por gambito na mão, até 40 s.",
        "The first time you reach 10s or less, gain 8s per gambit in hand, up to 40s.")
    joker("C20",1,"Espelho Quebrado","Broken Mirror",
        "Se as damas originais forem capturadas em turnos seguidos, troque sem custo uma carta na próxima loja por outra aleatória da mesma família e raridade.",
        "If both original queens are captured on consecutive turns, swap a card for a random one of the same family and rarity for free next visit.")
    joker("C21",2,"Casa Forte","Outpost",
        "Um cavalo protegido por peão na metade rival pode saltar 2 casas na horizontal, inclusive capturando. Uma vez por partida.",
        "Once per match, a knight on the enemy half defended by a pawn may jump two squares sideways, even to capture.")
    joker("C22",2,"A Torre e o Sino","The Rook and the Bell",
        "Com as torres conectadas, uma nas fileiras 2 a 7 pode trocar de lugar com o peão aliado logo à frente. Uma vez por partida.",
        "When two rooks see each other, one on ranks 2 to 7 can swap with the friendly pawn immediately ahead. Once per match.")
    joker("C23",2,"Viúva","Widow",
        "Quando um bispo original cair, o outro ganha um passo ortogonal, inclusive com captura.",
        "When an original bishop falls, the survivor gains one orthogonal step, even to capture.")
    joker("C24",2,"Cavalo de Reserva","Spare Knight",
        "Quando o rival capturar seu primeiro cavalo original, receba Gambito do peão. Mão cheia rende 15 s.",
        "The first time an original knight of yours is captured, get Pawn gambit or 15s with a full hand.")
    joker("C25",2,"Estilhaço","Shrapnel",
        "A primeira peça a capturar uma das suas torres originais sofre 2 de dano. Reis são imunes.",
        "The first piece to take one of your original rooks takes 2 damage. Kings are immune.")
    joker("C26",2,"Contra-Ataque","Counterattack",
        "Na primeira vez que sair do xeque capturando o atacante, ganhe 30 s e recupere um gambito comum usado, se possível.",
        "The first time you take a piece checking your king, gain 30s and recover a spent common gambit if possible.")
    joker("C27",2,"Relógio de Bolso","Pocket Watch",
        "Guarde até 30 s do tempo restante para a próxima partida. Tempo infinito não acumula.",
        "Carry up to 30s of unused time into the next match. Infinite time cannot be banked.")
    joker("C28",2,"Colecionador","Collector",
        "Use três gambitos diferentes na mesma partida e escolha um entre dois incomuns grátis na próxima loja.",
        "Use three distinct gambits in a match. Pick one of two free uncommon gambits next visit.")
    joker("C29",2,"Bazar Noturno","Night Market",
        "Uma vez por loja, troque uma avulsa sem reserva por uma da outra família e mesma raridade, até rara. O preço muda.",
        "Once per visit, switch an unreserved single to the other family at the same rarity, up to rare. Price changes.")
    joker("C30",2,"Enxadrista de Café","Café Player",
        "Ao pular um pacote sem escolher cartas, recupere metade do preço pago, arredondada para baixo. Uma vez por loja.",
        "Skip an untouched pack to recover half its price, rounded down. Once per visit.")
    joker("C31",3,"Sucessão","Succession",
        "Após perder a dama original, o primeiro peão a atingir a sexta fileira (terceira de pretas) pode promover à peça de sua escolha.",
        "After losing your original queen, your first pawn to reach rank six (three for Black) may promote to a piece of your choice.")
    joker("C32",3,"Bispo Herege","Heretic Bishop",
        "Uma vez por partida, um bispo pode atravessar uma borda lateral e continuar a diagonal do lado oposto, inclusive capturando.",
        "Once per match, a bishop may cross a side edge and continue diagonally on the other side, even to capture.")
    joker("C33",3,"Relíquia","Relic",
        "Ao capturar uma peça maior, copie o movimento dela na próxima vez. Uma vez por jogo. Exclui reis e vítimas peões. A cópia não promove.",
        "Copy the first higher-value piece you capture for one move next turn. Excludes kings and pawn victims. The copied move cannot promote.")
    joker("C34",3,"Fundição","Foundry",
        "Uma vez por ante, funda dois gambitos pagos de mesma raridade e escolha um entre três do nível seguinte. Aceita comuns e incomuns.",
        "Once per ante, fuse two paid gambits of equal rarity. Pick one of three from the next tier. Accepts commons and uncommons.")
    joker("C35",3,"Quatro Cantos","Four Corners",
        "Termine um turno com presença nos quatro quadrantes de 4 × 4 e ganhe um gambito raro grátis. Uma vez por partida.",
        "End a turn with a piece in each 4 × 4 quadrant to earn a free rare gambit. Once per match.")
end
