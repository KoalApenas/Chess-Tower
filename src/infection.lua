-- Conversion is resolved only at the original owner's turn boundary.
-- The warning lives on the piece, so moves, swaps and saves carry it.
local Infection={}
local other={w="b",b="w"}
local function owner(p) return p==p:upper() and "w" or "b" end

function Infection.converted(p,sq)
    local z=owner(p)=="w" and p:lower() or p:upper()
    if z=="P" and sq:sub(2)=="8" then return "Q" end
    if z=="p" and sq:sub(2)=="1" then return "q" end
    return z
end

function Infection.warn(r,sq,acting)
    local e=r.effects
    local side=owner(r.board:piece(sq))
    if not e.players[other[side]].flags.zombie then return false end
    -- The current action, even the owner's own last move, is never a response.
    local m=e.marks[sq]
    m.hp=1
    m.pending=e.turn+(side==acting and 4 or 3)
    return true
end

local function copy(source)
    local result={}
    for k,v in pairs(source) do result[k]=v end
    return result
end

-- Preview the actual movement rules with the old mark removed. Recompute
-- after each conversion so several individually safe attacks cannot mate
-- together. A failed trial must not change castling rights, history or cash.
local function canConvert(r,sq,rules)
    local b,e=r.board:clone(),copy(r.effects)
    e.marks=copy(e.marks)
    e.players={w=copy(e.players.w),b=copy(e.players.b)}
    local trial={board=b,effects=e}
    local p=b:piece(sq)
    require("src.passives").lost(trial,p,e.marks[sq],false)
    b:setPiece(sq,Infection.converted(p,sq))
    e.marks[sq]={hp=3,zombie=true}
    local active=rules(trial)
    if #b:legal(active)==0 then return false end
    b.turn=other[b.turn]
    return not b:inCheck(active)
end

function Infection.resolve(r,squares,rules,kill)
    local e=r.effects
    for _,sq in ipairs(squares) do
        local m=e.marks[sq]
        if m and m.pending then
            if e.controller then
                -- Mind control cannot spend the response or receive a check.
                m.pending=m.pending+2
            elseif e.turn>=m.pending then
                if canConvert(r,sq,rules) then
                    kill(r,sq,"virus")
                else
                    m.pending=e.turn+2
                end
            end
        end
    end
end

return Infection
