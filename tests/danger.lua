local Chess=require("src.chess")
local Run=require("src.run")
local E=require("src.effects")
local Danger=require("src.danger")
local Engine=require("src.engine")
local plan=require("src.engine_turn")

local function impact(center,fen,opponent)
    local b=Chess.new(fen)
    local r=Run.new("offline",1,nil,b.turn)
    assert(r:add("quake") and r:begin())
    r.board=b
    E.init(r,opponent,521)
    assert(not next(Danger.scan(r)) and not E.rules(r).quakeRisk)
    assert(E.use(r,1,center))
    return r
end

local function choices(r)
    local rules=E.rules(r)
    local start=r.board:fen()
    local scores={}
    for _,branch in ipairs(plan(r.board,rules)) do
        local move=branch.first
        assert(move=="pass" and r.board.again or r.board:moveInfo(move,rules))
        scores[move]=math.max(scores[move] or -math.huge,branch.rescue or 0)
    end
    for _,move in ipairs(r.board:legal(rules)) do assert(scores[move],move) end
    assert(start==r.board:fen())
    return scores
end

local function warnings()
    local r=impact("c7",nil,{gambits={"G09","G09"}})
    local risk=Danger.scan(r,"b")
    assert(risk.b8 and risk.b7 and risk.c7 and risk.c8 and risk.d7 and risk.d8)
    assert(not risk.a8 and not next(Danger.scan(r,"w")))
    assert(E.play(r,"e2e4"))
    -- The risk calculation must work with neither hands nor player data.
    local pub={board=r.board,effects={turn=r.effects.turn,marks=r.effects.marks}}
    local rules={}
    Danger.prepare(pub,rules)
    assert(Danger.scan(pub).d8 and rules.quakeRisk.d8.early)
    assert(E.use(r,1,"d8") and Danger.scan(r).d8)
    assert(E.use(r,1,"d8") and not Danger.scan(r).d8)
    assert(E.play(r,"b8c6") and Danger.scan(r).c6)
    r=assert(Run.restore(r:snapshot()))
    assert(Danger.scan(r).c6 and not Danger.scan(r).b8)
    assert(E.play(r,"g1f3") and not E.rules(r).quakeRisk.c6.early)
    assert(E.play(r,"c6a5") and not Danger.scan(r).a5)
    assert(Danger.scan(r).c7 and E.quakeEligible(r,"c7"))
    -- No Press in this fixture. The same public alert covers its later
    -- window without revealing whether the opponent received a copy.
    assert(E.play(r,"a2a3") and not E.quakeEligible(r,"c7","w",r.effects.turn,true))
    pub={board=r.board,effects={turn=r.effects.turn,marks=r.effects.marks}}
    Danger.prepare(pub,rules)
    assert(Danger.scan(pub).c7 and not rules.quakeRisk.c7.early)
    local options=choices(r)
    assert(options.c7c5>options.c7c6)
    assert(E.play(r,"c7c5") and not Danger.scan(r).c5 and Danger.scan(r).b7)
    assert(E.quakeEligible(r,"b7","w",r.effects.turn,true))
    assert(E.play(r,"h2h3") and not next(Danger.scan(r)) and not E.rules(r).quakeRisk)
    r=impact("f7")
    assert(not Danger.scan(r).e8 and Danger.scan(r).f8)
    r.effects.marks.f8.hp,r.effects.marks.f8.shield=2,true
    assert(not Danger.scan(r).f8)
end

local function evacuations()
    for _,case in ipairs({
        {"c7",Chess.START,"g1f3","b8c6","b8a6","c7c5","e2e4","d8b6","d8a5"},
        {"c2",Chess.START:gsub(" w "," b "),"g8f6","b1c3","b1a3","c2c4","e7e5","d1b3","d1a4"},
    }) do
        local center,fen,opening,inside,outside,clear,nextMove,stay,leave=unpack(case)
        local r=impact(center,fen)
        assert(E.play(r,opening))
        local options=choices(r)
        assert(options[clear]>options[outside] and options[outside]>options[inside],
            table.concat({center,options[clear],options[outside],options[inside]}," "))
        local rules=E.rules(r)
        rules.quakeRisk=nil
        assert(#plan(r.board,rules)==1 and #plan(r.board,E.rules(r),nil,true)==1)
        assert(E.play(r,clear) and E.play(r,nextMove))
        options=choices(r)
        assert(options[leave]>options[stay] and options[stay]==0)
    end
    -- The e-file is outside the strike, but the white rook can take there.
    local r=impact("c7","k2q4/8/8/8/8/8/7P/4R2K w - - 0 1")
    assert(E.play(r,"h2h3"))
    local options=choices(r)
    assert(options.d8f8>0 and options.d8e8==0)
    r=impact("h7","4k2r/8/8/8/8/8/7P/7K w k - 0 1")
    assert(E.play(r,"h2h3") and choices(r).e8g8>0)
    r=impact("f7",nil,{jokers={"doubleKnight"}})
    assert(E.play(r,"g1f3"))
    assert(choices(r).g8f6>0)
    assert(E.play(r,"g8f6") and r.board.again and Danger.scan(r).f6)
    options=choices(r)
    assert(options.f6h5>options.pass and options.pass==options.f6g8,
        table.concat({options.f6h5,options.pass,options.f6g8}," "))
end

local function bot(e,r)
    e:position(r.board,"max",E.rules(r))
    local deadline=love.timer.getTime()+12
    repeat
        local move=e:update()
        assert(not e.error,e.error)
        if move then return move end
        love.timer.sleep(.001)
    until love.timer.getTime()>deadline
    error("Stockfish não respondeu ao impacto")
end

local function decisions(e)
    local r=impact("c7")
    assert(E.play(r,"e2e4") and E.play(r,"c7c5") and E.play(r,"g1f3"))
    local move=bot(e,r)
    assert(move:sub(1,2)=="d8" and not E.inArea("c7",move:sub(3,4)),move)
    assert(E.play(r,move))
    r=impact("g6","7k/p7/5KQ1/8/8/8/8/8 b - - 0 1")
    assert(E.play(r,"a7a6"))
    assert(E.play(r,bot(e,r)) and E.result(r)=="w")
end

return function()
    warnings()
    evacuations()
    local e=Engine.new()
    local ok,reason=xpcall(function() decisions(e) end,debug.traceback)
    e:close()
    assert(ok,reason)
    print("Terremoto público, retiradas nas duas cores e prioridade do mate passaram.")
end
