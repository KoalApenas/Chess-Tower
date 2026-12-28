-- As brancas fazem o ataque do pastor de memória e não procuram respostas.
-- Todas as compras passam pela loja. As duas políticas começam sem cartas.
local Run, E = require("src.run"), require("src.effects")
local Cards, Engine = require("src.cards"), require("src.engine")
local Book, Pace = require("src.grimoire"), require("pace")

local function enemy()
    local bot=Engine.new()
    local channel=bot.commands
    bot.commands={push=function(_,s)
        if s:find("go movetime ") then
            local nodes=math.max(1,math.floor(350/#bot.job.branches))
            s=s:gsub("go movetime %d+","go nodes "..nodes)
        end
        return channel:push(s)
    end}
    return bot
end

local function reply(bot,r)
    assert(r.board.turn=="b")
    bot:position(r.board,r:rating(),E.rules(r))
    local deadline=love.timer.getTime()+20
    repeat
        local m=bot:update()
        if m then return m end
        assert(not bot.error,bot.error)
        assert(love.timer.getTime()<deadline,r.board:fen())
        if bot.running then love.timer.sleep(.001) end
    until false
end

local values={p=1,n=3,b=3,r=5,q=9}
local opening={"e2e4","f1c4","d1h5","h5f7"}
local function move(r,rng)
    local b,best,choice=r.board,-math.huge
    local k=b.kings.b
    for _,m in ipairs(b:legal(E.rules(r))) do
        local to,from=m:sub(3,4),m:sub(1,2)
        local dx=math.abs(to:byte(1)-96-k%10)
        local dy=math.abs(to:byte(2)-48-math.floor(k/10))
        local v=values[b:piece(to)] or 0
        local score=10*v+(m:sub(5)=="q" and 85 or 0)+rng:random()*4
        score=score-.45*(dx+dy)+(b:piece(from)=="K" and -3 or 0)
        if m==opening[math.floor(#r.moves/2)+1] then score=score+19 end
        if r:has("C04") and #r.moves<4 and m=="d2d4" then score=score+21 end
        if r.effects.marks[from].gold and v>0 then score=score+7 end
        if score>best then best,choice=score,m end
    end
    return assert(choice,b:fen())
end

local function area(r,id)
    local best,target=0
    for file=98,103 do for row=2,7 do
        local center=string.char(file)..row
        local score=0
        for sq,mark in pairs(r.effects.marks) do
            if E.areaHit(r,id,center,sq) then
                local p=r.board:piece(sq)
                score=score+(values[p] or -values[p:lower()])*(mark.hp<=2 and 3 or 1)
            end
        end
        if score>best then best,target=score,center end
    end end
    return target
end

local function cast(r)
    local function use(id,sq,choice)
        for i,card in ipairs(r.gambits) do
            if card==id and E.use(r,i,sq,choice) then
                print("USE",#r.moves,id,sq or "-",choice or "-")
                return true
            end
        end
    end
    if r:has("grimoire") then
        for _,item in ipairs(Book.options(r)) do
            if item.id=="virus" then return use("grimoire",nil,item.key) end
        end
    end
    for _,id in ipairs({"pandemic","quake"}) do
        if r:has(id) and use(id,area(r,id)) then return true end
    end
    for _,sq in ipairs({"e2","d2","c2","f2"}) do
        if use("promote",sq,"q") then return true end
    end
    for _,sq in ipairs({"d1","e2","f1","g1"}) do
        if use("midas",sq) then return true end
    end
    for _,id in ipairs({"virus","poison","hammer","freeze","ultimatum"}) do
        if r:has(id) and (id~="freeze" or #r.moves>=6) then
            local targets={}
            for sq,mark in pairs(r.effects.marks) do
                local v=values[r.board:piece(sq)]
                if v and E.canTarget(r,id,sq) and (id~="poison" or not mark.virus) then
                    if id=="hammer" and mark.hp==1 then v=v+12 end
                    targets[#targets+1]={sq=sq,v=v}
                end
            end
            table.sort(targets,function(a,b) return a.v>b.v or a.v==b.v and a.sq<b.sq end)
            local a,b=targets[1],targets[2]
            if a and (id~="ultimatum" or b) and use(id,a.sq,id=="ultimatum" and b.sq or nil) then return true end
        end
    end
    if use("G10","e7") or use("G11","f8") or use("G27","e4") then return true end
    if #r.moves>=6 and use("cavalier") then return true end
    if r.game==3 or r.clocks.w<45 then
        for _,id in ipairs({"infinity","time4","time2","time"}) do if use(id) then return true end end
    end
end

local weights={
    evilRook=115,battery=110,phoenix=107,extraPawn=103,doubleKnight=101,phalanx=96,
    press=94,queenKnight=95,doublePawn=92,C31=88,check=97,refund=105,sacrifice=102,
    sadist=94,goldP=88,goldR=71,goldB=70,goldN=70,goldQ=65,C04=91,C24=66,
    C25=67,C28=70,C29=73,C18=65,C12=63,C13=61,C27=65,timeBoost=75,
    pandemic=115,promote=110,grimoire=105,ultimatum=107,virus=93,poison=89,
    midas=88,quake=72,hammer=48,time=69,time2=71,time4=74,infinity=77,freeze=73,
    G10=41,G11=42,G27=56,cavalier=52,
}
local function rank(r,id)
    if not id then return 0 end
    if id=="hammer" and (r:has("quake") or r:has("C25")) then return 90 end
    if id=="poison" and r:has("goldPoison") then return 104 end
    if id=="goldPoison" and r:has("poison") then return 95 end
    if (id=="strongVirus" or id=="zombie" or id=="goldVirus") and
        (r:has("virus") or r:has("pandemic")) then return 105 end
    return weights[id] or 0
end

local function list(items)
    local out={}
    for i,id in ipairs(items) do out[i]=id or "-" end
    return table.concat(out,",")
end

local function pick(r)
    while r.pack do
        local best,index=0
        for i,id in ipairs(r.pack.choices) do
            local value=rank(r,id)
            if value>best and r:canTake(i) then best,index=value,i end
        end
        print("PICK",list(r.pack.choices),index and r.pack.choices[index] or "skip")
        if index then assert(r:take(index)) else assert(r:skip()) end
    end
end

local function shop(r,save)
    local function buy(group,i)
        local id=group=="token" and r.token or r[group][i]
        local price=r:offerPrice(group,i)
        assert(r:buy(group,i))
        print("BUY",group,id,price,r.cash)
        pick(r)
    end
    print("SHOP",r.ante,r.game,r.cash,r.token or "-",list(r.offers),list(r.packs))
    if r.perks.collector then assert(r:collect()) pick(r) end
    local prefer=save or r.token=="discount" or r.token=="luck" or r.cash>=20
    if prefer and r:canBuy("token") then buy("token") end
    local hold=save and r.token and r.game~=3 and r.lives>1
    if not hold then
        for i,id in ipairs(r.offers) do
            if rank(r,id)<55 and r:canCounter(i) then
                assert(r:counter(i))
                print("COUNTER",id,r.offers[i])
            end
        end
        for _,group in ipairs({"mail","offers"}) do
            for i,id in ipairs(r[group]) do
                if rank(r,id)>=80 and r:canBuy(group,i) then buy(group,i) end
            end
        end
        for _,i in ipairs({2,1}) do
            if #r[Cards[r.packs[i]].family]<5 and r:canBuy("packs",i) then buy("packs",i) end
        end
        for i,id in ipairs(r.offers) do
            if rank(r,id)>=61 and r:canBuy("offers",i) then buy("offers",i) end
        end
    end
    for i,id in ipairs(r.offers) do
        if rank(r,id)>=75 and (not r.reserved or rank(r,id)>rank(r,r.reserved.id)) then
            assert(r:reserve(i))
            print("RESERVE",id)
        end
    end
    print("LEAVE",r.cash,list(r.jokers),list(r.gambits),list(r.tokens))
end

local function campaign(bot,clock,seed,save)
    local mode=save and "poupar" or "pacotes"
    local r=Run.new("offline")
    local tally={win=0,draw=0,loss=0}
    print("START",seed,mode)
    for stage=1,12 do
        love.math.setRandomSeed(seed+stage)
        local rng=love.math.newRandomGenerator(seed+stage)
        assert(r:begin("w"))
        E.init(r,nil,love.math.random(1,10000000))
        local rating=r:rating()
        local cash=r.cash
        local winner,reason
        repeat
            local white=r.board.turn=="w"
            local seconds=white and 3 or 2
            clock:advance(seconds)
            winner,reason=r:tick(seconds)
            if not winner then
                if not (white and not r.board.again and #r.gambits>0 and cast(r)) then
                    local uci=white and move(r,rng) or reply(bot,r)
                    assert(E.play(r,uci),uci.." "..r.board:fen())
                end
                winner,reason=E.result(r)
            end
        until winner
        print("SAN",table.concat(r.san," "))
        print("MOVES",table.concat(r.moves," "))
        local earned=r.cash-cash
        local result,reward,detail=r:finish(winner,reason)
        tally[result]=tally[result]+1
        print("END",seed,mode,stage,rating,result,reason,#r.moves,r.lives,
            cash,earned,reward,detail.interest,r.cash,r.clocks.w,r.clocks.b)
        if r.phase~="shop" then break end
        shop(r,save)
    end
    print("FINAL",seed,mode,tally.win,tally.draw,tally.loss,r.phase,r.cash)
end

return function()
    local bot=enemy()
    local ok,msg=xpcall(function()
        local clock=Pace.new()
        for _,seed in ipairs({73500,73600}) do
            campaign(bot,clock,seed,false)
            campaign(bot,clock,seed,true)
        end
        clock:report()
    end,debug.traceback)
    bot:close()
    assert(ok,msg)
end
