-- All decisions go through the same Run, Effects and Chess methods as play.
-- An equipped card is only counted after a move, clock or reward has fired it.
local Run=require("src.run")
local Chess=require("src.chess")
local Cards=require("src.cards")
local Effects=require("src.effects")
local covered={}

local function match(ids,fen,opponent,pocket)
    local r=Run.new("offline")
    for id in ids:gmatch("%S+") do assert(r:add(id),id) end
    r.pocket=pocket or 0
    assert(r:begin())
    if fen then r.board=Chess.new(fen) end
    Effects.init(r,opponent,43117)
    return r
end

local function use(r,id,square)
    local hand=r.effects.players[r.board.turn].gambits
    for i,name in ipairs(hand) do
        if name==id then
            assert(Effects.use(r,i,square,nil,0),id.." refused at "..tostring(square))
            return
        end
    end
    error(id.." not found")
end

local function play(r,line)
    for uci in line:gmatch("%S+") do
        assert(Effects.play(r,uci),uci.." refused in "..r.board:fen())
        assert(r.cash==r.effects.players.w.cash and #r.gambits==#r.paid.gambits)
    end
end

local function fired(r,ids,side)
    local idsFired=r.effects.players[side or "w"].triggered or {}
    for id in ids:gmatch("%S+") do
        assert(idsFired[id] and idsFired[id]>0,id.." did not trigger")
        covered[id]=true
    end
end

local function openings()
    local r=match("C01 C11 C12 C04",nil,{jokers={"C01"}})
    play(r,"g2g3 b7b6 f1g2 c8b7 b2b3 h7h6 c1b2 h6h5")
    fired(r,"C01","b")
    assert(r.clocks.b==630 and r.clocks.w==700)
    assert(not r.effects.players.w.C04 and not r.effects.players.w.C11)
    r=assert(Run.restore(r:snapshot()))
    play(r,"a2a3 a7a6 b2c1 a6a5 c1b2")
    fired(r,"C01 C11 C12 C04")
    assert(r.clocks.w==700 and r.effects.players.w.C04 and r.effects.players.w.C11)

    r=match("C03","4k3/8/8/8/8/8/8/4K2R w K - 0 1")
    play(r,"e1g1 e8d7")
    assert(Effects.rules(r).C03.f1)
    play(r,"f1e2")
    assert(not Effects.rules(r).C03)
    fired(r,"C03")

    r=match("C08","7k/8/8/8/8/8/P6P/1N1K4 w - - 0 1")
    play(r,"b1b2")
    fired(r,"C08")
end

local function formations()
    local r=match("C05 C17","7k/8/8/2P5/8/8/8/1K6 w - - 0 1")
    play(r,"c5c6 h8g8 c6b7 g8h8 b7a7")
    assert(not Effects.rules(r).C05 and not Effects.rules(r).C17)
    fired(r,"C05 C17")

    r=match("C07","7k/8/R7/8/8/8/8/1K6 w - - 0 1")
    play(r,"a6a7 h8g8 a7b7")
    assert(r.cash==6)
    fired(r,"C07")

    r=match("C21","7k/8/8/3N1r2/2P5/8/8/1K6 w - - 0 1")
    play(r,"d5f5")
    assert(r.board:piece("f5")=="N" and not Effects.rules(r).C21)
    fired(r,"C21")

    r=match("C22","7k/8/8/8/P7/R3R3/8/6K1 w - - 0 1")
    play(r,"a3a4")
    assert(r.board:piece("a3")=="P" and r.effects.marks.a3.native=="P")
    assert(r.board:piece("a4")=="R" and r.effects.marks.a4.native=="R")
    fired(r,"C22")
end

local function tactics()
    local r=match("C09 hammer hammer","7k/8/8/8/8/3pp3/3KP3/8 w - - 0 1")
    use(r,"hammer","e2")
    use(r,"hammer","e2")
    play(r,"d2d3")
    assert(r.effects.marks.e2.hp==2 and r.clocks.w==600)
    play(r,"h8g8 d3e3")
    assert(r.effects.marks.e2.hp==3 and r.clocks.w==600 and r.effects.players.w.triggered.C09==2)
    fired(r,"C09")

    r=match("C02 C15 G15","7k/3r1q2/8/8/8/5N2/8/1K6 w - - 0 1")
    use(r,"G15")
    play(r,"f3e5")
    assert(r.cash==12)
    play(r,"h8h7")
    assert(r.cash==13)
    play(r,"e5c4 h7h8 c4e5 h8h7")
    assert(r.cash==13)
    fired(r,"C02 C15 G15")

    r=match("C13 C28 G16 G17 G27","7k/8/8/3p4/8/8/4P3/4R2K w - - 0 1")
    use(r,"G16","e2")
    use(r,"G17","e4")
    use(r,"G27","e2")
    assert(r.effects.players.w.C28)
    play(r,"e2e4")
    r=assert(Run.restore(r:snapshot()))
    play(r,"d5e4")
    assert(r.clocks.w==635 and r.clocks.b==585 and r.effects.marks.e4.hp==1)
    play(r,"e1e4")
    assert(r.clocks.w==660)
    fired(r,"C13 C28 G16 G17 G27")

    -- The capture may be postponed by one enemy turn. Moving the pawn
    -- does not extend the window.
    for delay=1,2 do
        r=match("G16","7k/8/8/3p4/8/8/4P3/4R2K w - - 0 1")
        use(r,"G16","e2")
        play(r,"e2e3 h8g8 e3e4")
        if delay==2 then play(r,"g8h8 h1g1") end
        play(r,"d5e4")
        assert(r.clocks.w==(delay==1 and 635 or 600))
    end

    -- A bait and a toll both expire without awarding anything if ignored.
    r=match("G16 G17","7k/8/3p4/8/8/8/4P3/4R2K w - - 0 1")
    use(r,"G16","e2")
    use(r,"G17","e4")
    play(r,"e2e4 h8g8 h1g1 g8h8 g1h1 d6d5 h1g1 d5e4")
    assert(r.clocks.w==600 and r.clocks.b==600 and r.effects.marks.e4.hp==3)
end

local function rewards()
    local r=match("C14 C26 time G29","7k/8/8/8/8/8/1r4p1/1KB2B2 w - - 0 1")
    use(r,"time")
    use(r,"G29")
    assert(r.cash==2)
    play(r,"c1b2 h8h7 f1g2")
    assert(r.clocks.w==690 and r.cash==4 and r:has("time") and #r.gambits==3)
    local uncommon=0
    for i,id in ipairs(r.gambits) do
        if Cards[id].rarity==2 then uncommon=uncommon+1 end
        assert(r.paid.gambits[i]==0)
    end
    assert(uncommon==1)
    fired(r,"C14 C26 G29")

    r=match("G29")
    use(r,"G29")
    play(r,"b1c3")
    assert(#r.gambits==0 and r.cash==2)

    r=match("C19 C27 time hammer time time hammer",nil,nil,30)
    assert(r.clocks.w==630)
    r:tick(620)
    assert(r.clocks.w==50)
    r=assert(Run.restore(r:snapshot()))
    r:tick(40)
    assert(r.clocks.w==10)
    fired(r,"C19 C27")

    r=match("C23 C24","7k/8/8/8/8/8/r7/B1B3NK b - - 0 1")
    play(r,"a2a1 c1c2 a1g1")
    assert(r:has("pawnLeap") and not Effects.rules(r).C23)
    fired(r,"C23 C24")

    r=match("C25","7k/8/8/8/8/8/r7/R1B4K b - - 0 1")
    play(r,"a2a1")
    assert(r.effects.marks.a1.hp==1)
    fired(r,"C25")
end

local function rare()
    for _,choice in ipairs({"q","b","r","n",""}) do
        local r=match("C20 C31","3q2k1/8/8/4P3/8/8/3Q4/3R3K b - - 0 1")
        play(r,"d8d2")
        r=assert(Run.restore(r:snapshot()))
        play(r,"d1d2 g8h7 e5e6"..choice)
        assert(r.effects.players.w.C20 and not Effects.rules(r).C31)
        assert(r.board:piece("e6")== (choice=="" and "P" or choice:upper()))
        fired(r,choice=="" and "C20" or "C20 C31")
    end
    local r=match("C32","7k/8/8/8/8/8/B7/2K5 w - - 0 1")
    play(r,"a2h3")
    assert(not Effects.rules(r).C32)
    fired(r,"C32")

    r=match("C33 G08","7k/8/8/3r4/4P3/8/8/1K6 w - - 0 1")
    use(r,"G08","e4")
    play(r,"e4d5 h8g8")
    assert(Effects.rules(r).C33.d5=="R" and r.clocks.w==625)
    play(r,"d5a5")
    assert(not Effects.rules(r).C33)
    fired(r,"C33 G08")

    r=match("C35","7k/8/4N3/2N5/8/8/P7/6K1 w - - 0 1")
    play(r,"g1h1")
    assert(#r.gambits==1 and Cards[r.gambits[1]].rarity==3 and r.paid.gambits[1]==0)
    fired(r,"C35")
end

local function identities()
    -- A converted bishop participates in the relay, but is not an original.
    local r=match("C12 C01 zombie virus","k7/8/8/8/8/2b5/P6P/6K1 w - - 0 1")
    use(r,"virus","c3")
    play(r,"h2h3 a8a7 g1h1 a7a8")
    assert(r.effects.marks.c3.pending and not r.effects.marks.c3.zombie)
    play(r,"h3h4 a8a7")
    assert(r.effects.marks.c3.zombie and not r.effects.marks.c3.native)
    r=assert(Run.restore(r:snapshot()))
    play(r,"c3b2 a7a8 a2a3")
    assert(r.effects.marks.b2.uid and r.clocks.w==640)
    fired(r,"C12")

    -- A pre-expansion save has neither original-kind nor identity fields.
    r=match("time")
    for _,m in pairs(r.effects.marks) do m.native,m.uid=nil,nil end
    r=assert(Run.restore(r:snapshot()))
    use(r,"time")
    play(r,"e2e4 d7d5 e4d5")
    assert(r.clocks.w==660)

    -- The rook vanishes, the stationary pawn promotes. No rook refund,
    -- landing toll or fourth relay move. Only the promotion grants cash.
    r=match("G34 C12 goldPromo refund","6k1/8/8/4P3/8/8/PP5P/R5K1 w - - 0 1",{gambits={"G17"}})
    play(r,"a2a3 g8h7 b2b3 h7g8 h2h3")
    use(r,"G17","e5")
    play(r,"g8h7")
    use(r,"G34","a1")
    play(r,"a1e5")
    assert(r.effects.marks.e5.native=="P" and r.board:piece("e5")=="Q")
    assert(not r.effects.marks.a1 and r.cash==9 and r.clocks.w==600)

    -- A relic expires even if an unrelated piece took the next turn.
    r=match("C33","7k/8/8/3r4/4P3/8/8/1K6 w - - 0 1")
    play(r,"e4d5 h8g8 b1b2 g8h8")
    assert(not Effects.rules(r).C33)
end

return function()
    openings()
    formations()
    tactics()
    rewards()
    rare()
    identities()
    local list={}
    for id in pairs(covered) do list[#list+1]=id end
    table.sort(list)
    print("OK  Efeitos de batalha ativados",#list,table.concat(list," "))
    return covered
end
