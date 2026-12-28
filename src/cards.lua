-- Stable string IDs are shared by saves, the game rules and the network.
local Cards = {gambits={}, jokers={}, tokens={}, packs={}}
local prices = {gambit={1,2,5,10}, joker={4,7,10,20}, token={10}, pack={4,6,8}}

local function category(kind)
    local group=kind.."s"
    return function(id, rarity, name, en, desc, descEn)
        assert(not Cards[id], "Duplicate card ID: "..id)
        local card = {
            id=id, kind=kind, group=group, rarity=rarity, price=prices[kind][rarity],
            name=name, en=en, desc=desc, descEn=descEn,
        }
        Cards[id] = card
        table.insert(Cards[group],id)
        return card
    end
end

local gambit = category("gambit")
gambit("freeze",1,"Congelar","Freeze",
    "Imobilize uma peça rival no próximo turno dela.",
    "Freeze an enemy piece for its next turn.")
gambit("intangible",1,"Intangível","Intangible",
    "Atravesse uma peça neste turno. Só pode capturá-la se for rival.",
    "Move through a piece this turn. Only enemies may be captured.")
gambit("time",1,"Tempo extra","Extra time",
    "Some 1 minuto ao seu relógio.", "Add 1 minute to your clock.")
gambit("flip",1,"Cara ou coroa","Coin flip",
    "Receba uma sugestão. 50% de chance de ser o melhor lance e 50% de ser um erro.",
    "Get a hint. There is a 50% chance of the best move and a 50% chance of a mistake.")
gambit("hammer",1,"Martelada","Hammer blow",
    "Cause 1 de dano, exceto em reis. Junto com Terremoto no mesmo turno, deixa pelo menos 1 de vida.",
    "Deal 1 damage, except to kings. Combining this with Earthquake in one turn leaves at least 1 HP.")
gambit("antidote",1,"Antídoto","Antidote",
    "Remova o veneno atual de uma peça sua. Ela pode ser envenenada de novo.",
    "Clear the current poison on one of your pieces. It can be poisoned again.")
gambit("pawnLeap",2,"Gambito do peão","Pawn gambit",
    "Neste turno, um peão seu só se move e captura como cavalo.",
    "This turn, one of your pawns moves and captures only as a knight.")
gambit("cavalier",2,"A cavalheira","Royal rider",
    "Neste turno, sua dama também pode se mover como cavalo.",
    "Your queen can also move like a knight this turn.")
gambit("time2",2,"Tempo extra aprimorado+","Extra time+",
    "Some 2 minutos ao seu relógio.", "Add 2 minutes to your clock.")
gambit("cheat",2,"Cheat","Cheat",
    "Veja o melhor lance neste turno.", "See the best move this turn.")
gambit("yang",2,"Yang","Yang",
    "Neste turno, um cavalo seu pode andar e capturar como peão.",
    "This turn, one of your knights can move and capture like a pawn.")
gambit("poison",2,"Veneno","Poison",
    "Envenene uma peça. Ela cai em 4 turnos, mesmo com vida cheia. Reis são imunes.",
    "Poison a piece. It falls in 4 turns, even at full HP. Kings are immune.")
gambit("vaccine",2,"Vacina","Vaccine",
    "Cure o vírus de uma peça sua e dê imunidade ao vírus até o fim da campanha.",
    "Cure a virus on one of your pieces and grant virus immunity for the rest of the run.")
gambit("midas",2,"Toque de Midas","Midas touch",
    "Doure uma peça sua. Ela rende o valor de cada peça que capturar nesta partida.",
    "Turn one of your pieces gold. It earns the value of each piece it takes this match.")
gambit("devalue",2,"Desvalorizar","Devalue",
    "Defina o valor de uma peça em $1 nesta partida.",
    "Set a piece's value to $1 for this match.")
gambit("value",2,"Valorizar","Appreciate",
    "Defina o valor de uma peça em $9 nesta partida.",
    "Set a piece's value to $9 for this match.")
gambit("yin",3,"Yin","Yin",
    "Neste turno, um peão seu só se move em L. Ganhe $3 por captura com ele.",
    "This turn, one pawn moves only as a knight. Earn $3 per capture with it.")
gambit("mistress",3,"Amante secreta","Secret lover",
    "Neste lance, um peão seu pode se mover ou capturar como dama.",
    "For this move, one of your pawns can move or capture like a queen.")
gambit("time4",3,"Tempo extra aprimorado++","Extra time++",
    "Some 4 minutos ao seu relógio.", "Add 4 minutes to your clock.")
gambit("quake",3,"Terremoto","Earthquake",
    "Cause 2 de dano em 3 × 3, inclusive a aliados. Reis são imunes. Repetir com Terremoto ou Pandemia exige 2 rodadas, ou 3 com a cópia da Gráfica.",
    "Deal 2 damage in a 3 × 3 area, including allies. Kings are immune. Wait 2 rounds to hit again with Earthquake or Pandemic, or 3 with a Press copy.")
gambit("virus",3,"Vírus","Virus",
    "Infecte uma peça. Ela perde 1 de vida no fim de cada turno. Reis são imunes.",
    "Infect a piece. It loses 1 HP at the end of every turn. Kings are immune.")
gambit("immunity",3,"Antídoto poderoso","Potent antidote",
    "Cure o veneno de uma peça sua e dê imunidade ao veneno até o fim da campanha.",
    "Cure poison on one of your pieces and grant poison immunity for the rest of the run.")
gambit("dose",3,"Dose temporária","Temporary dose",
    "Cure o vírus de todas as peças. Elas podem ser infectadas de novo imediatamente.",
    "Cure the virus on every piece. They can be infected again immediately.")
gambit("promote",4,"Promoção forçada","Forced promotion",
    "Promova um peão seu. Escolha dama, torre, bispo ou cavalo.",
    "Promote your pawn to a queen, rook, bishop or knight.")
gambit("control",4,"Controle de mentes","Mind control",
    "Jogue o próximo turno do adversário.", "Play your opponent's next turn.")
gambit("infinity",4,"Distorção no espaço-tempo","Space-time warp",
    "Tempo infinito nesta partida. Em rede, 10 minutos sem mover resultam em derrota.",
    "Unlimited time this match. Online, 10 minutes without moving means defeat.")
gambit("pandemic",4,"Pandemia","Pandemic",
    "Infecte rivais vulneráveis em 3 × 3. Aguarde 2 rodadas para atingir a mesma peça com Pandemia ou Terremoto.",
    "Infect vulnerable enemies in a 3 × 3 area. Wait 2 rounds to hit the same piece with Pandemic or Earthquake.")

local joker = category("joker")
joker("goldQ",1,"Rainha de ouro","Golden queen",
    "Ganhe $5 por dama capturada.", "Earn $5 for every queen you capture.")
joker("goldR",1,"Torres de ouro","Golden rooks",
    "Ganhe $5 por torre capturada.", "Earn $5 for every rook you capture.")
joker("goldB",1,"Bispos de ouro","Golden bishops",
    "Ganhe $3 por bispo capturado.", "Earn $3 for every bishop you capture.")
joker("goldN",1,"Cavalos de ouro","Golden knights",
    "Ganhe $3 por cavalo capturado.", "Earn $3 for every knight you capture.")
joker("goldP",1,"Peões de ouro","Golden pawns",
    "Ganhe $1 por peão capturado.", "Earn $1 for every pawn you capture.")
joker("goldPromo",1,"Promoção dourada","Golden promotion",
    "Ganhe $5 ao promover um peão.", "Earn $5 when you promote a pawn.")
joker("doubleGold",1,"Ouro em dobro","Double gold",
    "Uma peça dourada pelo Toque de Midas rende o dobro do valor de cada peça que captura.",
    "A piece turned gold by Midas touch earns twice the value of each piece it captures.")
joker("monitor",2,"Monitoramento em tempo real","Live analysis",
    "Veja a barra de avaliação do Stockfish durante a partida.",
    "See Stockfish's evaluation bar during play.")
joker("timeBoost",2,"Reforço temporal","Time boost",
    "Comece cada partida com 1 minuto extra.", "Start each match with 1 extra minute.")
joker("strongVirus",2,"Vírus poderoso","Potent virus",
    "Ao infectar uma peça, retire 1 de vida imediatamente.",
    "When you infect a piece, it immediately loses 1 HP.")
joker("goldPoison",2,"Veneno dourado","Golden poison",
    "No fim de cada turno, ganhe $2 por peça rival envenenada.",
    "At the end of each turn, earn $2 per poisoned enemy piece.")
joker("sadist",2,"Sádico","Sadist",
    "Ganhe $7 sempre que perder uma vida.", "Earn $7 every time you lose a life.")
joker("sacrifice",2,"Oferenda","Offering",
    "Receba o dobro por sacrifício, até $6 por peça. Substitui Sacrifício necessário e divide com ele o limite de $12 por partida.",
    "Earn double for sacrifices, up to $6 per piece. Replaces Necessary sacrifice on that loss and shares its $12 match cap.")
joker("check",3,"Check valioso","Valuable check",
    "Ganhe $3 por cada um dos 3 primeiros xeques da partida.",
    "Earn $3 for each of your first 3 checks per match.")
joker("rookMan",3,"RookMan","RookMan",
    "A peça que capturar uma torre vira dama, exceto o rei.",
    "A piece that captures a rook becomes a queen, except the king.")
joker("doublePawn",3,"Peão tunado","Turbo pawn",
    "Pode mover o mesmo peão duas vezes no turno.",
    "You can move the same pawn twice in a turn.")
joker("queenKnight",3,"Cavaleira","Horsewoman",
    "Sua dama também pode se mover como cavalo.",
    "Your queen can also move like a knight.")
joker("refund",3,"Sacrifício necessário","Necessary sacrifice",
    "Receba o valor de cada peça perdida, até $6. Limite de $12 por partida com Oferenda, que tem prioridade.",
    "Earn the value of each piece lost, up to $6. Shares a $12 match cap with Offering, which takes priority.")
joker("goldVirus",3,"Vírus dourado","Golden virus",
    "Quando o vírus matar uma peça, receba o valor dela.",
    "When a virus kills a piece, earn its value.")
joker("fischer",3,"Fischer","Fischer",
    "Embaralhe as peças da última fileira rival no início da partida.",
    "Shuffle the opponent's back rank at the start of each match.")
joker("evilRook",4,"EvilRookMan","EvilRookMan",
    "Seu adversário começa a partida sem as duas torres.",
    "Your opponent starts the match without either rook.")
joker("doubleKnight",4,"Cavalo tunado","Turbo knight",
    "Pode mover o mesmo cavalo duas vezes no turno.",
    "You can move the same knight twice in a turn.")
joker("extraPawn",4,"Turno adicional","Extra turn",
    "Após mover uma peça que não seja peão, pode mover um peão.",
    "After moving a non-pawn piece, you may move a pawn.")
joker("emperor",4,"Imperador","Emperor",
    "Seu rei também pode se mover como dama.", "Your king can also move like a queen.")
joker("zombie",4,"Vírus zombie","Zombie virus",
    "O dano fatal do vírus marca a peça rival com 1 de vida. O rival tem um turno para reagir antes de ela mudar de lado.",
    "Lethal virus damage marks an enemy piece at 1 HP. The opponent gets a full turn to respond before it switches sides.")
joker("valuable",4,"Peças valiosas","Valuable pieces",
    "Todas as suas peças passam a valer $9.", "All of your pieces are worth $9.")

local registerToken = category("token")
local function token(id,name,en,desc,descEn)
    local t=registerToken(id,1,name,en,desc,descEn)
    t.base,t.level=id,1
end
local function upgrade(id,desc,descEn)
    local original=Cards[id]
    local t=registerToken(id.."2",1,original.name.." II",original.en.." II",desc,descEn)
    t.base,t.level=id,2
    original.upgrade=t.id
end
token("space","Token de espaço","Space token",
    "A loja oferece uma carta a mais.", "The shop offers one more card.")
token("reroll","Token do reroll","Reroll token",
    "Cada reroll custa $2 a menos.", "Each reroll costs $2 less.")
token("discount","Token do desconto","Discount token",
    "Itens da loja custam metade do preço, arredondado para cima.",
    "Shop items cost half price, rounded up.")
token("luck","Token da sorte","Luck token",
    "Chances maiores para incomuns (+25%), raros (+50%) e lendários (+100%).",
    "Higher odds for uncommon (+25%), rare (+50%) and legendary (+100%) cards.")
token("falseBottom","Fundo Falso","False Bottom",
    "Revele mais uma opção em cada pacote comprado. A quantidade que pode levar é a mesma.",
    "Reveal one more option in each purchased pack. You keep the same number of picks.")
token("royalMail","Correio Real","Royal Mail",
    "Recompre o último gambito que usou na partida anterior pelo preço atual da loja.",
    "Buy back the last gambit you used in the previous game at the current shop price.")
token("hourglass","Ampulheta da Vitrine","Shop Hourglass",
    "A cada nova visita, a carta reservada fica $1 mais barata. Preço mínimo de $1.",
    "Your reserved card costs $1 less with each new visit. Minimum price $1.")
token("counteroffer","Contraproposta","Counteroffer",
    "Uma vez por visita, troque grátis uma avulsa sem reserva por outra da mesma família e raridade.",
    "Once per visit, replace an unreserved single with another of the same family and rarity for free.")

upgrade("space","Mais uma avulsa. A loja oferece 4 cartas no total.",
    "One more single. The shop now offers 4 cards in total.")
upgrade("reroll","Economize mais $2 por reroll. Desconto total de $4, com preço mínimo de $1.",
    "Save another $2 per reroll. Total discount $4, minimum price $1.")
upgrade("discount","Aplique metade do preço outra vez. Os itens custam um quarto do preço, arredondado para cima.",
    "Halve prices again. Items cost a quarter of their original price, rounded up.")
upgrade("luck","Bônus totais de chance para incomuns (+50%), raros (+100%) e lendários (+200%).",
    "Total odds bonuses for uncommon (+50%), rare (+100%) and legendary (+200%) cards.")
upgrade("falseBottom","Revele 2 opções extras por pacote comprado. A quantidade que pode levar é a mesma.",
    "Reveal 2 extra options in each purchased pack. You keep the same number of picks.")
upgrade("royalMail","Recompre os 2 últimos gambitos que usou na partida anterior pelos preços atuais da loja.",
    "Buy back the last 2 gambits you used in the previous game at current shop prices.")
upgrade("hourglass","A cada nova visita, a carta reservada fica $2 mais barata. Preço mínimo de $1.",
    "Your reserved card costs $2 less with each new visit. Minimum price $1.")
upgrade("counteroffer","Duas vezes por visita, troque grátis uma avulsa sem reserva por outra da mesma família e raridade.",
    "Twice per visit, replace an unreserved single with another of the same family and rarity for free.")

local pack = category("pack")
for _,group in ipairs({"gambits","jokers"}) do
    local family = group=="gambits" and "gambitos" or "coringas"
    local familyEn = group=="gambits" and "gambit" or "joker"
    for size,title in ipairs({"pequeno","médio","grande"}) do
        local count, picks = size==1 and 2 or 4, size==3 and 2 or 1
        local labelEn = ({"Small","Medium","Large"})[size]
        local card = pack(group..size,size,"Pacote "..title.." de "..family,
            labelEn.." "..familyEn.." pack",
            "Revele "..count.." "..family.." e escolha até "..picks..".",
            "Reveal "..count.." "..group.." and pick up to "..picks..".")
        card.family,card.size,card.count,card.picks = group,size,count,picks
    end
end

require("src.expansion")(gambit,joker)
-- Short codes are shared by the move log and the illustrated guide.
joker("battery",4,"Bateria Imperial","Imperial Battery",
    "Suas torres capturam e dão xeque através de uma peça. Após disparar, a torre não se move no seu próximo turno.",
    "Your rooks can capture and check through one piece. After firing, that rook cannot move on your next turn.").shortCode="C1"
joker("phalanx",4,"A Falange","The Phalanx",
    "Peões lado a lado podem avançar ou capturar nas três casas à frente. Promoção normal.",
    "Side-by-side pawns can move or capture on any of the three squares ahead. Normal promotion.").shortCode="C2"
joker("press",4,"Gráfica Clandestina","Underground Press",
    "Copie o primeiro gambito pago incomum ou raro usado. Chega no próximo turno se houver vaga e dura esta partida.",
    "Copy the first paid uncommon or rare gambit used. Arrives next turn if space permits. Expires after this match.").shortCode="C3"
joker("phoenix",4,"Fênix","Phoenix",
    "Sua dama capturada renasce no início do seu segundo turno se a origem estiver livre e segura, sem outra dama nem xeque imediato. Uma tentativa.",
    "Your captured queen returns on your second turn if her home is empty and safe, without another queen or immediate check. One attempt.").shortCode="C4"
joker("tripleCrown",4,"Tríplice Coroa","Triple Crown",
    "Ao rocar, ganhe $8 no Rapid, um gambito raro grátis no Blitz se houver vaga, ou 90 s no Bullet.",
    "Castle for $8 in Rapid, a free rare gambit in Blitz if space permits, or 90s in Bullet.").shortCode="C5"
gambit("compass",4,"Rosa dos Ventos","Compass Rose",
    "Gire uma área de 3 × 3 em 90° para um dos lados. Sem reis, promoção ou xeque. Encerra a vez.",
    "Rotate a 3 × 3 area by 90° either way. No kings, promotion or check. Ends your turn.").shortCode="G1"
gambit("council",4,"Conselho de Guerra","War Council",
    "Troque sua dama por uma torre e coloque um bispo e um cavalo nas casas vizinhas livres. Sem xeque. Encerra a vez.",
    "Replace your queen with a rook and place a bishop and knight on empty adjacent squares. No check. Ends your turn.").shortCode="G2"
gambit("ultimatum",4,"Ultimato","Ultimatum",
    "Marque dois rivais móveis, exceto o rei. Quem ficar parado na próxima vez sofre 3 de dano. Encerra sua vez. Sem Controle de mentes.",
    "Mark two mobile enemies except the king. Each takes 3 damage unless moved next turn. Ends your turn. No Mind control.").shortCode="G3"
gambit("wormhole",4,"Buraco de Minhoca","Wormhole",
    "Ligue duas casas vazias em metades opostas por 3 rodadas. Exceto reis e peões, ambos podem atravessar sem captura ou xeque e encerrar a vez.",
    "Link empty squares in opposite halves for 3 rounds. Both sides may cross, except kings and pawns. No captures or checks. Crossing ends the turn.").shortCode="G4"
gambit("grimoire",4,"Livro Proibido","Forbidden Book",
    "Escolha um gambito raro ou um comum e um incomum. Use antes de mover. As cópias expiram nesta vez. O relógio continua.",
    "Pick one rare or one common plus one uncommon gambit. Use before moving. Copies expire this turn. The clock keeps running.").shortCode="G5"
return Cards
