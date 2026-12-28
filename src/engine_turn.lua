-- Cada ramo termina em uma posição que o Stockfish entende como xadrez comum.
-- O motor só recebe lances já aprovados pelo árbitro Lua.
local Chess = require("src.chess")
local Mov = require("src.movements")
local Danger = require("src.danger")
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
    -- Even a normal UCI move may leave one or both marked pieces to die.
    -- Search the resolved position, not the board before the sacrifice.
    if rules.ultimatum then return {},legal,{} end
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
        -- Twins can share e2e3 with a normal advance, and the paid jump
        -- can share e2e4. Their resulting boards or en passant rights differ.
        if allowed[move] and (rules.G26 or rules.G32) and b:piece(move:sub(1,2)):upper()=="P" then
            local info=b:moveInfo(move,rules)
            if info and (info.twin or info.special=="G26") then allowed[move]=nil end
        end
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
    return not b.again and (rules.again==from or piece:upper()~="P" and rules.extraPawn and rules.extraPawn[b.turn]
        or piece:upper()=="N" and rules.doubleKnight and rules.doubleKnight[b.turn]
        or piece:upper()=="P" and rules.doublePawn and rules.doublePawn[b.turn])
end

-- In addition to Stockfish's conventional reply, consider the most forcing
-- unusual reply. Inspect every repeatable first step and its tactical followups.
local function threat(b, rules, legal, allowed, checkpoint)
    local worst, priority
    local nextTurn=rules.wormhole and Chess.persistent(rules) or rules
    local function inspect(after)
        local check = after:inCheck(nextTurn)
        local score = material(after,b.turn) + (check and 40 or 0)
        if check and #after:legal(nextTurn)==0 then score=100000 end
        if not priority or score>priority then worst,priority=after,score end
    end
    for _,move in ipairs(legal) do
        if not allowed[move] or continuation(b,rules,move) then
            local after = b:clone()
            local ok,reason,info=after:play(move,rules)
            assert(ok,reason)
            if after.again then
                local shifted = Chess.shiftRules(rules,move,info,b.turn)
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
    return worst,nextTurn
end

local function plan(board, rules, checkpoint, analysis)
    rules = rules or {}
    local risk=not analysis and rules.quakeRisk or nil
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
    if opponent.wormhole then defend=true end
    for _,key in ipairs({"queenKnight","emperor","doublePawn","doubleKnight","extraPawn","rookMan",
                          "C08","C17","C21","C22","C31","C32","battery","phalanx"}) do
        if opponent[key] and opponent[key][enemy] then defend=true end
    end
    local restricted = rules.nextCurfew~=nil
    for _,side in pairs(rules.bishops or {}) do
        if side==enemy then defend=true end
    end
    for _,key in ipairs({"frozen","G10","G11","G28","C03","C05","C23","C33"}) do
        for square,on in pairs(rules[key] or {}) do
            local p = board:piece(square)
            if on and (key=="G28" and #square==1 or p and (p:upper()==p)==(enemy=="w")) then
                if key:sub(1,1)=="C" then defend=true else restricted=true end
            end
        end
    end

    local function reply(b, first, afterRules, remaining)
        local response=afterRules and Chess.persistent(afterRules) or opponent
        local doomed=(afterRules or rules).ultimatum
        if doomed then
            for sq in pairs(doomed) do b:setPiece(sq,nil) end
            b:refresh()
            -- Losing a marked bishop activates Widow on the survivor.
            local bishops=response.bishops
            if bishops then
                local lost={}
                for sq in pairs(doomed) do
                    if bishops[sq] then lost[bishops[sq]]=true end
                end
                local widow={}
                for sq,v in pairs(response.C23 or {}) do widow[sq]=v end
                response.bishops={}
                for sq,team in pairs(bishops) do
                    if not lost[team] then response.bishops[sq]=team
                    elseif not doomed[sq] then widow[sq]=true end
                end
                response.C23=widow
            end
        end
        -- The locked files apply to exactly one side's upcoming turn.
        response.G28=rules.nextCurfew
        local legal=b:legal(response)
        if #legal==0 then return add(b,{},first,b:inCheck(response) and 100000 or 0) end
        local rescue=remaining and Danger.score(board,b,remaining,response,legal,value)
        local normal, _, allowed = split(b,response,legal)
        local ordinary=add(b,normal,first)
        if ordinary then ordinary.rescue=rescue end
        -- An incompatible FEN has no ordinary branch. Examine all replies
        -- locally; a capture can bring the material back into UCI's range.
        local danger,following
        if defend or not ordinary then danger,following=threat(b,response,legal,allowed,checkpoint) end
        if danger then
            local replies=danger:legal(following)
            local standard=split(danger,following,replies)
            local terminal
            if #replies==0 then terminal=danger:inCheck(following) and -100000 or 0
            elseif #standard==0 then
                terminal=material(danger,board.turn) - (danger:inCheck(following) and 40 or 0)
            end
            local guard=add(danger,standard,first,terminal)
            guard.rescue=rescue
            -- Both branches describe responses to the same action. The
            -- opponent, not the active player, chooses the worse outcome.
            if ordinary then ordinary.paired,guard.guard=true,true end
        elseif not ordinary then
            add(b,{},first,material(b,board.turn)).rescue=rescue
        end
    end

    -- A normal queen or king move may still give a non-orthodox check.
    local constrain = risk or defend or restricted or opponent.queenKnight and opponent.queenKnight[board.turn]
        or opponent.emperor and opponent.emperor[board.turn] or Mov.attackCards(opponent,board.turn)
        or opponent.battery and opponent.battery[board.turn] or opponent.phalanx and opponent.phalanx[board.turn]
    local legal=board:legal(rules)
    local normal, _, allowed=split(board,rules,legal)
    if not constrain then add(board,normal) end
    if board.again then
        local passed=board:clone()
        assert(passed:pass())
        reply(passed,"pass",nil,risk)
    end
    for _,move in ipairs(legal) do
        local needsChild=constrain or not allowed[move]
        if needsChild or continuation(board,rules,move) then
            local after=board:clone()
            local ok,reason,info=after:play(move,rules)
            assert(ok,reason)
            local nextRules=Chess.shiftRules(rules,move,info,board.turn)
            local remaining=Danger.shift(risk,move,info)
            if after.again then
                local second=after:legal(nextRules)
                local special=second
                if not risk then
                    local regular
                    regular,special=split(after,nextRules,second)
                    add(after,regular,move)
                end
                for _,step in ipairs(special) do
                    local final=after:clone()
                    local accepted,why,stepInfo=final:play(step,nextRules)
                    assert(accepted,why)
                    reply(final,move,Chess.shiftRules(nextRules,step,stepInfo,board.turn),
                        Danger.shift(remaining,step,stepInfo))
                    if checkpoint then checkpoint() end
                end
                assert(after:pass())
            end
            if needsChild then reply(after,move,nextRules,remaining) end
            if checkpoint then checkpoint() end
        end
    end
    return branches
end

return plan
