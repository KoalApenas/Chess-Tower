-- Shop probes only. No synthetic wins, payouts or match counts.
local Run=require("src.run")

local function sample(family,size,mode,seed)
    love.math.setRandomSeed(seed+60000)
    local r=Run.new("offline")
    r.cash,r.phase=30,"shop"
    local function upgrade(id) assert(r:add(id)) assert(r:add(id.."2")) end
    if mode=="discount2" or mode=="both" then upgrade("discount") end
    if mode=="luck2" or mode=="both" then upgrade("luck") end
    if mode=="falseBottom2" then upgrade("falseBottom") end
    if mode=="coffee" then assert(r:add("C30")) end
    r:visit()
    local slot=family=="jokers" and 2 or 1
    r.packs[slot]=family..size
    assert(r:buy("packs",slot))
    local price,refund=r.pack.paid,r:refund() or 0
    if mode=="coffee" then
        local skipped=assert(Run.restore(r:snapshot()))
        assert(skipped:skip() and skipped.cash==r.cash+refund and refund==math.floor(price/2))
    end

    -- Keep the old selection policy. A tie at the cap must not change the
    -- uncapped comparison, even when the best two cards exceed the budget.
    local first,uncapped=#r[family]+1,0
    while r.pack do
        local best,value=nil,0
        for i,id in ipairs(r.pack.choices) do
            if id and r:cost(id)>value then best,value=i,r:cost(id) end
        end
        local preview,normal=r:packSale(best)
        assert(r:take(best) and not r:refund())
        assert(r:sale(family,#r[family])==preview and r:normalSale(family,#r[family])==normal)
        uncapped=uncapped+normal
    end
    local cash=r.cash
    while #r[family]>=first do
        local i=seed%2==0 and first or #r[family]
        local before,quoted=r.cash,r:sale(family,i)
        assert(r:sell(family,i) and r.cash==before+quoted)
    end
    local sale=r.cash-cash
    assert(sale==math.min(price,uncapped))
    return price,sale,refund,uncapped
end

return function()
    local state=love.math.getRandomState()
    local n=2000
    for size=1,3 do
        for _,family in ipairs({"jokers","gambits"}) do
            for _,mode in ipairs({"base","discount2","luck2","both","falseBottom2","coffee"}) do
                local proceeds,spent,refunds,control=0,0,0,0
                local profit,even,better,worse,priorProfit=0,0,0,0,0
                for seed=1,n do
                    local price,sale,refund,uncapped=sample(family,size,mode,seed)
                    proceeds,spent,refunds=proceeds+sale,spent+price,refunds+refund
                    control=control+uncapped
                    if uncapped>price then priorProfit=priorProfit+1 end
                    if sale>price then profit=profit+1 elseif sale==price then even=even+1 end
                    if sale>refund then better=better+1 elseif sale<refund then worse=worse+1 end
                end
                print(family,mode,n,"size",size,"paid",spent/n,"sale",proceeds/n,"profit",profit,
                    "even",even,"skip",refunds/n,"better",better,"worse",worse,"control",control/n,"priorProfit",priorProfit)
            end
        end
    end
    love.math.setRandomState(state)
end
