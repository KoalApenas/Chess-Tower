-- Real button, pointer and keyboard callbacks, in isolated practice games.
return function(a,click,move,frame,capture)
    local E=require("src.effects")
    local Run=require("src.run")
    local Chess=require("src.chess")
    local original=a.run
    local function load(deck,fen,prefix)
        local r=Run.new("test",1,300,"w")
        for id in deck:gmatch("%S+") do assert(r:add(id)) end
        assert(r:begin())
        if fen then r.board=Chess.new(fen) end
        E.init(r,nil,2928)
        for m in (prefix or ""):gmatch("%S+") do assert(E.play(r,m)) end
        a:begin(r)
        frame()
        return r
    end

    local r=load("C10 C12 C14 G12 G14 G13 G20 G03","4k3/8/2n5/8/B2p4/8/4P3/3KR3 w - - 0 1")
    click("gambits4")
    assert(a.screen=="chooseCard")
    click("choice1")
    assert(#a.choice.options==3)
    capture("exchange")
    love.keypressed("escape")
    frame()
    assert(a.screen=="battle" and #r.gambits==5)
    click("gambits1")
    move(396,468,396,468)
    click("gambits1")
    move(396,540,396,540)
    assert(a.unsafe.e4 and a.unsafe.e3 and a.tactical.d4=="enemy" and a.tactical.c6=="pin")
    while a.cardBurns and #a.cardBurns>0 do frame() end
    capture("tactics")
    click("gambits1")
    move(396,540,396,396)
    assert(#r.moves==0 and r.effects.players.w.forecast.escapes.f8)
    while a.cardBurns and #a.cardBurns>0 do frame() end
    capture("forecast")

    r=load("G03 G30 G20 G19 hammer",nil,"d2d4 d7d5")
    click("gambits3")
    click("choice3")
    local pick=a.choice.options[2].id
    click("choice2")
    assert(r.gambits[4]==pick and #r.gambits==4)
    click("gambits3")
    click("choice3")
    assert(#r.gambits==4 and r.paid.gambits[4]==0)
    click("gambits1")
    move(396,540,396,540)
    assert(r.effects.marks.e2.maneuver)
    assert(E.play(r,"e2f3") and E.play(r,"e7e6"))
    a:resetBoard()
    frame()
    click("gambits1")
    click("choice1")
    assert(a.aimChoice=="G03")
    move(252,540,252,540)
    assert(r.effects.marks.c2.maneuver=="G03")

    for _,p in ipairs({"pawn","n"}) do
        r=load("C31","r3k3/8/8/3P4/8/8/8/QN2K3 b - - 0 1","a8a1")
        move(324,324,324,252)
        assert(a.screen=="promote" and a.allowPawn)
        if p=="pawn" then capture("succession") end
        click(p)
        assert(r.board:piece("d6")== (p=="pawn" and "P" or "N"))
    end
    a.cardBurns=nil
    a:begin(original)
    frame()
    print("OK  Trocas, simulação, perigos, repetição de gambito e promoção opcional na interface")
end
