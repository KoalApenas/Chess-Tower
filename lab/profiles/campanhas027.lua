-- Measure real shop receipts under a single hoarding strategy. No injected
-- offers, wins, cards or cash here. The separate paired probe starts below.
local Run, E, Engine = require("src.run"), require("src.effects"), require("src.engine")
local Chess = require("src.chess")
local first = tonumber(os.getenv("CT_FIRST")) or 1
local count = tonumber(os.getenv("CT_COUNT")) or 40
local pairsCount = tonumber(os.getenv("CT_CENTERS")) or 10

local function engine()
    local e=Engine.new()
    local channel=e.commands
    e.commands={push=function(_,cmd)
        if cmd:find("go movetime ") then
            local nodes=math.max(80,math.floor(e.budget/#e.job.branches))
            cmd=cmd:gsub("go movetime %d+","go nodes "..nodes)
        end
        channel:push(cmd)
    end}
    return e
end
local function move(e,r,rating,nodes)
    e.budget=nodes
    e:position(r.board,rating,E.rules(r))
    local stop=love.timer.getTime()+20
    repeat
        local answer=e:update()
        if answer then return answer end
        assert(not e.error and love.timer.getTime()<stop,e.error or r.board:fen())
        if e.running then love.timer.sleep(.0004) end
    until false
end

local targets={"zombie","strongVirus","pandemic","virus","quake","hammer","hammer"}
local combos={
    {"virus",1,2,4},{"pandemic",1,2,3},{"quake",1,2,4,5},{"hammers",1,2,4,6,7}
}
local function campaign(e,clock,seed)
    love.math.setRandomSeed(seed)
    local r=Run.new("offline")
    local purchases,receipts,seen,firstSeen,history={},{},{},{},{}
    local total,shops,packs,wins,losses,draws,plies=0,0,0,0,0,0,0
    local function pay(price)
        total=total+price
        return {price=price}
    end
    local function need(id)
        for k,target in ipairs(targets) do
            if id==target and not receipts[k] then return k end
        end
    end
    local function observe(id)
        if id and need(id) and not seen[id] then seen[id]=r.ante.."."..r.game end
    end
    local function take(k,bill,source)
        receipts[k]=bill
        assert(r:has(targets[k]))
        purchases[#purchases+1]=("%s=%s@%d.%d/$%d"):format(targets[k],source,r.ante,r.game,bill.price)
    end
    local function singles()
        for i,id in ipairs(r.offers) do
            observe(id)
            local k=need(id)
            if k and r:canBuy("offers",i) then
                local bill=pay(r:offerPrice("offers",i))
                assert(r:buy("offers",i))
                take(k,bill,"single")
            end
        end
    end
    local function pack(slot)
        if not r:canBuy("packs",slot) then return end
        local bill=pay(r:offerPrice("packs",slot))
        packs=packs+1
        assert(r:buy("packs",slot))
        while r.pack do
            local pick,best
            for i,id in ipairs(r.pack.choices) do
                observe(id)
                local k=need(id)
                if k and (not best or k<best) then pick,best=i,k end
            end
            if not pick then assert(r:skip()) break end
            assert(r:take(pick))
            take(best,bill,"pack"..packs)
        end
    end
    local function visit()
        shops=shops+1
        if (r.token=="discount" or r.token=="discount2" or r.token=="luck" or r.token=="falseBottom")
            and r:canBuy("token") and r.ante<4 then
            pay(r:offerPrice("token"))
            assert(r:buy("token"))
        end
        singles()
        if receipts[1] and receipts[2] then pack(1) pack(2) else pack(2) pack(1) end
        for _=1,2 do
            if r.cash<r:price()+12 then break end
            pay(r:price())
            assert(r:reroll())
            singles()
        end
        for i,id in ipairs(r.offers) do
            if need(id) then
                if not r.reserved or r.reserved.slot~=i then assert(r:reserve(i)) end
                break
            end
        end
        for _,set in ipairs(combos) do
            local bills,cost={},0
            for j=2,#set do
                local bill=receipts[set[j]]
                if not bill then cost=nil break end
                if not bills[bill] then bills[bill]=true cost=cost+bill.price end
            end
            if cost and not firstSeen[set[1]] then
                firstSeen[set[1]]=("%d.%d/$%d/$%d"):format(r.ante,r.game,cost,total)
            end
        end
    end
    for stage=1,12 do
        local rating=r:rating()
        assert(r:begin("w"))
        E.init(r,nil,seed+stage)
        local w,why
        while not w do
            clock:advance(.5)
            w,why=r:tick(.5)
            if not w then
                assert(E.play(r,move(e,r,r.board.turn=="w" and "max" or rating,180)))
                w,why=E.result(r)
            end
            assert(#r.moves<750)
        end
        plies=plies+#r.moves
        local outcome=r:finish(w,why)
        if outcome=="win" then wins=wins+1 elseif outcome=="loss" then losses=losses+1 else draws=draws+1 end
        history[#history+1]=outcome:sub(1,1)..#r.moves
        if r.phase~="shop" then break end
        visit()
    end
    local observed={}
    for _,id in ipairs({"zombie","strongVirus","pandemic","virus","quake","hammer"}) do
        if seen[id] then observed[#observed+1]=id.."@"..seen[id] end
    end
    print("RUN",seed,r.phase,wins,draws,losses,plies,shops,packs,total,firstSeen.virus or "-",
        firstSeen.pandemic or "-",firstSeen.quake or "-",firstSeen.hammers or "-",
        table.concat(observed,","),table.concat(purchases,","),table.concat(history,","))
end

-- Each pair resumes one snapshot just before the printed copy is used.
-- Both centers face the same escape, captures, marks and cooldowns.
local value={P=1,N=3,B=3,R=5,Q=9,K=0}
local function enemy(p,side)
    return (p==p:upper())~=(side=="w")
end
local function material(r)
    local own,other,queen=0,0,"-"
    for sq in pairs(r.effects.marks) do
        local p=r.board:piece(sq)
        local v=value[p:upper()]
        if enemy(p,r.side) then
            other=other+v
            if v==9 then queen=sq end
        else own=own+v end
    end
    return own,other,queen
end
local function score(r,center)
    local score=0
    for sq,m in pairs(r.effects.marks) do
        if m.hp+(m.shield and 1 or 0)<=2 and E.areaHit(r,"quake",center,sq,1) then
            local p=r.board:piece(sq)
            score=score+value[p:upper()]*(enemy(p,r.side) and 1 or -1)
        end
    end
    return score
end
local function choose(r,fixed)
    local chosen,best=fixed,score(r,fixed)
    for file=97,104 do
        for rank=1,8 do
            local sq=string.char(file)..rank
            local v=score(r,sq)
            if v>best then chosen,best=sq,v end
        end
    end
    return chosen
end
local function probe(e,clock,k,side)
    love.math.setRandomSeed(270000+k)
    local r=Run.new("offline",2,2200,side)
    assert(r:add("press") and r:add("quake"))
    assert(r:begin(side))
    local fixed=side=="w" and "c7" or "c2"
    if side=="b" then r.board=Chess.new((Chess.START:gsub(" w "," b "))) end
    E.init(r,nil,270000+k)
    assert(E.use(r,1,fixed))
    local firstMove=({"e2e4","d2d4","c2c4","g1f3","b1c3"})[(k-1)%5+1]
    if side=="b" then firstMove=firstMove:gsub("%d",function(n) return tostring(9-tonumber(n)) end) end
    local nodes=k<=5 and 600 or 1200
    local function ply(state,forced)
        clock:advance(1)
        local w,why=state:tick(1)
        if w then return w,why end
        assert(E.play(state,forced or move(e,state,state.board.turn==side and 1800 or 2200,nodes)))
        return E.result(state)
    end
    for n=1,6 do assert(not ply(r,n==1 and firstMove or nil)) end
    local snapshot=r:snapshot()
    assert(r.effects.turn==7 and r.board.turn==side and E.printedQuake(r,1))
    for _,mode in ipairs({"fixed","adaptive"}) do
        local a=assert(Run.restore(snapshot))
        assert(a.board:fen()==r.board:fen() and E.printedQuake(a,1))
        local sq=mode=="fixed" and fixed or choose(a,fixed)
        local predicted=score(a,sq)
        local own,other,queen=material(a)
        assert(E.use(a,1,sq))
        local mine,theirs,after=material(a)
        assert(predicted==other-theirs-(own-mine))
        local w,why=E.result(a)
        while not w do w,why=ply(a) end
        local outcome=a:finish(w,why)
        print("PAIR",k,side,firstMove,nodes,mode,fixed,queen,sq,other-theirs,own-mine,
            predicted,after,outcome,why,#a.moves,r.board:fen(),table.concat(a.san," "))
    end
end

return function()
    local e=engine()
    local clock=require("pace").new()
    local ok,err=xpcall(function()
        print("runFields","seed","phase","wins","draws","losses","plies","shops","packs","gross",
            "virus","pandemic","quake","hammers","firstOffers","receipts","games")
        for k=first,first+count-1 do campaign(e,clock,270000+k) end
        print("pairFields","id","side","move","nodes","mode","firstCenter","queen","secondCenter",
            "damage","friendly","net","queenAfter","outcome","reason","plies","fen","san")
        for k=1,pairsCount do
            for _,side in ipairs({"w","b"}) do probe(e,clock,k,side) end
        end
    end,debug.traceback)
    e:close()
    clock:report()
    assert(ok,err)
end
