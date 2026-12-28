-- A warning means that repeating a public impact at its previous center
-- could kill this piece. It says nothing about the opponent's inventory.
local Chess=require("src.chess")
local Danger={}
local other={w="b",b="w"}

local function inspect(r,side,bot)
    local E=require("src.effects")
    local b,e=r.board,r.effects
    local found={}
    for sq,m in pairs(e.marks) do
        if m.quakeCenter and m.hp+(m.shield and 1 or 0)<=2 then
            local p=b:piece(sq)
            local owner=p==p:upper() and "w" or "b"
            if not side or owner==side then
                for caster,center in pairs(m.quakeCenter) do
                    -- Plan for the earliest normal repeat, but keep warning
                    -- through the later Press window for every player alike.
                    if (not bot or caster==other[side]) and not E.quakeEligible(r,sq,caster,e.turn-1,true) then
                        if bot then
                            -- Track escaped pieces too, so returning to the area costs material.
                            found[sq]={from=sq,center=center,early=not E.quakeEligible(r,sq,caster,e.turn+1)}
                        elseif E.inArea(center,sq) then
                            found[sq]=true
                        end
                    end
                end
            end
        end
    end
    return found
end

function Danger.scan(r,side)
    return inspect(r,side,false)
end

function Danger.prepare(r,rules)
    local risk=inspect(r,r.board.turn,true)
    rules.quakeRisk=next(risk) and risk or nil
end

-- Keep the original square through optional continuations. A castling rook,
-- twin or swapped piece can also leave the area without being the mover.
function Danger.shift(risk,move,info)
    if not risk then return end
    local from,to=move:sub(1,2),move:sub(3,4)
    local result={}
    for sq,mark in pairs(risk) do
        local dest=sq
        if sq==info.sacrifice then dest=nil
        elseif sq==from then dest=to
        elseif sq==to and info.swap then dest=from
        elseif sq==info.twin then dest=info.twinTo
        elseif sq==info.rookFrom then dest=info.rookTo end
        if dest then result[dest]=mark end
    end
    return result
end

local function exposed(b,sq,rules,legal)
    for _,move in ipairs(legal) do
        if move:sub(3,4)==sq then return true end
        if b.ep and move:sub(3,3)==sq:sub(1,1) and b:moveInfo(move,rules).capture==sq then return true end
    end
    return false
end

-- With two defenses left, opening a route for a blocked queen can save
-- more than moving a knight now. This estimate assumes no intervening
-- reply, so discount it and reconsider on the next real turn.
local function potential(b,rules,early,value,inArea)
    local future=b:clone()
    future.turn,future.ep=other[b.turn],nil
    local later=Chess.persistent(rules)
    later.G28,later.frozen=nil,nil
    local best=0
    for _,move in ipairs(future:legal(later)) do
        local from,to=move:sub(1,2),move:sub(3,4)
        local mark=early[from]
        if mark and not inArea(mark.center,to) and not future:attacked(to,b.turn,later) then
            best=math.max(best,value[future:piece(from):upper()])
        end
    end
    return best
end

function Danger.score(before,after,risk,rules,legal,value)
    local inArea=require("src.effects").inArea
    local saved,early=0,{}
    for sq,mark in pairs(risk) do
        local p=after:piece(sq)
        if p then
            local wasInside=inArea(mark.center,mark.from)
            local inside=inArea(mark.center,sq)
            if inside then
                if not wasInside then saved=saved-value[p:upper()] end
                if mark.early and not exposed(after,sq,rules,legal) then early[sq]=mark end
            elseif wasInside and not exposed(after,sq,rules,legal) then
                saved=saved+value[before:piece(mark.from):upper()]
            end
        end
    end
    -- A repeat is possible, never certain. Stockfish still evaluates the
    -- actual position and forcing chess moves can outweigh the warning.
    return .75*saved + (next(early) and .5*potential(after,rules,early,value,inArea) or 0)
end

return Danger
