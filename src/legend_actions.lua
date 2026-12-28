-- These gambits replace the ordinary move. Aim previews and the referee
-- validate the same proposed position, including the effects due on handoff.
local L={}
local opposite={w="b",b="w"}

local function square(s)
    return type(s)=="string" and s:match("^[a-h][1-8]$")
end

local function copy(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in pairs(t) do out[k]=copy(v) end
    return out
end

local function simulation(r)
    return {board=r.board:clone(),effects=copy(r.effects),side=r.side,mode=r.mode,
        game=r.game,ante=r.ante,cash=r.cash,clocks=copy(r.clocks),san={},moves={}}
end

-- Lift all pieces before replacing any. Even a swap of two identical rooks
-- must revoke the rights of a rook moved off its original corner.
local function place(r,plan)
    local board,marks=r.board,r.effects.marks
    local lifted={}
    for i,step in ipairs(plan) do
        if step.from then
            lifted[i]=marks[step.from]
            marks[step.from]=nil
            board:setPiece(step.from,nil)
        end
    end
    for i,step in ipairs(plan) do
        local mark=lifted[i] or {hp=3}
        mark.ultimatum=nil
        marks[step.to]=mark
        board:setPiece(step.to,step.letter)
    end
end

local function preview(r,plan,rules)
    local s=simulation(r)
    if plan then place(s,plan) end
    -- Loaded lazily because the referee itself imports this module.
    require("src.effects").finishGambit(s)
    local b=s.board
    local nextRules=rules(s)
    b.turn=r.board.turn
    if b:inCheck(nextRules) then return end
    b.turn=opposite[b.turn]
    if plan and b:inCheck(nextRules) then return end
    return b,nextRules
end

local function rotate(r,center,direction,rules)
    if not center:match("^[b-g][2-7]$") then return end
    local b,plan=r.board,{}
    local x,y=center:byte(1,2)
    for dx=-1,1 do
        for dy=-1,1 do
            local from=string.char(x+dx,y+dy)
            local letter=b:piece(from)
            if letter then
                if letter:upper()=="K" then return end
                if dx~=0 or dy~=0 then
                    local to=string.char(x+direction*dy,y-direction*dx)
                    if letter:upper()=="P" and to:match("[18]$") then return end
                    plan[#plan+1]={from=from,to=to,letter=letter}
                end
            end
        end
    end
    if #plan>0 and preview(r,plan,rules) then return plan end
end

local function split(r,queen,choice,rules)
    local b=r.board
    local white=b.turn=="w"
    if b:piece(queen)~=(white and "Q" or "q") then return end
    local adjacent={}
    local x,y=queen:byte(1,2)
    for dx=-1,1 do
        for dy=-1,1 do
            local sq=string.char(x+dx,y+dy)
            if square(sq) and not b:piece(sq) then adjacent[#adjacent+1]=sq end
        end
    end
    for _,bishop in ipairs(adjacent) do
        if not choice or choice:sub(1,2)==bishop then
            for _,knight in ipairs(adjacent) do
                if bishop~=knight and (not choice or #choice==2 or choice:sub(3)==knight) then
                    -- All three are new pieces. None inherits the original
                    -- queen's identity for Phoenix, Succession or rewards.
                    local plan={{to=queen,letter=white and "R" or "r"},
                        {to=bishop,letter=white and "B" or "b"},
                        {to=knight,letter=white and "N" or "n"}}
                    if preview(r,plan,rules) then return plan end
                end
            end
        end
    end
end

local function ultimatum(r,first,second,rules)
    if r.effects.takeover then return end
    local enemy=opposite[r.board.turn]
    local function eligible(sq)
        local p=r.board:piece(sq)
        return p and p:upper()~="K" and (p==p:upper())==(enemy=="w")
    end
    if first==second or not eligible(first)
        or second and (not square(second) or not eligible(second)) then return end
    local b,nextRules=preview(r,nil,rules)
    if not b then return end
    local foundFirst,foundOther
    for _,move in ipairs(b:legal(nextRules)) do
        local from=move:sub(1,2)
        -- A poison/virus death may have removed the selected piece.
        if b:piece(from)==r.board:piece(from) and eligible(from) then
            if from==first then foundFirst=true
            elseif not second or from==second then foundOther=true end
            if foundFirst and foundOther then return true end
        end
    end
end

local function propose(r,id,sq,choice,rules,partial)
    if not square(sq) or choice~=nil and type(choice)~="string" then return end
    if id=="compass" then
        if not choice and partial then return rotate(r,sq,1,rules) or rotate(r,sq,-1,rules) end
        if choice=="r" or choice=="l" then return rotate(r,sq,choice=="r" and 1 or -1,rules) end
    elseif id=="council" then
        if partial and (not choice or #choice==2) or choice and #choice==4 then
            return split(r,sq,choice,rules)
        end
    elseif id=="ultimatum" and (partial or choice) then
        return ultimatum(r,sq,choice,rules)
    end
end

function L.target(r,id,sq,choice,rules)
    return not not propose(r,id,sq,choice,rules,true)
end

function L.rotation(r,center,choice,rules)
    return propose(r,"compass",center,choice,rules,false)
end

function L.apply(r,id,sq,choice,rules)
    local plan=propose(r,id,sq,choice,rules,false)
    if not plan then return false end
    if id=="ultimatum" then
        local e=r.effects
        e.marks[sq].ultimatum=e.turn+1
        e.marks[choice].ultimatum=e.turn+1
    else
        place(r,plan)
    end
    return true
end

return L
