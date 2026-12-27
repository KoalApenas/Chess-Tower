local Run=require("src.run")
local E=require("src.effects")
local G=require("src.gambits")
local Chess=require("src.chess")
local T=require("src.tactics")
local Wire=require("src.net_wire")
local covered={}

local function match(cards,fen)
    local r=Run.new("offline")
    for id in cards:gmatch("%w+") do assert(r:add(id)) end
    assert(r:begin())
    if fen then r.board=Chess.new(fen) end
    E.init(r,nil,942)
    return r
end

local function use(r,id,sq,key)
    for i,c in ipairs(r.gambits) do
        if c==id then
            local ok,used=E.use(r,i,sq,key,0)
            assert(ok and used==id,id)
            covered[id]=true
            return
        end
    end
    error(id)
end

local function play(r,moves)
    for m in moves:gmatch("%w+") do assert(E.play(r,m),m) end
end

local function legal(r,move)
    return r.board:moveInfo(move,E.rules(r))~=nil
end

local function protect()
    local r=match("G09 hammer hammer G09")
    use(r,"G09","a2")
    assert(not E.canTarget(r,"G09","a2") and not E.canTarget(r,"G09","e1"))
    use(r,"hammer","a2")
    assert(not r.effects.marks.a2.shield and r.effects.marks.a2.hp==3)
    use(r,"hammer","a2")
    assert(r.effects.marks.a2.hp==2)
    use(r,"G09","a2")
    assert(r.effects.marks.a2.hp==3)
    r=match("G10 G11 G28 G28","r3k3/3pp3/8/8/8/8/2P5/4K3 w - - 0 1")
    use(r,"G10","d7")
    use(r,"G11","a8")
    use(r,"G28","e6")
    assert(not E.canTarget(r,"G28","e4"))
    play(r,"c2c3")
    assert(legal(r,"d7d6") and not legal(r,"d7d5"))
    assert(not legal(r,"e7e6") and not legal(r,"e7e5"))
    assert(legal(r,"a8a5") and not legal(r,"a8a4") and r.board:attacked("a4","b",E.rules(r)))
    play(r,"e8f8")
    assert(E.canTarget(r,"G28","e7"))
    play(r,"c3c4")
    assert(legal(r,"a8a4") and legal(r,"e7e5") and not legal(r,"d7d5"))
end

local function tactical()
    local r=match("C10 G12 G13 G14 G18 hammer","4k3/4n3/8/8/3p4/8/4P3/3KR3 w - - 0 1")
    use(r,"G12","e3")
    local watched=T.inspect(r)
    assert(watched.e3=="watch" and watched.d4=="enemy")
    use(r,"G13")
    local fen,seed=r.board:fen(),r.effects.drawSeed
    local f=T.preview(r,"e2e4")
    assert(f.escapes.f8 and #f.list>=2)
    local unsafe=T.danger(r,{e4="e2e4",e3="e2e3"})
    assert(unsafe.e4 and unsafe.e3,"en passant and direct capture")
    covered.C10=true
    assert(r.board:fen()==fen and r.effects.drawSeed==seed and #r.moves==0)
    play(r,"e2e4 d4d3")
    assert(T.inspect(r).e3=="watch" and not E.canTarget(r,"G18","e7"))
    play(r,"e4e5 d3d2")
    assert(T.inspect(r).e3=="watch")
    play(r,"d1d2 e8f8")
    assert(not T.inspect(r).e3 and T.danger(r,{d3="d2d3"}))
    r=match("G14 G18 hammer","4k3/4n3/8/8/8/8/8/3KR3 w - - 0 1")
    use(r,"G14")
    assert(T.inspect(r).e7=="pin" and E.canTarget(r,"G18","e7"))
    use(r,"hammer","e7")
    use(r,"G18","e7")
    assert(not r.board:piece("e7") and not r.effects.marks.e7)
    play(r,"e1e2")
    assert(not next(T.inspect(r)))
end

local function exchange()
    local r=match("G19 G20 G03 G35 G30 C35 C27")
    r.pocket=30
    local load=assert(Wire.readBuild(Wire.build(r)))
    assert(load.pocket==30 and load.cash==4 and load.gambits[4]=="G35" and load.jokers[1]=="C35")
    assert(not E.use(r,1,nil,"1") and not E.use(r,2,nil,"41") and not E.use(r,5,"e2","G03"))
    local seed=r.effects.drawSeed
    local offer=G.options(r,2,3)
    assert(#offer==3 and seed==r.effects.drawSeed and offer[1].id~=offer[3].id)
    use(r,"G20",nil,offer[3].key)
    assert(r.gambits[2]==offer[3].id and #r.paid.gambits==4)
    use(r,"G19",nil,"2")
    assert(#r.gambits==4 and r.gambits[3]~=r.gambits[4])
    load=assert(Wire.readBuild(Wire.build(r)))
    assert(load.free[3] and load.free[4] and not load.free[2] and r:sale("gambits",4)==0)
    r=match("G03 G30")
    use(r,"G03","e2")
    play(r,"e2d3 e7e5")
    r=assert(Run.restore(r:snapshot()))
    assert(#G.options(r,1)==1 and not E.use(r,1,"c2","G01"))
    use(r,"G30","c2","G03")
    play(r,"c2b3")
    assert(r.effects.players.w.special.G03==2 and #r.gambits==0)
end

return function()
    protect()
    tactical()
    exchange()
    print("OK  C10, sentinela, simulação, cravadas, escudo, restrições e trocas")
    return covered
end
