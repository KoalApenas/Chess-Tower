-- Gambits shared by the offline game and the two peers. All draws use the
-- match seed, independently of rendering, shop and Stockfish scheduling.
local Cards=require("src.cards")
local G={}
local other={w="b",b="w"}
local motion={
    G01="P",G02="P",G03="P",G04="N",G05="R",G06="B",G07="N",
    G21="R",G22="B",G23="N",G24="R",G25="R",G26="P",G31="R",
    G32="P",G33="BR",G34="R",G35="BN",
}
G.motion=motion

function G.targets(list)
    for id in pairs(motion) do list[id]="move" end
    for _,id in ipairs({"G08","G09","G10","G11","G12","G16","G17","G18","G27","G28","G30"}) do list[id]="special" end
end

local function owner(p)
    if p then return p==p:upper() and "w" or "b" end
end

local function nextRoll(seed,n)
    seed=seed*48271%2147483647
    return 1+seed%n,seed
end

local function pool(kind,skip)
    local list={}
    for _,id in ipairs(Cards.gambits) do
        local tier=Cards[id].rarity
        if id~=skip and (kind=="common" and tier==1 or kind=="rare" and tier==3
            or kind=="exchange" and tier==1 and id~="G20"
            or motion[id] and (kind=="move1" and tier==1 or kind=="move2" and tier==2)) then
            list[#list+1]=id
        end
    end
    return list
end

local function draw(r,kind,n,skip)
    local options,chosen=pool(kind,skip),{}
    local seed=r.effects.drawSeed or 1
    for i=1,n do
        local index
        index,seed=nextRoll(seed,#options)
        chosen[i]=table.remove(options,index)
    end
    return chosen,seed
end

function G.give(r,side,id,expiry)
    local p=r.effects.players[side]
    if #p.gambits>=(expiry=="turn" and 6 or 5) then return false end
    if not Cards[id] then
        local ids,seed=draw(r,id,1)
        id,r.effects.drawSeed=ids[1],seed
    end
    assert(Cards[id] and Cards[id].kind=="gambit")
    p.gambits[#p.gambits+1]=id
    p.free=p.free or {}
    p.free[#p.gambits]=true
    if expiry or p.expiry then
        p.expiry=p.expiry or {}
        for i=#p.expiry+1,#p.gambits-1 do p.expiry[i]=false end
        p.expiry[#p.gambits]=expiry or false
    end
    if r.side==side and r.paid then table.insert(r.paid.gambits,0) end
    return true
end

function G.remove(r,side,index)
    local p=r.effects.players[side]
    if not p.free then
        p.free={}
        for i=1,#p.gambits do p.free[i]=false end
    end
    table.remove(p.gambits,index)
    table.remove(p.free,index)
    if p.expiry then table.remove(p.expiry,index) end
    if r.side==side and r.removeCost then r:removeCost("gambits",index) end
end

function G.expire(r,side,all)
    local p=r.effects.players[side]
    if not p.expiry then return end
    for i=#p.gambits,1,-1 do
        local limit=p.expiry[i]
        if limit and (all or limit=="turn") then G.remove(r,side,i) end
    end
end

-- An exchange option is identified by a hand index and a pick number. G30
-- instead references a previously played gambit. Preview never advances RNG.
function G.options(r,index,slot)
    local p=r.effects.players[r.board.turn]
    local id=p.gambits[index]
    local options={}
    if id=="G30" then
        for _,key in ipairs(Cards.gambits) do
            if p.replay and p.replay[key] then options[#options+1]={id=key,key=key} end
        end
    elseif id=="G19" or id=="G20" then
        for i,c in ipairs(p.gambits) do
            if i~=index and not (p.free and p.free[i]) and (id=="G19" or Cards[c].rarity==1) then
                if not slot then options[#options+1]={id=c,key=tostring(i)}
                elseif i==slot and id=="G20" then
                    local list=draw(r,"exchange",3,c)
                    for k,pick in ipairs(list) do options[k]={id=pick,key=tostring(i)..k} end
                end
            end
        end
    end
    return options
end

function G.exchange(r,index,choice)
    local side=r.board.turn
    local p=r.effects.players[side]
    local id=p.gambits[index]
    if type(choice)~="string" or not choice:match(id=="G19" and "^[1-6]$" or "^[1-6][1-3]$") then return false end
    if id=="G19" and #p.gambits>5 then return false end
    local slot=tonumber(choice:sub(1,1))
    local valid=false
    for _,item in ipairs(G.options(r,index)) do if tonumber(item.key)==slot then valid=true end end
    if not valid then return false end
    local list,seed=draw(r,id=="G19" and "move1" or "exchange",id=="G19" and 2 or 3,p.gambits[slot])
    r.effects.drawSeed=seed
    if id=="G19" then
        G.remove(r,side,math.max(index,slot))
        G.remove(r,side,math.min(index,slot))
        for _,key in ipairs(list) do assert(G.give(r,side,key)) end
    else
        p.gambits[slot]=list[tonumber(choice:sub(2))]
        G.remove(r,side,index)
    end
    return true
end

function G.pinned(r,sq,rules)
    local b=r.board
    local piece=b:piece(sq)
    if not piece or piece:upper()=="K" then return false end
    local side=owner(piece)
    local king
    for key in pairs(r.effects.marks) do
        if b:piece(key)==(side=="w" and "K" or "k") then king=key break end
    end
    if not king then return false end
    local excluded={}
    for _,key in ipairs(b:attackers(king,other[side],rules)) do excluded[key]=true end
    local copy=b:clone()
    copy:setPiece(sq,nil)
    for _,key in ipairs(copy:attackers(king,other[side],rules)) do
        if not excluded[key] then return key,king end
    end
    return false
end

local central={d4=true,d5=true,e4=true,e5=true}
function G.target(r,id,sq,choice,rules)
    local b,e=r.board,r.effects
    local p=b:piece(sq)
    local side=b.turn
    local me=e.players[side]
    local m=e.marks[sq]
    if id=="G12" then return not p end
    if id=="G17" then return central[sq] and not (me.tolls and me.tolls[sq]) end
    if id=="G28" then
        if e.curfew and (e.curfew[sq:sub(1,1)] or 0)>=e.turn then return false end
        for i=2,7 do
            if b:piece(sq:sub(1,1)..i)==(side=="w" and "p" or "P") then return true end
        end
        return false
    end
    if not p or not m then return false end
    local kind,own=p:upper(),owner(p)==side
    if id=="G10" then return not own and kind=="P" and not m.noDouble and sq:sub(2)==(side=="w" and "7" or "2") end
    if id=="G11" then return not own and (kind=="B" or kind=="R") and not m.smoke end
    if id=="G18" then return not own and G.pinned(r,sq,rules(r))~=false end
    if not own then return false end
    if id=="G09" then return kind~="K" and (m.hp<3 or not m.shield) end
    if id=="G08" then return kind=="P" and m.razor~=e.turn end
    if id=="G16" then return kind=="P" and not m.baitUntil end
    if id=="G27" then return kind=="P" and not m.trojanUntil end
    if id=="G30" then
        if not choice or not me.replay or not me.replay[choice] then return false end
        id=choice
    end
    if not motion[id] or not motion[id]:find(kind,1,true) or m.frozen or m.maneuver then return false end
    if m.yin or m.pawnLeap or m.mistress or m.yang then return false end
    local rank=tonumber(sq:sub(2))
    if side=="b" then rank=9-rank end
    if id=="G01" then return rank==2 end
    if id=="G02" then return rank>3 end
    if id=="G03" then return rank<7 end
    if id=="G26" then return rank<6 and m.hp==3 end
    if id=="G25" then return sq:sub(1,1)=="a" or sq:sub(1,1)=="h" end
    return true
end

-- The activation and the targeting overlay must agree even if the special
-- move starts on another piece (Drawbridge and Twins).
function G.canArm(r,id,sq,rules)
    local active=rules(r)
    active[id]=active[id] or {}
    active[id][sq]=true
    local b=r.board
    for _,uci in ipairs(b:legal(active)) do
        local candidate=id=="G32" or id=="G31" and uci:sub(3,4)==sq or uci:sub(1,2)==sq
        if candidate then
            local info=b:moveInfo(uci,active)
            if info.special==id and (id~="G32" or info.twin==sq) then return true end
        end
    end
    return false
end

function G.apply(r,id,sq,choice,damage,rules)
    local b,e=r.board,r.effects
    local side=b.turn
    local me=e.players[side]
    local m=e.marks[sq]
    if id=="G30" then id=choice end
    if motion[id] then
        if not G.canArm(r,id,sq,rules) then return false end
        m.maneuver=id
    elseif id=="G09" then
        m.pending=nil
        if m.hp<3 then m.hp=m.hp+1 else m.shield=true end
    elseif id=="G10" then m.noDouble=true
    elseif id=="G11" then m.smoke=true
    elseif id=="G12" then
        me.watch=me.watch or {}
        me.watch[sq]=e.turn+4
    elseif id=="G13" then
        if me.preview==e.turn then return false end
        me.preview=e.turn
    elseif id=="G14" then
        if me.xray==e.turn then return false end
        me.xray=e.turn
    elseif id=="G15" then
        if me.quiet==e.turn or me.triggered and me.triggered.G15 then return false end
    elseif id=="G18" then damage(r,sq,m.hp<3 and 2 or 1,"crack")
    elseif id=="G28" then
        e.curfew=e.curfew or {}
        e.curfew[sq:sub(1,1)]=e.turn+1
    elseif id=="G29" then
        if me.cash<2 or me.bet==e.turn then return false end
    elseif id~="G08" and id~="G16" and id~="G17" and id~="G27" then return false end
    return true
end

function G.after(r,side,info,to,damage)
    local e=r.effects
    for _,m in pairs(e.marks) do m.maneuver=nil end
    if info.special=="G26" then damage(r,to,1,"crack") end
    if (info.special=="G33" or info.special=="battery") and e.marks[to] then e.marks[to].freezeNext=true end
    if info.special then
        local p=e.players[side]
        p.special=p.special or {}
        p.special[info.special]=(p.special[info.special] or 0)+1
    end
end

return G
