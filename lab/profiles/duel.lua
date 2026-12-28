-- One simulated decision per client action, both advancing through the actual TCP referee.
local Run,Shop,Game=require("src.run"),require("src.shop"),require("src.game")
local Network,Server=require("src.network"),require("src.server")
local Cards,Codec=require("src.cards"),require("src.codec")
local tag=os.getenv("CT_DUEL") or "base"
assert(tag:match("^[%w_]+$"))
local path=tag.."-duelo"
local function open(s,m) return assert(io.open(path..s,m)) end
local function load(s)
    local f=open(s,"rb")
    local data=f:read("*a")
    f:close()
    return Codec.decode(data)
end
local function write(s,data)
    local f=open(s,"wb")
    f:write(Codec.encode(data))
    f:close()
end
local function inventory(t)
    local out={}
    for _,id in ipairs(t) do if id then out[#out+1]=id end end
    return table.concat(out,",")
end
local function client(name,r,policy)
    local a=setmetatable({
        screen="queue",onlineRun=r,elapsed=0,policy=policy,
        prefs={name=name,win=0,draw=0,loss=0,best=0,towers=0},
        storage={save=function() return true end},
        go=function(self,screen) self.screen=screen end,
        t=function(_,s) return s end,message=function(self,s) assert(s~="Ação inválida.",s) end,
        engine={position=function() end,stop=function() end}
    },{__index=Game})
    local function log(...)
        local f=open("-"..name..".log","a")
        for i=1,select("#",...) do f:write(tostring((select(i,...)))," ") end
        f:write("\n") f:close()
    end
    a.log=log
    local function seen(source,items)
        local ids={}
        for _,id in ipairs(items) do
            if id then ids[#ids+1]=id.."."..Cards[id].rarity end
        end
        if #ids>0 then log(source,table.concat(ids," ")) end
    end
    function r:buy(group,i)
        local id=group=="token" and self.token or self[group][i]
        local ok,err=Shop.buy(self,group,i)
        if ok then
            log("BUY",id,self.cash)
            if group=="packs" then seen("PACK",self.pack.choices) end
            if id=="space" then seen("SHELF",{self.offers[#self.offers]}) end
        end
        return ok,err
    end
    function r:reroll()
        local ok,err=Shop.reroll(self)
        if ok then seen("SHELF",self.offers) end
        return ok,err
    end
    function r:take(i)
        local id=self.pack.choices[i]
        local prev={unpack(self.offers)}
        local ok,err=Shop.take(self,i)
        if ok then
            log("TAKE",id)
            for k,old in ipairs(prev) do if old~=self.offers[k] then seen("SHELF",{self.offers[k]}) end end
        end
        return ok,err
    end
    function a:connect(server,n)
        log("STAGE",n,"cash",r.cash)
        if r.phase=="shop" then
            seen("SHELF",r.offers)
            log("shop",r.token,inventory(r.packs))
            self.policy.shop(r,n,log)
            assert(not r.pack, name.." did not close pack")
        end
        if self.policy.setup then self.policy.setup(r,n,log) end
        self.income=r.cash
        log("START",r.cash,"gambits",inventory(r.gambits),"jokers",inventory(r.jokers),"tokens",inventory(r.tokens))
        r.lives=3 -- Never deplete lives in these probes. Count all losses separately.
        self.net=Network.new("127.0.0.1",server.port,name,r.ante,r.game,r)
    end
    return a
end
local function duel(a,b,n)
    local server=Server.new(0)
    local t,seq=0,0
    local clock=require("pace").new()
    local function pump()
        server:step(t)
        for _,p in ipairs({a,b}) do
            if p.net then
                p:networkStep(0)
                assert(not p.net or not p.net.error,p.net and p.net.error)
            end
        end
    end
    local function wait(pred)
        local endTime=love.timer.getTime()+4
        while not pred() do
            assert(love.timer.getTime()<endTime,"server timed out")
            pump()
            love.timer.sleep(.0001)
        end
    end
    local white=(n+(tonumber(os.getenv("CT_SWAP")) or 0))%2==1 and a or b
    local black=white==a and b or a
    white:connect(server,n)
    wait(function() return white.net.state=="waiting" end)
    black:connect(server,n)
    wait(function() return a.screen=="battle" and b.screen=="battle" end)
    while a.net do
        assert(a.run.board:fen()==b.run.board:fen() and seq<1200)
        assert(a.run.effects.turn==b.run.effects.turn)
        for _,side in ipairs({"w","b"}) do
            local x,y=a.run.effects.players[side],b.run.effects.players[side]
            assert(x.cash==y.cash and table.concat(x.gambits," ")==table.concat(y.gambits," "))
        end
        local p=a:canAct() and a or b
        assert(p:canAct())
        local action,sq,promo=p.policy.act(p.run,p:canGambit(),n,p.log)
        if type(action)=="number" then
            p.log("USE",p.run.gambits[action],sq or "-",seq,promo or "-")
            assert(p:useGambit(action,sq,promo))
            t=t+.5
        else
            assert(type(action)=="string")
            p:submit(action)
            if not p.net.pending and p.run.effects.players[p.run.side].preview==p.run.effects.turn then p:submit(action) end
            t=t+2
        end
        assert(p.net.pending)
        clock:advance(t-clock.elapsed)
        seq=seq+1
        wait(function() return not a.net and not b.net or a.received==seq and b.received==seq end)
        if not a.net or not b.net then wait(function() return not a.net and not b.net end) end
        require("observer").save(a.run,("d%02d_%03d"):format(n,seq))
    end
    clock:report()
    server:close()
    assert(a.run.board:fen()==b.run.board:fen())
    assert(a.result.reason==b.result.reason and a.result.reason~="disconnect")
    for _,p in ipairs({a,b}) do
        local r=p.run
        p.log("END",n,r.side,p.result.outcome,p.result.reason,#r.moves,"income",r.cash-p.income-p.result.reward,
            "reward",p.result.reward,"cash",r.cash)
        local me=r.effects.players[r.side]
        for _,key in ipairs({"special","triggered"}) do
            for id,count in pairs(me[key] or {}) do p.log(key,id,count) end
        end
        p.log("SAN",table.concat(r.san," "))
        p.log("UCI",table.concat(r.moves," "))
        r.lives=3
        assert((n==12 and r.phase=="won") or r.phase=="shop")
    end
    print(n,white.prefs.name,"brancas",a.result.outcome,b.result.outcome,a.result.reason,#a.run.moves,a.run.cash,b.run.cash)
end

return function()
    local first,last=tonumber(os.getenv("FROM_STAGE")) or 1,tonumber(os.getenv("TO_STAGE")) or 12
    local policies={}
    for _,name in ipairs({"A","B"}) do
        policies[name]=require("tests.team"..name)
        if first==1 then open("-"..name..".log","w"):close() end
    end
    for n=first,last do
        love.math.setRandomSeed(172159+n)
        math.randomseed(52791+n)
        local function seat(name)
            local r=n==1 and Run.new("online") or assert(Run.restore(load(name..(n-1)..".sav")))
            assert((r.ante-1)*3+r.game==n)
            return client(name,r,policies[name])
        end
        local a,b=seat("A"),seat("B")
        duel(a,b,n)
        if n<12 then
            write("A"..n..".sav",a.run:snapshot())
            write("B"..n..".sav",b.run:snapshot())
        end
    end
    for _,player in pairs(policies) do if player.close then player.close() end end
end
