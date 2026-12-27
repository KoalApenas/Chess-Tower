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
    "Cause 1 rachadura em uma peça. Com 3, ela cai.",
    "Crack a piece once. Three cracks destroy it.")
gambit("antidote",1,"Antídoto","Antidote",
    "Remova o veneno de uma peça sua.", "Cure one of your poisoned pieces.")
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
    "Envenene uma peça. Ela cai em 4 turnos. Reis são imunes.",
    "Poison a piece. It falls after 4 turns. Kings are immune.")
gambit("vaccine",2,"Vacina","Vaccine",
    "Dê imunidade ao vírus a uma peça sua até o fim da campanha.",
    "Make one of your pieces immune to viruses for the rest of the run.")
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
    "Neste turno, mova um peão seu como uma dama.",
    "Move one of your pawns like a queen this turn.")
gambit("time4",3,"Tempo extra aprimorado++","Extra time++",
    "Some 4 minutos ao seu relógio.", "Add 4 minutes to your clock.")
gambit("quake",3,"Terremoto","Earthquake",
    "Cause 2 rachaduras em cada peça numa área de 3 × 3 casas.",
    "Inflict 2 cracks on each piece in a 3 × 3 area.")
gambit("virus",3,"Vírus","Virus",
    "Infecte uma peça. Ela perde 1 de vida por turno. Reis são imunes.",
    "Infect a piece. It loses 1 HP per turn. Kings are immune.")
gambit("immunity",3,"Antídoto poderoso","Potent antidote",
    "Dê imunidade ao veneno a uma peça sua até o fim da campanha.",
    "Make one of your pieces immune to poison for the rest of the run.")
gambit("dose",3,"Dose temporária","Temporary dose",
    "Cure o vírus em todas as peças, sem dar imunidade.",
    "Cure every infected piece without granting immunity.")
gambit("promote",4,"Promoção forçada","Forced promotion",
    "Promova um peão seu. Escolha dama, torre, bispo ou cavalo.",
    "Promote your pawn to a queen, rook, bishop or knight.")
gambit("control",4,"Controle de mentes","Mind control",
    "Jogue o próximo turno do adversário.", "Play your opponent's next turn.")
gambit("infinity",4,"Distorção no espaço-tempo","Space-time warp",
    "Tempo infinito nesta partida. Em rede, 10 minutos sem mover resultam em derrota.",
    "Unlimited time this match. Online, 10 minutes without moving means defeat.")
gambit("pandemic",4,"Pandemia","Pandemic",
    "Infecte as peças rivais vulneráveis ao vírus em uma área de 3 × 3 casas.",
    "Infect vulnerable enemy pieces in a 3 × 3 area.")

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
    "Suas peças douradas rendem o dobro.", "Your golden pieces pay twice as much.")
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
    "Peças rivais mortas pelo vírus passam para o seu lado.",
    "Enemy pieces killed by a virus join your side.")
joker("valuable",4,"Peças valiosas","Valuable pieces",
    "Todas as suas peças passam a valer $9.", "All of your pieces are worth $9.")

local token = category("token")
token("space",1,"Token de espaço","Space token",
    "A loja oferece uma carta a mais.", "The shop offers one more card.")
token("reroll",1,"Token do reroll","Reroll token",
    "Cada reroll custa $2 a menos.", "Each reroll costs $2 less.")
token("discount",1,"Token do desconto","Discount token",
    "Itens da loja custam metade do preço, arredondado para cima.",
    "Shop items cost half price, rounded up.")
token("luck",1,"Token da sorte","Luck token",
    "Chances maiores para incomuns (+25%), raros (+50%) e lendários (+100%).",
    "Higher odds for uncommon (+25%), rare (+50%) and legendary (+100%) cards.")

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
return Cards
