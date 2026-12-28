local Run,Effects,Engine,Cards=require("src.run"),require("src.effects"),require("src.engine"),require("src.cards")
local tests={{"space","reroll"},{"falseBottom","luck"},{"royalMail","discount"},{"counteroffer","hourglass"}}
local totals={win=0,draw=0,loss=0,games=0,plies=0,restores=0,purchases=0,uses=0,returns=0}
local function log(...)
    local s={...}
    for i,v in ipairs(s) do s[i]=tostring(v) end
    print(table.concat(s," | "))
    io.stdout:flush()
end
local function checkpoint(r)
    local restored=assert(Run.restore(r:snapshot()),"restore "..r.phase)
    assert(restored.phase==r.phase and r.cash==restored.cash and r.ante==restored.ante)
    assert(table.concat(restored.tokens,",")==table.concat(r.tokens,","))
    if r.phase=="shop" then
        assert(restored:price()==r:price() and restored:counterLeft()==r:counterLeft())
        assert(restored.token==r.token and #restored.offers==#r.offers)
        for i,id in ipairs(r.offers) do
            assert(id==restored.offers[i] and r:offerPrice("offers",i)==restored:offerPrice("offers",i))
        end
        if r.mail then
            for i=1,2 do assert(r.mail[i]==restored.mail[i],"mail state") end
        end
        if r.pack then
            assert(restored.pack and #r.pack.choices==#restored.pack.choices)
            for i,id in ipairs(r.pack.choices) do assert(id==restored.pack.choices[i],"pack state") end
        end
    elseif r.phase=="match" then assert(r.board:fen()==restored.board:fen()) end
    totals.restores=totals.restores+1
    return restored
end
-- Pick shop seeds so the two evolutions come up in this small sample.
local function start(route,group)
    for seed=423100+route*1000,423999+route*1000 do
        love.math.setRandomSeed(seed)
        local r=Run.new("offline",2)
        r.ante,r.cash,r.phase=3,65,"shop"
        for _,id in ipairs(group) do
            assert(not r:add(id.."2"))
            assert(r:add(id))
            assert(r:tokenLevel(id)==1)
        end
        r:visit()
        if r.token==group[1].."2" then
            local slot
            if route==4 then
                for i,id in ipairs(r.offers) do
                    if r:cost(id)>=7 then slot=i end
                end
                if slot then assert(r:reserve(slot)) end
            end
            if route~=4 or slot then
                log("ROUTE",route,"loan",table.concat(group,"+"),"startcash",r.cash,"seed",seed,"offer",r.token)
                return checkpoint(r)
            end
        end
    end
    error("No seed for route "..route)
end
-- A terminal board (especially a flag fall) is not a resumable match.
-- Preview the seeded shop on a private copy. Real checkpoints still use Run.restore.
local function copyState(value,seen)
    if type(value)~="table" then return value end
    seen=seen or {}
    if seen[value] then return seen[value] end
    local copy=setmetatable({},getmetatable(value))
    seen[value]=copy
    for key,item in pairs(value) do copy[key]=copyState(item,seen) end
    return copy
end
local function nextShop(r,route,round,winner,reason)
    local desired=tests[route][2].."2"
    local seed=89630+route*1000+round*100
    if round==2 or route==2 and round==3 then
        local ok=false
        for offset=0,999 do
            local check=copyState(r)
            love.math.setRandomSeed(seed+offset)
            check:finish(winner,reason)
            if (round~=2 or check.token==desired) and (round~=3 or check.packs[1]=="gambits3") then
                seed,ok=seed+offset,true
                break
            end
        end
        assert(ok,"No upgrade selected for ante 4")
    end
    love.math.setRandomSeed(seed)
    local result,earned=r:finish(winner,reason)
    assert(r.phase=="shop",r.phase)
    assert(r.token==(round<3 and tests[route][round].."2" or nil),"ante offer")
    totals[result]=totals[result]+1
    totals.returns=totals.returns+1
    log("RESULT",route,round,result,reason,#r.moves,"cash",r.cash,"earned",earned,"seed",seed,"token",r.token or "-")
    return checkpoint(r)
end
local function buyUpgrade(r,id)
    local old,cost=r.cash,r:cost(id.."2")
    assert(r.token==id.."2" and r:tokenLevel(id)==1)
    assert(r:buy("token"))
    assert(r:tokenLevel(id)==2 and r:has(id) and r:has(id.."2"))
    assert(#r.tokens==2 and r.cash==old-cost and not r.token and not r:buy("token"))
    totals.purchases=totals.purchases+1
    log("UPGRADE",id,cost,"balance",r.cash)
    return checkpoint(r)
end
local function use(r,id,sq)
    for i,v in ipairs(r.gambits) do
        if v==id then
            local ok,used=Effects.use(r,i,sq,nil,0)
            assert(ok and used==id,"gambit "..id)
            totals.uses=totals.uses+1
            return
        end
    end
    error("missing "..id)
end
local function match(engine,r,route,round)
    local seed=39050+route*10+round
    love.math.setRandomSeed(seed)
    if route==3 then
        for _,id in ipairs({"freeze","time2"}) do
            if not r:has(id) then log("GAMBIT LOAN",id) assert(r:add(id)) end
        end
    end
    local rating=r:rating()
    log("BEGIN",route,round,r.ante,r.game,"rating",rating,table.concat(r.tokens,","),"seed",seed)
    assert(r:begin("w"))
    Effects.init(r,nil,seed)
    if route==3 then
        for i,id in ipairs(r.gambits) do if id=="freeze" then assert(not Effects.use(r,i,"d1",nil,0)) end end
        if round==3 then use(r,"time2") use(r,"freeze","e7")
        else use(r,"freeze","e7") use(r,"time2") end
    end
    local winner,reason=Effects.result(r)
    local clock=require("pace").new()
    while not winner do
        assert(#r.moves<600)
        clock:advance(2)
        winner,reason=r:tick(2)
        if winner then break end
        engine:position(r.board,r.board.turn=="w" and "max" or rating,Effects.rules(r))
        local untilTime=love.timer.getTime()+25
        local action
        repeat
            action=engine:update()
            assert(not engine.error,engine.error)
            assert(love.timer.getTime()<untilTime,"timeout on "..r.board:fen())
            if not action and engine.running then love.timer.sleep(.0004) end
        until action
        assert(Effects.play(r,action),action.." "..r.board:fen())
        require("observer").save(r,("t%d_%d_%03d"):format(route,round,#r.moves))
        winner,reason=Effects.result(r)
        if #r.moves==4 and not winner then r=checkpoint(r) end
    end
    clock:report()
    log("MOVES",route,round,table.concat(r.moves," "))
    log("SAN",route,round,table.concat(r.san," "))
    totals.games,totals.plies=totals.games+1,totals.plies+#r.moves
    return nextShop(r,route,round,winner,reason)
end
local function shopper(r,route,round)
    if route==1 then
        local count=2+r:tokenLevel("space")
        local first=5-2*r:tokenLevel("reroll")
        assert(#r.offers==count and r:price()==first)
        if round==1 then
            for i=1,4 do assert(r.offers[i] or i==4) end
        else
            if round==2 then assert(r:reserve(4)) end
            assert(r.reserved and r.reserved.slot==4 and r.offers[4]==r.reserved.id)
        end
        local cash=r.cash
        assert(r:reroll() and #r.offers==count and r:price()==first+1 and r.cash==cash-first)
        if round>1 then assert(r.offers[4]==r.reserved.id) end
        log("SPACE+REROLL",round,count,"offers",first,"next",r:price())
    elseif route==2 then
        local lucky=r:tokenLevel("luck")
        local expected=({{6550,2500,750,200},{5700,3000,1000,300}})[lucky]
        local packOdds=({{3575,3750,1875,800},{1800,4500,2500,1200}})[lucky]
        for i=1,4 do
            assert(r:odds(false)[i]==expected[i],table.concat(r:odds(false),","))
            assert(r:odds(true)[i]==packOdds[i],table.concat(r:odds(true),","))
        end
        local pack=Cards[r.packs[1]]
        assert(r:buy("packs",1))
        assert(#r.pack.choices==pack.count+r:tokenLevel("falseBottom"))
        assert(r.pack.remaining==pack.picks)
        log("PACK+LUCK",round,pack.id,pack.count,#r.pack.choices,"picks",r.pack.remaining,"legendary/10000",r:odds(false)[4],r:odds(true)[4],table.concat(r.pack.choices,","))
        r=checkpoint(r)
        local i=#r.pack.choices
        local id=r.pack.choices[i]
        assert(r:take(i) and r:has(id))
        if r.pack then assert(r:skip()) end
    elseif route==3 then
        local expected=round==3 and {"freeze","time2"} or {"time2","freeze"}
        local count=r:tokenLevel("royalMail")
        assert(r:cost("gambits3")==({4,2})[r:tokenLevel("discount")])
        for i=1,count do
            local cash=r.cash
            local item=expected[i]
            assert(r.mail[i]==item,tostring(r.mail[i]).." vs "..item)
            local price=r:offerPrice("mail",i)
            assert(r:buy("mail",i) and r.gambits[#r.gambits]==item and r.cash==cash-price)
            assert(not r:buy("mail",i))
            log("MAIL+DISCOUNT",round,i,item,"price",price,"normal token price",r:cost("space"))
            r=checkpoint(r)
        end
        assert(not r:canBuy("mail",count+1))
    else
        local held=r.reserved
        local cost=r:cost(held.id)
        local saved=({1,2,4})[round]
        assert(held.discount==saved,tostring(held.discount).." vs "..saved)
        assert(r:offerPrice("offers",held.slot)==cost-saved)
        local i=3-held.slot
        local times=r:tokenLevel("counteroffer")
        assert(not r:counter(held.slot) and r:counterLeft()==times)
        local cash=r.cash
        for j=1,times do
            local old=Cards[r.offers[i]]
            assert(r:canCounter(i) and r:counter(i))
            local card=Cards[r.offers[i]]
            assert(card.id~=old.id and old.kind==card.kind and old.rarity==card.rarity)
            assert(r.cash==cash and r.rerolls==0 and r:counterLeft()==times-j)
            log("COUNTER",round,j,old.id,card.id,"rarity",card.rarity)
            r=checkpoint(r)
        end
        assert(not r:counter(i))
        assert(r:reroll() and r:counterLeft()==0)
        assert(r:offerPrice("offers",held.slot)==cost-saved)
        log("HOURGLASS",round,held.id,cost,"paid offer",cost-saved)
        if round==3 then
            local before=r.cash
            assert(r:buy("offers",held.slot) and r.cash==before-cost+saved)
            assert(not r.reserved)
            assert(r:sale(Cards[held.id].group,1)==math.max(1,math.floor((cost-saved)/2)))
        end
    end
    return checkpoint(r)
end
return function()
    local e=Engine.new()
    local channel=e.commands
    e.commands={push=function(_,s)
        if s:match("go movetime ") then
            local nodes=math.max(90,math.floor(800/#e.job.branches))
            s=s:gsub("go movetime %d+","go nodes "..nodes)
        end
        channel:push(s)
    end}
    local ok,err=xpcall(function()
        for route,group in ipairs(tests) do
            local r=start(route,group)
            for round=1,3 do
                r=match(e,r,route,round)
                r=shopper(r,route,round)
                if round<=2 then r=buyUpgrade(r,group[round]) end
            end
        end
        log("DONE",totals.games,"wins",totals.win,"draws",totals.draw,"losses",totals.loss,"plies",totals.plies,"shop returns",totals.returns,"upgrades",totals.purchases,"restores",totals.restores,"gambits",totals.uses)
    end,debug.traceback)
    e:close()
    assert(ok,err)
end
