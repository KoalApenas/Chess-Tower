local Run = require("src.run")
local Chess = require("src.chess")
local Cards = require("src.cards")
local Effects = require("src.effects")

local covered = {}
local function match(ids,fen,opponent)
    local r=Run.new("offline")
    for id in ids:gmatch("%S+") do
        assert(r:add(id),id)
        if Cards[id].kind=="joker" then covered[id]=true end
    end
    assert(r:begin())
    if fen then r.board=Chess.new(fen) end
    Effects.init(r,opponent,521)
    return r
end

local function use(r,id,square,promotion,coin)
    local side=r.board.turn
    local hand=r.effects.players[side].gambits
    local n=#hand
    assert(hand[1]==id,id)
    local ok,used=Effects.use(r,1,square,promotion,coin)
    assert(ok and used==id and #hand==n-1,id)
    assert(side==r.board.turn and #r.gambits==#r.paid.gambits)
    covered[id]=true
end

local function play(r,sequence)
    for move in sequence:gmatch("%S+") do
        assert(Effects.play(r,move),move.." in "..r.board:fen())
    end
end

local function restore(r)
    local copy=assert(Run.restore(r:snapshot()))
    assert(copy.board:fen()==r.board:fen() and copy.cash==r.cash)
    assert(copy.effects.players.w.gambits==copy.gambits)
    assert(copy.effects.players.w.permanent==copy.permanent)
    return copy
end

local function clocksAndHints()
    local r=match("time time2 time4 infinity time timeBoost monitor")
    assert(r:has("monitor") and r.effects.players.w.flags.monitor)
    assert(r.clocks.w==660 and r.clocks.b==600)
    use(r,"time")
    assert(r.clocks.w==720)
    use(r,"time2")
    assert(r.clocks.w==840)
    use(r,"time4")
    assert(r.clocks.w==1080)
    use(r,"infinity")
    assert(not Effects.use(r,1) and r.gambits[1]=="time")
    r=restore(r)
    assert(not r:tick(10000) and r.clocks.w==1080)
    play(r,"e2e4")
    r:tick(12)
    assert(r.clocks.b==588)

    r=match("flip flip cheat")
    use(r,"flip",nil,nil,1)
    assert(r.effects.hint=="bad" and Effects.rules(r).needBadHint)
    use(r,"flip",nil,nil,0)
    assert(r.effects.hint=="best" and not Effects.rules(r).needBadHint)
    play(r,"e2e4 e7e5")
    assert(not r.effects.hint)
    use(r,"cheat")
    assert(r.effects.hint=="best")
    play(r,"g1f3")
    assert(not r.effects.hint)
end

local function turnRestrictions()
    local r=match("freeze intangible")
    assert(not Effects.use(r,1,"a2") and not Effects.use(r,1,"e5"))
    use(r,"freeze","g8")
    use(r,"intangible","a2")
    assert(not Effects.play(r,"a1a2"))
    play(r,"a1a5")
    assert(r.board:piece("a2")=="P" and not r.effects.marks.a2.intangible)
    r=restore(r)
    assert(not Effects.play(r,"g8f6"))
    play(r,"a7a6 a5a4 g8f6")
    assert(not Effects.play(r,"a4a1"))

    r=match("control time",nil,{gambits={"time"},jokers={"doublePawn"}})
    use(r,"control")
    play(r,"e2e4")
    r=restore(r)
    assert(r.board.turn=="b" and Effects.controller(r)=="w" and not Effects.use(r,1))
    r:tick(5)
    -- Mind control spends the controller's time, never the captive's.
    assert(r.clocks.b==600 and r.clocks.w==595)
    play(r,"c7c5")
    assert(Effects.controller(r)=="w" and r.board.again=="c5")
    play(r,"c5c4")
    assert(r.board.turn=="w" and not r.effects.controller)
    play(r,"b1a3")
    assert(Effects.controller(r)=="b")
    use(r,"time")
    assert(r.clocks.b==660 and #r.gambits==1)
end

local function movement()
    local fen="7k/8/8/8/3r4/5p2/4P3/6K1 w - - 0 1"
    for _,id in ipairs({"pawnLeap","yin"}) do
        local r=match(id.." doublePawn goldR",fen)
        use(r,id,"e2")
        for _,other in ipairs({"pawnLeap","yin","mistress"}) do
            assert(not Effects.canTarget(r,other,"e2"))
        end
        r=restore(r)
        assert(not Effects.play(r,"e2f3") and not Effects.play(r,"e2e4"))
        play(r,"e2d4")
        assert(r.cash==(id=="yin" and 12 or 9) and r.board.again=="d4")
        r=restore(r)
        assert(r.effects.marks.d4[id] and not Effects.play(r,"d4d5"))
        play(r,"d4f5")
        assert(r.board:piece("f5")=="P" and not r.effects.marks.f5[id])
        play(r,"h8h7 f5f6 pass")

        r=match("","k7/4p3/5P2/3R4/8/8/8/6K1 b - - 0 1",{gambits={id}})
        use(r,id,"e7")
        assert(not Effects.play(r,"e7f6") and not Effects.play(r,"e7e5"))
        play(r,"e7d5")
        assert(r.board:piece("d5")=="p" and not r.effects.marks.d5[id])
    end

    local r=match("yang","7k/8/8/3b4/4N3/8/8/6K1 w - - 0 1")
    use(r,"yang","e4")
    assert(r.board:moveInfo("e4e5",Effects.rules(r)))
    play(r,"e4d5")
    assert(r.board:piece("d5")=="N" and not r.effects.marks.d5.yang)

    r=match("mistress")
    use(r,"mistress","d2")
    play(r,"d2h6")
    assert(r.board:piece("h6")=="P" and not r.effects.marks.h6.mistress)
    r=match("cavalier")
    use(r,"cavalier")
    play(r,"d1c3 a7a6")
    assert(not Effects.play(r,"c3d1"))
    r=match("queenKnight")
    play(r,"d1c3 a7a6 c3d1")

    r=match("emperor","7k/8/8/8/8/8/8/4K2R w - - 0 1")
    play(r,"e1b4")
    assert(r.board:piece("b4")=="K")
    r=match("emperor","7k/8/8/8/8/8/8/4KB2 b - - 0 1")
    assert(r:tick(600)=="w")
end

local function continuations()
    local r=match("doublePawn time")
    play(r,"e2e4")
    assert(r.board.again=="e4" and not Effects.play(r,"d2d4"))
    assert(not Effects.use(r,1) and #r.gambits==1)
    r=restore(r)
    play(r,"e4e5")
    assert(r.board.turn=="b" and r.effects.turn==2 and not Effects.play(r,"pass"))
    assert(table.concat(r.effects.sides)=="ww")
    r=match("doubleKnight")
    play(r,"b1c3")
    assert(not Effects.play(r,"g1f3"))
    play(r,"c3d5 e7e6 g1f3 pass")
    assert(r.board.turn=="b" and r.effects.turn==4 and not r.board.again)
    r=match("extraPawn")
    play(r,"g1f3")
    assert(not Effects.play(r,"f3g5"))
    play(r,"b2b4 a7a6 e2e4")
    assert(r.board.turn=="b" and not Effects.play(r,"d2d4") and r.board:piece("d2")=="P")
end

local function damage()
    local r=match("hammer quake")
    assert(not Effects.use(r,1,"e8"))
    use(r,"hammer","d7")
    assert(r.effects.marks.d7.hp==2)
    assert(not Effects.use(r,1,"d4"))
    use(r,"quake","e8")
    assert(r.board:piece("d7")=="p" and r.effects.marks.d7.hp==1)
    for _,sq in ipairs({"d8","e7","f8","f7"}) do assert(r.effects.marks[sq].hp==1) end
    assert(r.effects.marks.e8.hp==3 and r.effects.marks.g8.hp==3)

    r=match("poison antidote poison doublePawn goldPoison")
    assert(not Effects.use(r,1,"e8"))
    use(r,"poison","a2")
    use(r,"antidote","a2")
    assert(not r.effects.marks.a2.poison)
    use(r,"poison","b7")
    play(r,"e2e4")
    assert(r.cash==4 and r.effects.marks.b7.poison==4)
    play(r,"pass b7b5")
    assert(r.cash==8 and r.effects.marks.b5.poison==2)
    r=restore(r)
    play(r,"g1f3 b5b4")
    assert(r.cash==12 and not r.board:piece("b4") and not r.effects.marks.b4)

    r=match("virus dose pandemic virus")
    assert(not Effects.use(r,1,"e1"))
    use(r,"virus","e2")
    play(r,"e2e3 g8f6")
    assert(r.effects.marks.e3.hp==1)
    use(r,"dose")
    assert(not r.effects.marks.e3.virus and Effects.canTarget(r,"virus","e3"))
    assert(not Effects.use(r,1) and not Effects.use(r,1,"e2"))
    r.effects.marks.e7.vaccine=true
    use(r,"pandemic","e7")
    local infected=0
    for sq,m in pairs(r.effects.marks) do
        if m.virus then
            infected=infected+1
            assert(r.board:piece(sq):match("^[pnbrq]$"))
        end
    end
    assert(infected==5 and not r.effects.marks.e7.virus and not r.effects.marks.e8.virus)
    assert(r.effects.marks.f6.virus and not r.effects.marks.c7.virus)
    use(r,"virus","e3")
    play(r,"e3e4")
    assert(not r.board:piece("e4"))
end

local function infections()
    local r=match("virus goldVirus strongVirus zombie",nil,{jokers={"refund"}})
    use(r,"virus","b8")
    assert(r.effects.marks.b8.hp==2)
    play(r,"e2e3")
    assert(r.effects.marks.b8.hp==1)
    r=restore(r)
    play(r,"b8c6")
    assert(r.board:piece("c6")=="n" and r.effects.marks.c6.pending==6)
    assert(r.cash==4 and r.effects.players.b.cash==0)
    r=restore(r)
    play(r,"g1f3 g8f6 d2d3")
    assert(r.cash==7 and r.effects.players.b.cash==3 and r.board:piece("c6")=="N")
    assert(r.effects.marks.c6.zombie and not r.effects.marks.c6.virus and r.effects.marks.c6.hp==3)

    -- Declining the bonus move must still resolve a discovered check from a virus.
    r=match("hammer virus strongVirus doublePawn check","4k3/4n3/8/8/8/8/P7/4R1K1 w - - 0 1")
    use(r,"hammer","e7")
    use(r,"virus","e7")
    play(r,"a2a3 pass")
    assert(r.board:inCheck(Effects.rules(r)))
    assert(r.cash==7 and r.san[1]=="a3+")

    r=match("virus vaccine poison immunity midas")
    use(r,"virus","d2")
    use(r,"vaccine","d2")
    use(r,"poison","d2")
    use(r,"immunity","d2")
    use(r,"midas","d2")
    play(r,"d2d4")
    r=restore(r)
    local m=r.effects.marks.d4
    assert(m.gold and m.immunity and m.vaccine and not m.poison and not m.virus)
    r:finish("draw","stalemate")
    r=assert(Run.restore(r:snapshot()))
    assert(r:begin("b"))
    Effects.init(r,{gambits={"virus","poison"}})
    assert(not r.effects.marks.d7.gold and not Effects.use(r,1,"d7") and not Effects.use(r,2,"d7"))
    assert(Effects.canTarget(r,"poison","c7") and Effects.canTarget(r,"virus","c7"))
end

local function rewards()
    for kind,price in pairs({Q=9,R=5,N=3,B=3,P=1}) do
        local fen="7k/8/8/3"..kind:lower().."4/4P3/8/8/6K1 w - - 0 1"
        local r=match("gold"..kind.." midas doubleGold",fen)
        assert(Effects.value(r,"d5")==price)
        use(r,"midas","e4")
        play(r,"e4d5")
        local bounty=kind=="Q" and 5 or price
        assert(r.cash==4+2*price+bounty and r.effects.players.w.cash==r.cash)
        assert(r.effects.marks.d5.gold)
    end
    local r=match("sacrifice refund valuable")
    play(r,"e2e4 d7d5 e4e5 f7f6")
    assert(Effects.value(r,"e5")==9)
    play(r,"e5f6 g7f6")
    assert(r.cash==4+6)
    r=match("sacrifice refund")
    play(r,"e2e4 d7d5 e4d5 d8d5")
    assert(r.cash==6)
    r=match("refund valuable")
    play(r,"e2e4 d7d5 e4d5 d8d5")
    r=restore(r)
    play(r,"c2c4 d5c4 d2d3 c4d3")
    assert(r.cash==4+12)
    r=match("check","4k3/8/8/8/8/8/R7/1K6 w - - 0 1")
    play(r,"a2e2 e8f8 e2f2 f8g8")
    r=restore(r)
    play(r,"f2g2 g8h8 g2h2")
    assert(r.cash==4+9)
    r=match("sacrifice","7k/8/8/8/3p4/8/4P3/K7 w - - 0 1")
    play(r,"e2e4 d4e3")
    assert(r.cash==6)
    r=match("refund",nil,{jokers={"evilRook"}})
    assert(r.cash==14)
    r=match("value devalue midas","7k/8/8/3q4/4P3/8/8/6K1 w - - 0 1")
    use(r,"value","e4")
    use(r,"devalue","d5")
    assert(Effects.value(r,"e4")==9 and Effects.value(r,"d5")==1)
    use(r,"midas","e4")
    play(r,"e4d5")
    assert(r.cash==5 and Effects.value(r,"d5")==9)
    r=match("sadist")
    local outcome,amount,pay=r:finish("b","time")
    assert(outcome=="loss" and amount==9 and pay.sadist==7 and r.lives==2)
end

local function promotionsAndRooks()
    for _,promo in ipairs({"q","n","b","r"}) do
        local r=match("promote goldPromo")
        assert(not Effects.use(r,1,"a2","k") and not Effects.use(r,1,"a7",promo))
        use(r,"promote","a2",promo)
        assert(r.cash==9 and r.board:piece("a2")==promo:upper() and r.board.turn=="w")
    end
    local r=match("goldPromo check","7k/P7/8/8/8/8/8/6K1 w - - 0 1")
    play(r,"a7a8q")
    assert(r.cash==12 and r.san[1]=="a8=Q+")
    r=match("rookMan doublePawn check","6k1/8/8/3r4/4P3/8/8/6K1 w - - 0 1")
    play(r,"e4d5")
    assert(r.board:piece("d5")=="Q" and r.board.turn=="b" and r.cash==7)
    r=match("rookMan","7k/8/8/8/8/8/5r2/6K1 w - - 0 1")
    play(r,"g1f2")
    assert(r.board:piece("f2")=="K")
    r=match("fischer")
    assert(r.board:fen()~=Chess.START and r.board:fen()==match("fischer").board:fen())
    local original=Chess.new()
    for sq,mark in pairs(r.effects.marks) do
        local source=mark.home
        if sq:sub(2)=="8" then source=source:sub(1,1).."8" else source=sq end
        assert(original:piece(source)==r.board:piece(sq))
    end
    r=match("fischer evilRook")
    assert(not r.board:fen():match("^[^/]*r") and not r.board.castling:match("[kq]"))
    assert(r.board:piece("a1")=="R" and r.board:piece("h1")=="R")
end

local function specialMoves()
    local r=match("goldP midas")
    use(r,"midas","e2")
    play(r,"e2e4 a7a5 e4e5 d7d5 e5d6")
    assert(r.cash==6 and r.effects.marks.d6.gold and not r.effects.marks.d5)
    r=match("midas","4k3/8/8/8/8/8/8/4K2R w K - 0 1")
    use(r,"midas","h1")
    play(r,"e1g1")
    assert(r.effects.marks.f1.gold and not r.effects.marks.h1 and r.effects.marks.g1.home=="e1")
    r=match("")
    play(r,"f2f3 e7e5 g2g4 d8h4")
    local winner,reason=Effects.result(r)
    assert(winner=="b" and reason=="mate" and r.san[4]=="Qh4#")
end

return function()
    clocksAndHints()
    turnRestrictions()
    movement()
    continuations()
    damage()
    infections()
    rewards()
    promotionsAndRooks()
    specialMoves()
    for _,list in ipairs({Cards.gambits,Cards.jokers}) do
        -- Expansion cards are exercised by tests/coverage.lua.
        for _,id in ipairs(list) do
            if not id:match("^[GC]%d%d$") and not Cards[id].shortCode then
                assert(covered[id],"Missing card test: "..id)
            end
        end
    end
    print("OK  Efeitos de 27 gambitos, 26 coringas, combinações e retomada")
    return covered
end
