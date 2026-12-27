local Chess = require("src.chess")
local Engine = require("src.engine")
local planTurn = require("src.engine_turn")

local function wait(e, done)
    local untilTime = love.timer.getTime() + 12
    while love.timer.getTime() < untilTime do
        local move = e:update(0.005)
        assert(not e.error, e.error)
        if done then
            assert(not move, "A análise devolveu um lance jogável")
            if done() then return end
        elseif move then
            return move
        end
        love.timer.sleep(0.005)
    end
    error("Stockfish demorou demais. Estado " .. e.status)
end

local function verifyPlan(b, rules)
    local before, first = b:fen(), {}
    local branches = planTurn(b, rules)
    assert(#branches > 0 and b:fen() == before)
    for _,branch in ipairs(branches) do
        if branch.first then
            assert(branch.first=="pass" and b.again or b:moveInfo(branch.first,rules))
            first[branch.first]=true
        end
        if not branch.terminal then
            local orthodox = Chess.new(branch.fen)
            assert(orthodox:orthodoxReady(),branch.fen)
            assert(#branch.moves>0)
            local legal={}
            for _,move in ipairs(orthodox:legal()) do legal[move]=true end
            for _,move in ipairs(branch.moves) do
                assert(legal[move],"Lance incompatível com UCI "..move.." em "..branch.fen)
                if not branch.first then first[move]=true end
            end
        end
    end
    for _,move in ipairs(b:legal(rules)) do assert(first[move],"Candidato esquecido "..move) end
    return branches
end

local function variants(e)
    local b = Chess.new()
    local coin = {needBadHint=true}
    e:position(b,nil,coin)
    wait(e,function() return e.hint and e.badHint end)
    assert(e.hint~=e.badHint and b:moveInfo(e.hint) and b:moveInfo(e.badHint))

    local boost = {doubleKnight={w=true},extraPawn={w=true},yin={e2=true}}
    verifyPlan(b,boost)
    assert(b:play("g1f3",boost))
    verifyPlan(b,boost)
    b = Chess.new()
    local defense = {doubleKnight={b=true}}
    local guards = 0
    for _,branch in ipairs(verifyPlan(b,defense)) do
        if branch.guard then
            assert(not branch.reverse)
            guards=guards+1
        end
    end
    assert(guards==20)
    verifyPlan(b,{extraPawn={b=true}})
    verifyPlan(b,{emperor={w=true}, queenKnight={w=true}})
    verifyPlan(b,{intangible={a2=true}, frozen={h7=true}})

    -- A pawn's knight capture is the only way out of the rook check.
    -- Neither the jump nor a forbidden pawn push belongs in searchmoves.
    for _,id in ipairs({"pawnLeap","yin"}) do
        for _,branch in ipairs(verifyPlan(Chess.new(),{[id]={e2=true}})) do
            if not branch.first then
                for _,move in ipairs(branch.moves) do assert(move:sub(1,2)~="e2") end
            end
        end
        for _,case in ipairs({
            {"7k/8/8/8/r7/8/1P6/K7 w - - 0 1","a1","b2a4"},
            {"k7/1p6/8/R7/8/8/8/7K b - - 0 1","a8","b7a5"},
        }) do
            local fen,king,move=unpack(case)
            b=Chess.new(fen)
            local rules={[id]={[move:sub(1,2)]=true}, frozen={[king]=true},needBadHint=true}
            verifyPlan(b,rules)
            e:position(b,nil,rules)
            assert(e.hint==move and e.badHint==e.hint)
            e:position(b,100,rules)
            assert(not e.hint and not e.badHint and not e.score)
            assert(wait(e)==move)
        end
    end

    -- Forced promotion can give check even before the player makes a move.
    b = Chess.new("4k3/8/8/8/4Q3/8/8/K7 w - - 0 1")
    assert(not b:orthodoxReady())
    for _,branch in ipairs(verifyPlan(b,coin)) do assert(branch.first and branch.reverse) end
    e:position(b,nil,coin)
    wait(e,function() return e.hint and e.badHint end)
    assert(e.hint~=e.badHint and b:moveInfo(e.hint) and b:moveInfo(e.badHint))
    assert(e.score > 0)

    b = Chess.new("7k/8/8/8/8/5r2/8/K5N1 w - - 0 1")
    local rookMan = {rookMan={w=true}}
    local transformed = false
    for _,branch in ipairs(verifyPlan(b,rookMan)) do
        if branch.first=="g1f3" then transformed=Chess.new(branch.fen):piece("f3")=="Q" end
    end
    assert(transformed)
    b = Chess.new("7k/8/8/8/8/8/PPPPPPPP/KQQ5 w - - 0 1")
    assert(not b:orthodoxReady())
    for _,branch in ipairs(verifyPlan(b,{})) do assert(branch.terminal and not branch.fen) end
    e:position(b,100)
    assert(b:play(wait(e)))
    -- Capturing the extra queen restores a position Stockfish can analyse.
    b = Chess.new("7k/8/7Q/8/8/8/PPPPPPPP/KQ6 w - - 0 1")
    for _,branch in ipairs(verifyPlan(b,{})) do
        if branch.first=="h6h7" then
            assert(branch.fen and Chess.new(branch.fen):piece("h7")=="k")
        end
    end

    local combo = {doubleKnight={w=true},doublePawn={w=true},extraPawn={w=true},
        queenKnight={w=true},emperor={w=true},needBadHint=true}
    b = Chess.new()
    local start = love.timer.getTime()
    e:position(b,nil,combo)
    wait(e,function() return e.hint and e.badHint end)
    assert(e.hint~=e.badHint and b:moveInfo(e.hint,combo) and b:moveInfo(e.badHint,combo))
    print(("Dicas com cinco coringas em %.2fs"):format(love.timer.getTime()-start))
end

local function check(e)
    local b = Chess.new()
    e:position(b)
    wait(e, function() return (e.depth or 0) > 3 and e.score ~= nil end)
    assert(e.status == "thinking" and e.minElo > 100 and e.maxElo >= 2800)
    assert(b:play("e2e4"))
    e:position(b, 100)
    local move = wait(e)
    assert(b:play(move))
    assert(not e:update() and e.status == "ready")

    -- A resposta antiga pode estar enfileirada até quando a busca já terminou.
    e:position(Chess.new(), 300)
    e:update()
    love.timer.sleep(0.5)
    local frozen = {frozen = {b1 = true, g1 = true}}
    for file in ("abcdefg"):gmatch(".") do frozen.frozen[file .. "2"] = true end
    e:position(Chess.new(), 1800, frozen)
    move = wait(e)
    assert(move == "h2h3" or move == "h2h4", "Restrição ignorada ou resposta obsoleta " .. move)

    -- Duas casas iniciais do cavalo, além de um lance convencional.
    local extra = {again = "g1"}
    b = Chess.new()
    local plan = planTurn(b, extra)
    assert(#plan == 3 and b:fen() == Chess.START)
    for i = 2, 3 do
        local target = plan[i].first:sub(3, 4)
        for _, uci in ipairs(plan[i].moves) do assert(uci:sub(1, 2) == target) end
    end
    -- A única maneira de salvar a partida é alcançar a dama em duas jogadas.
    b = Chess.new("7k/8/8/4q3/8/8/8/1K4N1 w - - 0 1")
    for _, expected in ipairs({"g1f3", "f3e5"}) do
        e:position(b, "max", extra)
        move = wait(e)
        assert(move == expected, "Continuação incorreta " .. move)
        assert(b:play(move, extra))
    end
    assert(b.turn == "b" and b:result() == "draw")

    local reply = {frozen = {g8 = true}}
    plan = planTurn(Chess.new(), reply)
    assert(#plan == 20)
    for _, branch in ipairs(plan) do
        assert(branch.reverse)
        for _, uci in ipairs(branch.moves) do assert(uci:sub(1, 2) ~= "g8") end
    end
    -- At level zero the lapse is certain. Keep two candidate root moves
    -- and every legal response, even though the frozen piece splits the plan.
    local sent={}
    local mock=setmetatable({minElo=1320,commands={push=function(_,line) sent[#sent+1]=line end},
        job={rating=0,branches=plan,index=1,round=1,scores={}}},{__index=Engine})
    mock:_search()
    assert(#mock.job.branches==2 and #mock.running.moves>2)
    assert(sent[#sent]:find(table.concat(mock.running.moves," "),1,true))
    -- Mate em um. A dama pode chegar a g7 sem ser capturada.
    b = Chess.new("7k/8/5KQ1/8/8/8/8/8 w - - 0 1")
    e:position(b, "max")
    assert(b:play(wait(e)))
    assert(b:result() == "w")
    variants(e)
    e:position(Chess.new())
    wait(e, function() return e.depth and e.depth > 1 end)
    e:stop()
    assert(not e:update() and e.status == "ready")
end

return function()
    local e = Engine.new()
    local ok, err = xpcall(function() check(e) end, debug.traceback)
    e:close()
    assert(ok, err)
    local missing = Engine.new("stockfish-nao-existe.exe")
    local untilTime = love.timer.getTime() + 3
    repeat
        missing:update()
        love.timer.sleep(0.01)
    until missing.error or love.timer.getTime() > untilTime
    missing:close()
    assert(missing.status == "error" and missing.error:find("ausente"))
    print("Stockfish UCI, filtros e troca de posição passaram.")
end
