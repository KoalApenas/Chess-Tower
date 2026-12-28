-- Replay on either version of src/shop.lua. Use the same seeds as economy.lua.
-- A shop visit is a fixture. The synthetic draw only exercises the next store.
if os.getenv("CT_CONTROL_SHOP")=="1" then
    assert(not package.loaded["src.run"])
    package.loaded["src.shop"]=require("control_shop")
end
local Run,Cards=require("src.run"),require("src.cards")

-- Gambits supported by the collector's cast routine in colecaoExtra.lua.
-- A kept card is eligible for the build, not necessarily played in a match.
local usable={}
for id in ("grimoire pandemic quake promote midas virus poison hammer freeze ultimatum G10 G28 G17 G27 G16 G11 mistress yin pawnLeap cavalier infinity time4 time2 time"):gmatch("%S+") do
    assert(Cards[id])
    usable[id]=true
end

local function reload(r)
    return assert(Run.restore(r:snapshot()))
end

local function collector(r,stats)
    while r.pack do
        local best,value
        for i,id in ipairs(r.pack.choices) do
            if id then
                local score=usable[id] and (100+r:cost(id)) or r:packSale(i)
                if not best or score>value then best,value=i,score end
            end
        end
        if value>=100 then
            assert(r:take(best))
            stats.kept=stats.kept+1
        elseif value<=(r:refund() or 0) then
            assert(r:skip())
        else
            assert(r:take(best) and r:sell("gambits",#r.gambits))
        end
    end
    stats.net=stats.net+30-r.cash
end

local function sell(r,group,i,quote)
    local before=r.cash
    assert(r:sale(group,i)==quote and r:sell(group,i) and r.cash==before+quote)
end

local function sample(group,size,mode,seed,stats)
    love.math.setRandomSeed(seed+60000)
    local r=Run.new("offline")
    r.cash,r.phase=30,"shop"
    local function upgrade(id) assert(r:add(id) and r:add(id.."2")) end
    if mode=="discount2" or mode=="both" then upgrade("discount") end
    if mode=="luck2" or mode=="both" then upgrade("luck") end
    if mode=="falseBottom2" then upgrade("falseBottom") end
    if mode=="coffee" then assert(r:add("C30")) end
    r:visit()
    local slot=group=="jokers" and 2 or 1
    r.packs[slot]=group..size
    assert(r:buy("packs",slot))
    local seen,duplicate={},false
    for _,id in ipairs(r.pack.choices) do
        stats.slots=stats.slots+1
        local tier=Cards[id].rarity
        stats[tier]=stats[tier]+1
        if seen[id] then duplicate=true else stats.distinct=stats.distinct+1 end
        seen[id]=true
    end
    if duplicate then stats.repeated=stats.repeated+1 end
    if group=="gambits" then collector(reload(r),stats) end

    local paid,first,uncapped=r.pack.paid,#r[group]+1,0
    r=reload(r)
    -- Alternate first-to-last, last-to-first, highest and lowest cost.
    while r.pack do
        local index,score
        for i,id in ipairs(r.pack.choices) do
            if id then
                local weight=({-i,i,r:cost(id),-r:cost(id)})[seed%4+1]
                if not index or weight>score then index,score=i,weight end
            end
        end
        local quote,normal=r:packSale(index)
        assert(r:take(index) and r:sale(group,#r[group])==quote)
        uncapped=uncapped+normal
        if r.pack then r=reload(r) end
    end
    local balance=paid
    if size==3 then
        assert(r:swap(group,first,first+1))
        local slotToSell=first+math.floor(seed/4)%2
        local quote=math.min(paid,r:normalSale(group,slotToSell))
        sell(r,group,slotToSell,quote)
        balance=paid-quote
    end
    local later,now=reload(r),reload(r)
    local normal=r:normalSale(group,first)
    sell(now,group,first,math.min(normal,balance))
    assert(now.cash<=30 and now.cash==30-paid+math.min(paid,uncapped))
    assert(later.cash==r.cash and later:begin())
    later:finish("draw","material")
    sell(later,group,first,normal)
    stats.checked=stats.checked+1
end

return function()
    local state=love.math.getRandomState()
    print("family,size,mode,checked,slots,distinct,repeated_packs,common,uncommon,rare,legendary,kept,net")
    for size=1,3 do
        for _,group in ipairs({"jokers","gambits"}) do
            for _,mode in ipairs({"base","discount2","luck2","both","falseBottom2","coffee"}) do
                local s={0,0,0,0,checked=0,slots=0,distinct=0,repeated=0,kept=0,net=0}
                for seed=1,2000 do sample(group,size,mode,seed,s) end
                print(table.concat({group,size,mode,s.checked,s.slots,s.distinct,s.repeated,s[1],s[2],s[3],s[4],s.kept,s.net},","))
            end
        end
    end
    love.math.setRandomState(state)
end
