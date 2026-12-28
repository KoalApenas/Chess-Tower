-- Economic replays only. No matches, synthetic wins or income estimates.
-- Feed the same recorded result and in-game income to both spending rules.
local Run,Cards,Effects=require("src.run"),require("src.cards"),require("src.effects")
local samples=250

local function histories()
    local traces,section={},nil
    for line in io.lines("../../../playtests/v0.2.5/campanhas.txt") do
        section=line:match("^%[(%w+)%]") or section
        local name,n,outcome,reason,gain,interest=line:match(
            "^GAME (%w+) #(%d+) elo=%d+ (%w+) (%w+) .- gain=(%d+) payout=%d+ interest=(%d+)")
        if name=="interest" or name=="tempo" then
            if n=="01" then
                traces[#traces+1]={name=section.."/"..name,income=0,interest=0}
            end
            local t=traces[#traces]
            assert(t.name==section.."/"..name and #t+1==tonumber(n))
            t[#t+1]={winner=({win="w",loss="b",draw="draw"})[outcome],reason=reason,gain=tonumber(gain)}
            t.income,t.interest=t.income+tonumber(gain),t.interest+tonumber(interest)
        end
    end
    assert(#traces==4)
    for _,t in ipairs(traces) do
        assert(#t==12)
        print("HISTORY",t.name,"income",t.income,"interest",t.interest)
    end
    return traces
end

local function settle(r,event,seed)
    assert(r:begin())
    r.cash=r.cash+event.gain
    if #r.gambits>0 then
        -- One opening play for the mail probe. All targets are on the
        -- initial board. No board move, clock tick or chess engine search.
        local id=r.gambits[1]
        Effects.init(r,nil,seed)
        local sq=id=="midas" and "d1" or id=="promote" and "e2" or "c7"
        assert(Effects.use(r,1,sq,"q") and r.mail[1]==id,id)
    end
    -- Re-seed each visit. Opening more packs cannot shift later rolls.
    love.math.setRandomSeed(seed)
    local _,_,summary=r:finish(event.winner,event.reason)
    return summary.interest
end

local function reserve(save,n)
    return save and (n<=9 and 20 or n==10 and 10 or 0) or 0
end

-- Pure cash comparison. Price the same two sealed packs in shelf order.
-- No picks or refunds: income already comes from the historical ledger.
local function basket(t,seed,save,shelves,stats)
    local r=Run.new("offline")
    for n,event in ipairs(t) do
        stats.interest=stats.interest+settle(r,event,seed+n)
        if n<12 then
            local stock=table.concat(r.offers,",").."|"..table.concat(r.packs,",").."|"..r.token
            if save then shelves[n]=stock else assert(stock==shelves[n],"unmatched shops") end
            for i=1,2 do
                local cost=r:offerPrice("packs",i)
                if r.cash-cost>=reserve(save,n) then
                    assert(r:buy("packs",i) and r:skip())
                    stats.spent,stats.packs=stats.spent+cost,stats.packs+1
                end
            end
        end
    end
    stats.cash=stats.cash+r.cash
end

-- Separate experiment. Use the strategist's token preferences and opening
-- scores, with at most one gambit bought per store. No rerolls or jokers.
local preferred={luck=true,falseBottom=true,royalMail=true,space=true}
local score={promote=98,pandemic=100,virus=83,poison=81,quake=52,hammer=32,
    midas=76,freeze=49,time=36,time2=38,time4=40,infinity=44}

local function token(r,n,floor,stage)
    -- Eligibility counts visits with an actual new draw and at least one
    -- level II candidate. A held offer is visible again but not redrawn.
    if n==1 or n%3==0 then
        for _,id in ipairs(Cards.tokens) do
            if Cards[id].level==2 and r:tokenWeight(id)>0 then
                stage.eligible=stage.eligible+1
                break
            end
        end
    end
    local card=Cards[r.token]
    if not card then return end
    local upgrade=card.level==2
    if upgrade then stage.shown=stage.shown+1 end
    if not r:canBuy("token") then return end
    if upgrade then stage.affordable=stage.affordable+1 end
    if card.base=="discount" or (preferred[card.base] and n<=9 and r.cash-r:offerPrice("token")>=floor) then
        assert(r:buy("token"))
        if upgrade then stage.bought=stage.bought+1 end
    end
end

local function choose(r,floor,extra)
    local group,slot,top=nil,nil,0
    -- Same score favors the single on the shelf, before a repeat buy.
    for _,source in ipairs({"offers","mail"}) do
        for i,id in ipairs(r[source]) do
            local value=score[id] or 0
            if value>top and r:canBuy(source,i)
                and r.cash-r:offerPrice(source,i)-(source=="mail" and extra or 0)>=floor then
                group,slot,top=source,i,value
            end
        end
    end
    if group then
        assert(r:buy(group,slot))
        if group=="mail" then
            -- A hypothetical surcharge only in this laboratory copy.
            r.cash=r.cash-extra
            return r.gambits[1]
        end
    elseif r.cash-r:offerPrice("packs",1)>=floor then
        assert(r:buy("packs",1))
        for i,id in ipairs(r.pack.choices) do
            local value=score[id] or 0
            if value>top then slot,top=i,value end
        end
        if slot then assert(r:take(slot)) end
        if r.pack then assert(r:skip()) end
    end
end

local function probe(t,seed,save,surcharge,stats)
    local r=Run.new("offline")
    local last,streak=nil,0
    for n=1,11 do
        settle(r,t[n],seed+n)
        local floor=reserve(save,n)
        token(r,n,floor,stats[n])
        local offered=r:offerPrice("mail",1)
        if offered then stats.offers=stats.offers+1 end
        local repeated=last and r.mail[1]==last
        local extra=repeated and streak>=2 and surcharge or 0
        local id=choose(r,floor,extra)
        if id then
            streak=last==id and streak+1 or 1
            stats.buys=stats.buys+1
            stats.max=math.max(stats.max,streak)
            stats.extra=stats.extra+extra
            if streak>=3 then stats.third=stats.third+1 end
            stats.items[id]=(stats.items[id] or 0)+1
        else
            streak=0
        end
        last=id
    end
end

local function summarize(traces,save,surcharge)
    local stats={offers=0,buys=0,max=0,third=0,extra=0,items={}}
    for n=1,11 do stats[n]={eligible=0,shown=0,affordable=0,bought=0} end
    for _,t in ipairs(traces) do
        for i=1,samples do probe(t,80000+20*i,save,surcharge,stats) end
    end
    local name=save and "interest" or "tempo"
    if surcharge==0 then
        for n,s in ipairs(stats) do
            assert(s.shown>=s.affordable and s.affordable>=s.bought)
            print("UPGRADE_SIM",name,n,"eligibleDraw",s.eligible,"shown",s.shown,
                "affordable",s.affordable,"bought",s.bought)
        end
    end
    local items={}
    for id,count in pairs(stats.items) do items[#items+1]=id.."="..count end
    table.sort(items)
    print("MAIL_SIM",name,"surcharge",surcharge,"offers",stats.offers,"buys",stats.buys,
        "streakMax",stats.max,"thirdOrLater",stats.third,"extraPaid",stats.extra,table.concat(items,","))
end

return function()
    local state=love.math.getRandomState()
    local traces=histories()
    print("SIM","seeds",samples,"histories",#traces,"initial",4,"shops",11)
    for _,t in ipairs(traces) do
        local a,b={cash=0,interest=0,spent=0,packs=0},{cash=0,interest=0,spent=0,packs=0}
        for i=1,samples do
            local shelves={}
            basket(t,80000+20*i,true,shelves,a)
            basket(t,80000+20*i,false,shelves,b)
        end
        for _,s in ipairs({a,b}) do
            print("BASKET_SIM",t.name,s==a and "interest" or "tempo","interest",s.interest/samples,
                "spent",s.spent/samples,"packs",s.packs/samples,"cash",s.cash/samples)
        end
    end
    for _,save in ipairs({true,false}) do
        for surcharge=0,1 do summarize(traces,save,surcharge) end
    end
    love.math.setRandomState(state)
end
