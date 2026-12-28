local Run=require("src.run")
local Chess=require("src.chess")
local E=require("src.effects")
local L=require("src.legend_actions")

local function match(cards,fen,rival)
    local r=Run.new("offline")
    for id in cards:gmatch("%w+") do assert(r:add(id),id) end
    assert(r:begin())
    if fen then
        r.board=Chess.new(fen)
        r.side=r.board.turn
    end
    E.init(r,rival,622)
    return r
end

local function reject(r,sq,choice)
    local state=r:snapshot().state
    assert(not E.use(r,1,sq,choice,0),"Accepted invalid "..r.gambits[1].." "..tostring(choice))
    assert(r:snapshot().state==state,"A rejected card changed the match")
end

local function use(r,sq,choice)
    local id,side,turn=r.gambits[1],r.board.turn,r.effects.turn
    local ok,used=E.use(r,1,sq,choice,0)
    assert(ok and used==id,id.." "..sq.." "..choice)
    local notation=({compass="G1",council="G2",ultimatum="G3"})[id]
    assert(r.san[#r.san]:sub(1,2)==notation,"Incorrect move history for "..id)
    assert(r.board.turn~=side and not r.board.again and not r.board.ep and r.effects.turn==turn+1)
    assert(#r.gambits==0 and #r.paid.gambits==0)
end

local function compass()
    local fen="4k2r/8/8/2p5/3P4/2N1B3/8/4K2R w Kk - 0 1"
    local r=match("compass extraPawn C35",fen)
    local marks=r.effects.marks
    local knight,center,enemy=marks.c3,marks.d4,marks.c5
    knight.hp,knight.gold,enemy.immunity=2,true,true
    local before=r:snapshot().state
    assert(E.canTarget(r,"compass","d4"))
    local plan=L.rotation(r,"d4","r",E.rules)
    assert(#plan==3 and not L.rotation(r,"d4","x",E.rules))
    assert(r:snapshot().state==before,"A preview advanced the RNG, marks or payouts")
    reject(r,"d4")
    reject(r,"d4","x")
    reject(r,"d4",true)
    reject(r,"a3","l")
    reject(r,"g5","r")
    use(r,"d4","r")
    assert(marks.c5==knight and marks.d4==center and marks.e5==enemy)
    assert(r.board:piece("c5")=="N" and r.board:piece("e5")=="p" and r.board:piece("c3")=="B")
    assert(not marks.e3 and marks.e5.immunity and marks.c5.hp==2 and marks.c5.gold)
    local saved=assert(Run.restore(r:snapshot()))
    assert(saved.board:fen()==r.board:fen() and saved.effects.marks.c5.gold)
    r=match("compass",fen)
    use(r,"d4","l")
    assert(r.board:piece("c3")=="p" and r.board:piece("e3")=="N" and r.board:piece("e5")=="B")

    r=match("compass","4k2r/8/8/8/8/8/8/R3K2R w KQk - 0 1")
    use(r,"b2","r")
    assert(r.board.castling=="Kk" and r.board:piece("a3")=="R")
    r=match("compass","4k3/8/8/8/8/8/2P5/7K w - - 0 1")
    reject(r,"b2","r") -- pawn on the first rank
    assert(E.canTarget(r,"compass","b2"))
    r=match("compass","4k3/2p5/8/8/8/8/8/7K w - - 0 1")
    reject(r,"b7","l")
    r=match("compass","4k3/8/8/8/3K4/2P5/8/8 w - - 0 1")
    reject(r,"d4","r") -- stationary king at center
    reject(r,"e4","r")
    r=match("compass","2r1k3/8/8/8/2B5/8/8/2K5 w - - 0 1")
    reject(r,"d4","r") -- exposes own king
    r=match("compass","2k5/8/8/8/2B5/8/8/2R1K3 w - - 0 1")
    reject(r,"d4","r") -- discovered check
    r=match("compass","2r1k3/8/2p5/8/2B5/8/8/2K5 w - - 0 1",{jokers={"battery"}})
    reject(r,"d4","r") -- leaves exactly one screen for the enemy rook
    r=match("compass","2r1k3/8/2p5/8/2B5/8/8/2K5 w - - 0 1")
    r.effects.marks.c6.poison=1
    reject(r,"d4","r") -- final screen dies on handoff
end

local function council()
    local r=match("council phoenix C31 refund sacrifice extraPawn","5k2/8/8/8/3Q4/8/8/4K3 w - - 0 1")
    assert(E.canTarget(r,"council","d4") and E.canTarget(r,"council","d4","c3"))
    assert(not E.canTarget(r,"council","d4","c5")) -- bishop would give check
    reject(r,"d4")
    reject(r,"d4","c3")
    reject(r,"d4","c3c3")
    reject(r,"d4","c5e3")
    reject(r,"d4","c3a1")
    reject(r,"d4","c3i4")
    reject(r,"d4","c3e3x")
    local cash=r.cash
    use(r,"d4","c3e3")
    local p=r.effects.players.w
    assert(r.cash==cash and not p.queenLost and not p.lossPaid)
    assert(r.board:piece("d4")=="R" and r.board:piece("c3")=="B" and r.board:piece("e3")=="N")
    for _,sq in ipairs({"d4","c3","e3"}) do
        local m=r.effects.marks[sq]
        assert(m.hp==3 and not m.native and not m.home)
    end
    r=match("council","4k3/8/8/3q4/8/8/8/4K3 b - - 0 1")
    use(r,"d5","c6e6")
    assert(r.board:piece("d5")=="r" and r.board:piece("c6")=="b" and r.board:piece("e6")=="n")
    assert(r.board.fullmove==2)
    r=match("council","4k3/8/8/3Q4/8/8/8/4K3 w - - 0 1")
    reject(r,"d5","c5d6") -- newly placed knight checks
    r=match("council")
    assert(not E.canTarget(r,"council","d1"))
    reject(r,"d1","c2e2")
    reject(r,"d8","c7e7")
end

local function ultimatum()
    local r=match("ultimatum")
    assert(E.canTarget(r,"ultimatum","g8") and not E.canTarget(r,"ultimatum","a8"))
    reject(r,"g8")
    reject(r,"g8","g8")
    reject(r,"g8","b1")
    reject(r,"g8","e8")
    reject(r,"g8","a8")
    reject(r,"g8","b8a7")
    use(r,"g8","b8")
    r=assert(Run.restore(r:snapshot()))
    assert(r.effects.marks.b8.ultimatum==r.effects.turn)
    assert(E.play(r,"g8f6"))
    assert(not r.board:piece("b8") and not r.effects.marks.b8)
    assert(r.board:piece("f6")=="n" and not r.effects.marks.f6.ultimatum)
    r=match("ultimatum")
    r.effects.marks.g8.shield=true
    use(r,"b8","g8")
    assert(E.play(r,"e7e5"))
    local m=r.effects.marks.g8
    assert(m.hp==1 and not m.shield and not m.ultimatum and not r.board:piece("b8"))
    r=match("ultimatum",nil,{jokers={"extraPawn"}})
    use(r,"g8","d7")
    assert(E.play(r,"g8f6") and r.board.again and r.effects.marks.d7.hp==3)
    local save=r:snapshot()
    assert(E.play(r,"d7d5") and r.board:piece("d5")=="p" and r.board:piece("f6")=="n")
    r=assert(Run.restore(save))
    assert(E.play(r,"pass") and not r.board:piece("d7"))
    r=match("ultimatum",nil,{gambits={"compass"}})
    use(r,"b7","c7")
    assert(E.use(r,1,"b6","r",0))
    assert(r.board:piece("c6")=="p" and r.board:piece("c5")=="p")
    assert(not r.effects.marks.c6.ultimatum and not r.effects.marks.c5.ultimatum)
    assert(r.board.turn=="w" and #r.moves==2 and #r.san==2)
    r=match("ultimatum","4k3/4n2p/8/8/8/8/8/4R1K1 w - - 0 1")
    reject(r,"h7","e7") -- absolutely pinned knight
    assert(not E.canTarget(r,"ultimatum","h7"),"Only one target exists")
    r=match("ultimatum")
    r.effects.marks.g8.frozen=true
    reject(r,"b8","g8")
    r.effects.marks.e7.poison=1
    reject(r,"b8","e7")
    r=match("ultimatum","4r1k1/pp6/8/8/8/8/8/4K3 w - - 0 1")
    reject(r,"a7","b7") -- can't skip out of check
end

return function()
    compass()
    council()
    ultimatum()
    print("OK  Rosa dos Ventos, Conselho de Guerra e Ultimato")
    return {compass=true,council=true,ultimatum=true}
end
