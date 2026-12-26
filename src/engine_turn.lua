-- Cada ramo termina em uma posição que o Stockfish entende como xadrez comum.
-- O motor só recebe lances já aprovados pelo árbitro Lua.
local Chess = require("src.chess")
local value = {P=100, N=320, B=330, R=500, Q=900, K=0}
local function material(b, side)
    local score = 0
    for _,p in pairs(b.cells) do
        local ours = (p:upper()==p) == (side=="w")
        score = score + (ours and 1 or -1)*value[p:upper()]
    end
    return score
end

-- A piece may have a different geometry from its FEN letter. Split legal
-- actions into ordinary UCI moves and actions requiring a resulting FEN.
local function split(b, rules, legal)
    local normal, special, allowed = {}, {}, {}
    if b:orthodoxReady() then
        for _,move in ipairs(b:legal()) do allowed[move] = true end
        if rules.emperor and rules.emperor[b.turn] then
            local rank = b.turn=="w" and "1" or "8"
            for _,file in ipairs({"c","g"}) do
                local move = "e"..rank..file..rank
                if allowed[move] then
                    local actual = b:moveInfo(move, rules)
                    if not actual or not actual.rookFrom then allowed[move]=nil end
                end
            end
        end
    end
    for _,move in ipairs(legal) do
        if rules.rookMan and rules.rookMan[b.turn] then
            local target = b:piece(move:sub(3,4))
            if target and target:upper()=="R" and b:piece(move:sub(1,2)):upper()~="K" then
                allowed[move] = nil
            end
        end
        local list = allowed[move] and normal or special
        list[#list+1] = move
    end
    return normal, special, allowed
end

local function continuation(b, rules, move)
    local from, piece = move:sub(1,2), b:piece(move:sub(1,2))
    return not b.again and (rules.again==from or rules.extraPawn and rules.extraPawn[b.turn]
        or piece:upper()=="N" and rules.doubleKnight and rules.doubleKnight[b.turn]
        or piece:upper()=="P" and rules.doublePawn and rules.doublePawn[b.turn])
end

-- In addition to Stockfish's conventional reply, consider the most forcing
-- unusual reply. Inspect every repeatable first step and its tactical followups.
local function threat(b, rules, legal, allowed, checkpoint)
    local worst, priority
    local function inspect(after)
        local check = after:inCheck(rules)
        local score = material(after,b.turn) + (check and 40 or 0)
        if check and #after:legal(rules)==0 then score=100000 end
        if not priority or score>priority then worst,priority=after,score end
    end
    for _,move in ipairs(legal) do
        if not allowed[move] or continuation(b,rules,move) then
            local after = b:clone()
            assert(after:play(move,rules))
            if after.again then
                local shifted = Chess.shiftRules(rules, move)
                for _,step in ipairs(after:legal(shifted)) do
                    local final=after:clone()
                    assert(final:play(step,shifted))
                    inspect(final)
                    if checkpoint then checkpoint() end
                end
                after:pass()
            end
            if not allowed[move] then inspect(after) end
            if checkpoint then checkpoint() end
        end
    end
    return worst
end

local function plan(board, rules, checkpoint)
    rules = rules or {}
    local branches = {}
    local enemy = board.turn=="w" and "b" or "w"
    local function add(b, moves, first, terminal)
        local branch = {moves=moves, first=first, reverse=b.turn~=board.turn, terminal=terminal}
        if not terminal then
            if #moves==0 then return end
            branch.fen=b:fen()
        end
        branches[#branches+1] = branch
        return branch
    end
    local defend, opponent = false, Chess.persistent(rules)
    for _,key in ipairs({"queenKnight","emperor","doublePawn","doubleKnight","extraPawn","rookMan"}) do
        if opponent[key] and opponent[key][enemy] then defend=true end
    end
    local frozenReply = false
    for square,on in pairs(rules.frozen or {}) do
        local p = board:piece(square)
        if on and p and (p:upper()==p)==(enemy=="w") then frozenReply=true end
    end

    local function reply(b, first)
        local legal=b:legal(opponent)
        if #legal==0 then return add(b,{},first,b:inCheck(opponent) and 100000 or 0) end
        local normal, _, allowed = split(b,opponent,legal)
        local ordinary=add(b,normal,first)
        -- An incompatible FEN has no ordinary branch. Examine all replies
        -- locally; a capture can bring the material back into UCI's range.
        local danger=(defend or not ordinary) and threat(b,opponent,legal,allowed,checkpoint)
        if danger then
            local replies=danger:legal(opponent)
            local standard=split(danger,opponent,replies)
            local terminal
            if #replies==0 then terminal=danger:inCheck(opponent) and -100000 or 0
            elseif #standard==0 then
                terminal=material(danger,board.turn) - (danger:inCheck(opponent) and 40 or 0)
            end
            local guard=add(danger,standard,first,terminal)
            -- Both branches describe responses to the same action. The
            -- opponent, not the active player, chooses the worse outcome.
            if ordinary then ordinary.paired,guard.guard=true,true end
        elseif not ordinary then
            add(b,{},first,material(b,board.turn))
        end
    end

    -- A normal queen or king move may still give a non-orthodox check.
    local constrain = defend or frozenReply or opponent.queenKnight and opponent.queenKnight[board.turn]
        or opponent.emperor and opponent.emperor[board.turn]
    local legal=board:legal(rules)
    local normal, _, allowed=split(board,rules,legal)
    if not constrain then add(board,normal) end
    if board.again then
        local passed=board:clone()
        assert(passed:pass())
        reply(passed,"pass")
    end
    for _,move in ipairs(legal) do
        local needsChild=constrain or not allowed[move]
        if needsChild or continuation(board,rules,move) then
            local after=board:clone()
            assert(after:play(move,rules))
            if after.again then
                local nextRules=Chess.shiftRules(rules,move)
                local second=after:legal(nextRules)
                local regular, special=split(after,nextRules,second)
                add(after,regular,move)
                for _,step in ipairs(special) do
                    local final=after:clone()
                    assert(final:play(step,nextRules))
                    reply(final,move)
                    if checkpoint then checkpoint() end
                end
                assert(after:pass())
            end
            if needsChild then reply(after,move) end
            if checkpoint then checkpoint() end
        end
    end
    return branches
end

return plan
