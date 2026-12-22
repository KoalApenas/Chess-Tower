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
    -- Mate em um. A dama pode chegar a g7 sem ser capturada.
    b = Chess.new("7k/8/5KQ1/8/8/8/8/8 w - - 0 1")
    e:position(b, "max")
    assert(b:play(wait(e)))
    assert(b:result() == "w")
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
