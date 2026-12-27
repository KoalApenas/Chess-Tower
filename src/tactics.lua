-- Read-only tactical overlays. Simulations run the same effects as a real
-- turn, on a private copy including the draw seed, hands and piece timers.
local E=require("src.effects")
local G=require("src.gambits")
local T={}
local enemy={w="b",b="w"}

local function copy(value)
    if type(value)~="table" then return value end
    local out={}
    for k,v in pairs(value) do out[k]=copy(v) end
    return out
end

local function simulate(r,move)
    local s={side=r.side,board=r.board:clone(),clocks=copy(r.clocks),cash=r.cash,
        effects=copy(r.effects),san={},moves={}}
    if not E.play(s,move) then return end
    -- A single-move forecast hands off any optional continuation.
    if s.board.again then E.play(s,"pass") end
    return s,E.rules(s)
end

function T.danger(r,targets)
    if not r.effects.players[r.side].flags.C10 then return end
    local unsafe={}
    for to,move in pairs(targets) do
        local s,rules=simulate(r,move)
        if s and s.board:piece(to) then
            local b=s.board
            for _,reply in ipairs(b:legal(rules)) do
                if reply:sub(3,4)==to or b.ep and reply:sub(3,3)==to:sub(1,1) then
                    local info=b:moveInfo(reply,rules)
                    if info.capture==to then unsafe[to]=true break end
                end
            end
        end
    end
    return unsafe
end

function T.preview(r,move)
    local s,rules=simulate(r,move)
    if not s then return end
    local escapes,list={},{}
    for _,m in ipairs(s.board:legal(rules)) do
        local to=m:sub(3,4)
        if s.board:piece(m:sub(1,2)):upper()=="K" and not escapes[to] then
            escapes[to]=true
            list[#list+1]=to
        end
    end
    table.sort(list)
    return {move=move,escapes=escapes,list=list}
end

function T.inspect(r)
    local e=r.effects
    local me=e.players[r.side]
    local marks={}
    if not me.watch and me.xray~=e.turn then return marks end
    local rules=E.rules(r)
    for sq,expiry in pairs(me.watch or {}) do
        if expiry>=e.turn then
            for _,side in ipairs({r.side,enemy[r.side]}) do
                for _,src in ipairs(r.board:attackers(sq,side,rules)) do
                    marks[src]=side==r.side and "ally" or "enemy"
                end
            end
            marks[sq]="watch"
        end
    end
    if me.xray==e.turn then
        for sq in pairs(e.marks) do
            local src,king=G.pinned(r,sq,rules)
            if src then marks[sq]="pin" end
        end
    end
    return marks
end

return T
