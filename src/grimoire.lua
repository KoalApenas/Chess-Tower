-- Network choices use two digits per card. The same filters apply in the
-- selector and on the server, before the book or any paid cards are removed.
local Cards=require("src.cards")
local G=require("src.gambits")
local Shop=require("src.shop")
local Book={}

local function valid(r,key,tier)
    if type(key)~="string" or not key:match("^%d%d$") then return end
    local id=Cards.gambits[tonumber(key)]
    if id and Cards[id].rarity==tier and Shop.inMode(r,id) then return id end
end

function Book.options(r,first)
    local out={}
    if first and not valid(r,first,1) then return out end
    local room=#r.effects.players[r.board.turn].gambits<6
    for i,id in ipairs(Cards.gambits) do
        local tier=Cards[id].rarity
        if Shop.inMode(r,id) and (not first and tier==3 or room and tier==(first and 2 or 1)) then
            out[#out+1]={id=id,key=(first or "")..string.format("%02d",i)}
        end
    end
    return out
end

function Book.use(r,index,choice)
    local side=r.board.turn
    local p=r.effects.players[side]
    if type(choice)~="string" or p.gambits[index]~="grimoire" then return false end
    local a,b
    if #choice==2 then
        a=valid(r,choice,3)
    elseif #choice==4 and #p.gambits<6 then
        a=valid(r,choice:sub(1,2),1)
        b=valid(r,choice:sub(3),2)
        if not b then return false end
    end
    if not a then return false end
    G.remove(r,side,index)
    assert(G.give(r,side,a,"turn"))
    if b then assert(G.give(r,side,b,"turn")) end
    return true
end

return Book
