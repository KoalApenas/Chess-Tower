local E,Run,Chess=require("src.effects"),require("src.run"),require("src.chess")

local function start(cards,defense,fen)
    local r=Run.new("offline")
    for id in ("zombie strongVirus "..cards):gmatch("%S+") do assert(r:add(id),id) end
    assert(r:begin())
    if fen then r.board=Chess.new(fen) end
    E.init(r,defense,337)
    return r
end
local function play(r,line)
    for move in line:gmatch("%S+") do assert(E.play(r,move),move.." in "..r.board:fen()) end
end
local function cast(r,sq) assert(E.use(r,1,sq)) end
local function initial(r)
    cast(r,"c7")
    cast(r,"d8")
    assert(r.effects.marks.d8.pending==4 and r.effects.marks.d8.hp==1)
    assert(not r.board:moveInfo("d8c8",E.rules(r)))
end
local function cures()
    for _,id in ipairs({"vaccine","dose","G09"}) do
        local r=start("quake virus virus",{gambits={id}})
        initial(r)
        play(r,"d2d4")
        cast(r,"d8")
        r=assert(Run.restore(r:snapshot()))
        local m=r.effects.marks.d8
        assert(not m.pending)
        play(r,"d7d5")
        if id=="dose" then
            assert(not m.virus)
            cast(r,"d8")
            assert(m.pending==6)
        elseif id=="vaccine" then
            assert(m.vaccine and not m.virus and not E.use(r,1,"d8"))
            assert(r.effects.players.b.permanent.d1.vaccine)
        else
            assert(m.virus and m.hp==1 and not E.use(r,1,"d8"))
        end
        play(r,"b1d2")
        assert(r.board:piece("d8")=="q" and not E.result(r))
        if id~="vaccine" then assert(m.pending==6) end
    end
    local r=start("quake virus",{permanent={d1={vaccine=true}}})
    cast(r,"c7")
    assert(not E.use(r,1,"d8") and r.effects.marks.d8.hp==1)
    r=start("pandemic",{gambits={"dose"}})
    cast(r,"d8")
    play(r,"d2d4 d7d5 b1d2")
    assert(r.effects.marks.d5.pending==6 and r.effects.marks.d8.pending==6)
    cast(r)
    for _,m in pairs(r.effects.marks) do assert(not m.pending and not m.virus) end
    play(r,"g8f6 e2e3")
    assert(not E.result(r) and r.board:piece("d8")=="q")
end
local function sequence()
    local r=start("virus quake")
    cast(r,"d8")
    cast(r,"c7")
    assert(not r.board:piece("d8") and not r.effects.marks.d8)
    r=start("hammer hammer virus")
    cast(r,"b8") cast(r,"b8") cast(r,"b8")
    assert(r.effects.marks.b8.pending==4)
    play(r,"d2d4 b8c6")
    r=assert(Run.restore(r:snapshot()))
    assert(r.effects.marks.c6.pending==4 and r.board:piece("c6")=="n")
    play(r,"b1d2")
    assert(r.effects.marks.c6.zombie and r.board:piece("c6")=="N")
    r=start("hammer hammer virus",nil,"4k3/8/8/8/3n4/8/8/3R3K w - - 0 1")
    cast(r,"d4") cast(r,"d4") cast(r,"d4")
    play(r,"d1d4 e8e7 h1g1")
    assert(not r.effects.marks.d4.pending and r.board:piece("d4")=="R")
    r=start("quake virus control")
    initial(r)
    cast(r)
    play(r,"e2e4")
    assert(E.controller(r)=="w" and r.effects.marks.d8.pending==6)
    play(r,"a7a6 d2d4")
    assert(r.board:piece("d8")=="q" and E.controller(r)=="b")
    r=start("quake virus",{jokers={"doubleKnight"}})
    initial(r)
    play(r,"d2d4 g8f6")
    assert(r.effects.turn==2 and r.board.again)
    play(r,"pass b1d2")
    assert(r.effects.marks.d8.zombie and r.board.turn=="b" and not E.result(r))
    -- A full-health shield absorbs damage before the warning is scheduled.
    r=start("quake virus",{gambits={"G09"}})
    play(r,"a2a3")
    cast(r,"d8")
    assert(r.effects.marks.d8.shield)
    play(r,"a7a6")
    cast(r,"c7") cast(r,"d8")
    assert(not r.effects.marks.d8.pending and r.effects.marks.d8.hp==1)
end
local function noMate()
    -- b8 would mate the boxed king, protected by the bishop on e5.
    local r=start("goldVirus hammer hammer virus",nil,"kq6/pp5p/8/4B3/8/8/8/7K w - - 0 1")
    cast(r,"b8") cast(r,"b8") cast(r,"b8")
    play(r,"h1h2 h7h6 h2h3")
    local m=r.effects.marks.b8
    assert(m.pending==6 and r.board:piece("b8")=="q" and r.cash==4)
    assert(not E.result(r) and #r.board:legal(E.rules(r))>0)
    play(r,"a7a6 e5d4")
    assert(r.board:piece("b8")=="Q" and r.cash==13 and not E.result(r))
    -- The test must inspect ALL attacks. A stationary zombie can give check.
    r=start("pandemic")
    cast(r,"d8")
    play(r,"d2d4 d7d5 b1d2 g8f6 e2e3")
    assert(not E.result(r) and #r.board:legal(E.rules(r))>0)
    local count=0
    for _,mark in pairs(r.effects.marks) do if mark.zombie then count=count+1 end end
    assert(count>1)
end
local function timeBands()
    local r=start("doubleKnight")
    r:tick(1.25)
    play(r,"g1f3")
    r:tick(.75)
    play(r,"pass")
    r:tick(4)
    r=assert(Run.restore(r:snapshot()))
    assert(r.thinking[1]==2 and r.clocks.w==598 and r.clocks.b==596)
    play(r,"e7e5")
    for _,t in ipairs({21,60,61}) do r.effects.turn=t r:tick(1.5) end
    assert(r.thinking[2]==3 and r.thinking[3]==1.5)
    r.clocks.w=.5
    assert(r:tick(8) and r.thinking[3]==2)
end
return function()
    cures()
    sequence()
    noMate()
    timeBands()
    print("OK  Conversão, ordem de dano, proteção, controle, restauração e tempo por fase")
end
