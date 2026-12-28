-- Two unassisted shop routes and one short, separately logged build trial.
local Run, E = require("src.run"), require("src.effects")
local Cards, Engine = require("src.cards"), require("src.engine")
local Book = require("src.grimoire")
local function log(fmt, ...)
    print(string.format(fmt, ...))
end

local function engine()
    local e = Engine.new()
    local channel = e.commands
    e.commands = {push=function(_,s)
        if s:find("go movetime ") then
            local nodes=tonumber(os.getenv("CT_NODES")) or 600
            local limit = math.max(100, math.floor(nodes/#e.job.branches))
            s = s:gsub("go movetime %d+", "go nodes "..limit)
        end
        return channel:push(s)
    end}
    return e
end

local function think(e,r,rating)
    e:position(r.board,rating,E.rules(r))
    local deadline = love.timer.getTime()+30
    repeat
        local uci = e:update()
        if uci then return uci end
        assert(not e.error,e.error)
        assert(love.timer.getTime()<deadline,r.board:fen())
        if e.running then love.timer.sleep(.0004) end
    until false
end

local economy = {goldQ=60,goldN=65,goldP=69,goldB=64,goldR=58,check=85,
    sacrifice=91,refund=89,tripleCrown=81,C02=49,C04=71,C07=48,C15=59,C18=53}
local strength = {battery=96,phalanx=91,press=76,phoenix=86,extraPawn=100,doubleKnight=97,
    evilRook=99,queenKnight=96,doublePawn=88,rookMan=83,emperor=86,C31=80,C32=84,
    C33=79,C23=74,C21=54,C05=51,C17=55,C12=46,C27=57,C29=53,C34=58,C35=65,
    promote=98,pandemic=100,virus=83,poison=81,quake=52,hammer=32,midas=76,
    freeze=49,time=36,time2=38,time4=40,infinity=44,grimoire=85,ultimatum=82}
local function score(r,id,n)
    if not id then return -1 end
    if economy[id] then
        if id=="refund" and r:has("sacrifice") or id=="sacrifice" and r:has("refund") then return 8 end
        return economy[id]-(n>=10 and 30 or 0)
    end
    if (id=="quake" and (r:has("press") or r:has("hammer") or r:has("quake")))
        or (id=="hammer" and r:has("quake")) then return 94 end
    if id=="doubleGold" and r:has("midas") then return 66 end
    if id=="goldPoison" and r:has("poison") then return 63 end
    if id=="goldVirus" and r:has("pandemic") then return 79 end
    if id=="press" and (r:has("royalMail") or r:has("quake")) then return 99 end
    if (id=="time" or id=="time2" or id=="infinity" or id=="time4") and r.game==3 then return 74 end
    return strength[id] or 0
end

local function visit(r,n,conserve)
    local floor = conserve and (n<=9 and 20 or n==10 and 10 or 0) or 0
    log("STORE %02d $%d token=%s packs=%s offers=%s",n,r.cash,tostring(r.token),table.concat(r.packs,","),table.concat(r.offers,","))
    local function buy(group,i)
        local id = group=="token" and r.token or r[group][i]
        local price = r:offerPrice(group,i)
        assert(r:buy(group,i))
        log(" BUY %s %s $%d cash=%d",group,id,price,r.cash)
    end
    local function upgrade(id)
        local group = Cards[id].group
        if #r[group]<5 then return true end
        local weakest,lowest = nil,score(r,id,n)
        for j,old in ipairs(r[group]) do
            local s = score(r,old,n)
            if s<lowest then weakest,lowest=j,s end
        end
        if not weakest then return false end
        log(" SELL %s $%d",r[group][weakest],r:sale(group,weakest))
        return r:sell(group,weakest)
    end
    local function pick()
        while r.pack do
            local best,s=nil,0
            for i,id in ipairs(r.pack.choices) do
                local v=score(r,id,n)
                if v>s then best,s=i,v end
            end
            local id=r.pack.choices[best]
            if not id or not upgrade(id) then
                log(" SKIP refund=%d",r:refund() or 0)
                assert(r:skip())
            else
                log(" PICK %s",id)
                assert(r:take(best))
            end
        end
    end
    local function purchase(group,i)
        local id=r[group][i]
        if score(r,id,n)<56 then return end
        local reserve = economy[id] and n<9 and 0 or floor
        if r.cash-r:offerPrice(group,i)>=reserve and upgrade(id) and r:canBuy(group,i) then buy(group,i) end
    end
    local function singles()
        for i,id in ipairs(r.offers) do
            if id and score(r,id,n)<42 then
                if r:canCounter(i) then assert(r:counter(i))
                elseif r:canBarter(i) then assert(r:barter(i)) end
            end
            purchase("offers",i)
        end
    end
    if r:canBuy("token") then
        local base=Cards[r.token].base
        if base=="discount" or (r.cash-r:cost(r.token)>=floor and n<=9
            and (base=="luck" or base=="falseBottom" or base=="royalMail" or base=="space")) then buy("token") end
    end
    if r:collect() then pick() end
    for i=1,r:tokenLevel("royalMail") do purchase("mail",i) end
    singles()
    for _,i in ipairs(conserve and {2,1} or {1,2}) do
        if r:canBuy("packs",i) and r.cash-r:offerPrice("packs",i)>=floor then
            buy("packs",i)
            log(" OPEN %s dry=%d",table.concat(r.pack.choices,","),r.dryPacks)
            pick()
        end
    end
    for _=1,3 do
        if r.cash-r:price()<floor+7 then break end
        log(" REROLL $%d",r:price())
        assert(r:reroll())
        log(" NEW %s",table.concat(r.offers,","))
        singles()
    end
    local best,threshold=nil,69
    for i,id in ipairs(r.offers) do
        if score(r,id,n)>threshold then best,threshold=i,score(r,id,n) end
    end
    if best and n<11 and not (r.reserved and r.reserved.slot==best) then
        assert(r:reserve(best))
        log(" HOLD %s",r.reserved.id)
    end
    log(" LEAVE $%d jokers=%s hand=%s tokens=%s",r.cash,table.concat(r.jokers,","),table.concat(r.gambits,","),table.concat(r.tokens,","))
end

local values={P=1,N=3,B=3,R=5,Q=9,K=0}
local function material(r)
    local w,b=0,0
    for _,p in pairs(r.board.cells) do
        if p==p:upper() then w=w+values[p] else b=b+values[p:upper()] end
    end
    return w..":"..b
end

local function choose(r,trial)
    local b,e=r.board,r.effects
    if b.turn~="w" or b.again or e.controller then return end
    local function target(id)
        if id=="quake" then
            if trial then
                if e.turn==1 or e.turn>=7 then return "c7" end
            elseif e.turn==1 or e.turn>=5 then
                for _,sq in ipairs({"c7","g7","d7"}) do
                    if E.canTarget(r,id,sq) then return sq end
                end
            end
        elseif id=="hammer" or id=="poison" or id=="virus" or id=="freeze" or id=="midas" then
            local best,top=nil,0
            for sq,m in pairs(e.marks) do
                local piece=b:piece(sq)
                if (id=="midas" and piece=="Q" or id~="midas" and piece==piece:lower())
                    and (id~="hammer" or m.hp==1) and not m.virus and not m.poison and E.canTarget(r,id,sq) then
                    local v=values[piece:upper()]
                    if v>top or v==top and best and sq<best then best,top=sq,v end
                end
            end
            if top>=3 and (id~="freeze" or #r.moves>=10) then return best end
        elseif id=="pandemic" then return "c7"
        elseif id=="promote" then
            for _,sq in ipairs({"e2","d2","b2","g2","a2","f2"}) do
                if E.canTarget(r,id,sq) then return sq,"q" end
            end
        elseif id=="grimoire" then
            for _,o in ipairs(Book.options(r)) do if o.id=="virus" then return true,o.key end end
        elseif id=="ultimatum" and #r.moves==0 then return "b8","g8"
        elseif (id=="time" or id=="time2" or id=="time4" or id=="infinity") and r.clocks.w<45 and not e.infinite.w then return true end
    end
    for i,id in ipairs(r.gambits) do
        local sq,choice=target(id)
        if sq then
            if sq==true then sq=nil end
            if E.canTarget(r,id,sq,choice,i) then return i,sq,choice end
        end
    end
end

local function campaign(white,black,pace,name,seed)
    love.math.setRandomSeed(seed)
    local r=Run.new("offline")
    local trial=name=="press"
    if trial then
        r.ante=4
        for _,id in ipairs({"royalMail","press","quake"}) do assert(r:add(id)) end
    end
    log("START %s seed=%d",name,seed)
    local wins,losses,draws,totalInterest=0,0,0,0
    for n=1,trial and 2 or 12 do
        local rating,cash=r:rating(),r.cash
        assert(r:begin("w"))
        E.init(r,nil,love.math.random(1,10000000))
        local function advance(seconds)
            pace:advance(seconds)
            return r:tick(seconds)
        end
        local winner,reason
        while not winner do
            local i,sq,choice=choose(r,trial)
            if i then
                local before,id,ply=material(r),r.gambits[i],#r.moves
                winner,reason=advance(1)
                if not winner then
                    local free=r.effects.players.w.free[i]
                    assert(E.use(r,i,sq,choice,0),id)
                    log(" USE %s %s %s ply=%d material=%s->%s fen=%s",id,sq or "-",free and "free" or "paid",ply,before,material(r),r.board:fen())
                end
            else
                local move
                if #r.moves==0 and not trial then
                    move=({"e2e4","d2d4","c2c4","g1f3"})[1+(n-1)%4]
                    if not r.board:moveInfo(move,E.rules(r)) then move=nil end
                end
                if not move then
                    local me=E.controller(r)=="w"
                    move=think(me and white or black,r,me and "max" or rating)
                end
                winner,reason=advance(3)
                if not winner then assert(E.play(r,move),move.." "..r.board:fen()) end
            end
            if not winner then winner,reason=E.result(r) end
            assert(#r.moves<500)
        end
        local events={}
        for k,v in pairs(r.effects.players.w.triggered or {}) do events[#events+1]=k.."="..v end
        table.sort(events)
        log(" SAN %s",table.concat(r.san," "))
        log(" EVENTS %s",table.concat(events,","))
        local result,payout,summary=r:finish(winner,reason)
        if result=="win" then wins=wins+1 elseif result=="loss" then losses=losses+1 else draws=draws+1 end
        totalInterest=totalInterest+summary.interest
        log("GAME %s #%02d elo=%d %s %s plies=%d clocks=%.0f/%.0f start=%d gain=%d payout=%d interest=%d end=%d lives=%d",name,n,rating,result,reason,#r.moves,r.clocks.w,r.clocks.b,cash,r.cash-cash-payout,payout,summary.interest,r.cash,r.lives)
        if r.phase~="shop" then break end
        if trial then
            if n==1 then
                assert(r.mail[1]=="quake")
                log(" REBUY %s $%d",r.mail[1],r:offerPrice("mail",1))
                assert(r:buy("mail",1))
            end
        else visit(r,n,name=="interest") end
    end
    log("END %s %s wins=%d draws=%d losses=%d interest=%d cash=%d",name,r.phase,wins,draws,losses,totalInterest,r.cash)
end

return function()
    local pace=require("pace").new()
    local white=engine()
    local black=os.getenv("CT_TWO_ENGINES")=="0" and white or engine()
    local ok,err=xpcall(function()
        campaign(white,black,pace,"interest",250271)
        campaign(white,black,pace,"tempo",250272)
        campaign(white,black,pace,"press",250273)
    end,debug.traceback)
    white:close()
    if black~=white then black:close() end
    pace:report()
    assert(ok,err)
end
