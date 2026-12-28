local Run,E=require("src.run"),require("src.effects")
local function game(ids)
    local r=Run.new("offline")
    for id in ids:gmatch("%w+") do assert(r:add(id)) end
    assert(r:begin("w"))
    E.init(r,nil,26)
    return r
end
local function moves(r,s)
    for move in s:gmatch("%S+") do assert(E.play(r,move),move) end
end
return function()
    local r=game("press quake quake hammer")
    assert(E.use(r,1,"c7"))
    assert(not E.canTarget(r,"hammer","d8") and not E.use(r,2,"d8"))
    assert(#r.gambits==2 and r.effects.marks.d8.hp==1)
    r=assert(Run.restore(r:snapshot()))
    assert(E.hammerBlocked(r,"d8"))
    moves(r,"e2e4 a7a6")
    assert(not E.hammerBlocked(r,"d8"))
    assert(E.use(r,2,"d8") and not r.board:piece("d8"))
    moves(r,"g1f3 a6a5")
    assert(E.printedQuake(r,2) and not E.printedQuake(r,1))
    assert(E.canTarget(r,"quake","c7",nil,1))
    assert(not E.canTarget(r,"quake","c7",nil,2))
    assert(not E.use(r,2,"c7") and #r.gambits==2)
    assert(r:swap("gambits",1,2)==false) -- reordering a live hand is not a shop action
    -- An overlapping area can still hit a fresh piece.
    assert(E.areaHit(r,"quake","b7","a8",2) and not E.areaHit(r,"quake","b7","b8",2))
    assert(E.use(r,2,"b7") and r.effects.marks.a8.hp==1 and r.effects.marks.b8.hp==1)
    assert(E.use(r,1,"c7") and not r.board:piece("b8"))
    r=game("hammer quake hammer")
    assert(E.use(r,1,"d8") and E.use(r,1,"c7"))
    assert(r.effects.marks.d8.hp==1 and not E.use(r,1,"d8"))
    assert(E.use(r,1,"h8") and r.effects.marks.h8.hp==2)
    r=game("press quake")
    assert(E.use(r,1,"c7"))
    moves(r,"e2e4 b8c6 g1f3 e7e5")
    r=assert(Run.restore(r:snapshot()))
    assert(not E.use(r,1,"c7") and r.effects.marks.c6.hp==1)
    moves(r,"f1e2 g8f6")
    assert(E.use(r,1,"c7") and not r.board:piece("c6"))
    print("OK  Cópia, sobreposição, inversão da Martelada, alvo móvel e retomada")
end
