local Run=require("src.run")
local Cards=require("src.cards")
local Effects=require("src.effects")
local Codec=require("src.codec")

local function shop(...)
    local r=Run.new("offline")
    for _,id in ipairs({...}) do assert(r:add(id)) end
    r.cash,r.phase=150,"shop"
    r:visit()
    return r
end

local function resume(r)
    return assert(Run.restore(r:snapshot()))
end

local function families()
    for _,base in ipairs(Cards.tokens) do
        local up=Cards[base].upgrade
        if up then
            local r=shop()
            assert(r:tokenWeight(base)==100 and r:tokenWeight(up)==0)
            r.token=up
            assert(not r:buy("token") and r.cash==150)
            r.token=base
            assert(r:buy("token") and not r.token and r.cash==140)
            assert(r:tokenWeight(base)==0 and r:tokenWeight(up)==75)
            r:visit()
            assert(not r.token)
            r.ante=2
            r:visit()
            assert(r:tokenWeight(r.token)>0)
            r.token=up
            r=resume(r)
            assert(r:buy("token") and r.cash==(base=="discount" and 135 or 130))
            r=resume(r)
            assert(#r.tokens==1 and r.tokens[1]==up and r:has(base) and r:has(up))
            assert(r:tokenWeight(base)==0 and r:tokenWeight(up)==0)
            assert(not r:add(up) and not r:add(base))
        end
    end
    local r=Run.new("test")
    for _,id in ipairs(Cards.tokens) do
        if Cards[id].level==2 then assert(r:add(id)) end
    end
    r:visit()
    assert(not r.token and #r.tokens==8)
end

local function priceAndOdds()
    local r=shop("reroll","discount","luck")
    assert(r:price()==3 and r:cost("battery")==10 and r:cost("space")==5)
    assert(r:add("reroll2") and r:add("discount2") and r:add("luck2"))
    assert(r:price()==1 and r:reroll() and r:price()==2)
    assert(r:cost("battery")==5 and r:cost("space")==3 and r:cost("time")==1)
    assert(table.concat(r:odds(false),",")=="5700,3000,1000,300")
    assert(table.concat(r:odds(true),",")=="1800,4500,2500,1200")
    r.perks.front,r.perks.book=true,true
    assert(r:cost("battery")==1 and r:cost("time")==1)
end

local function bottom()
    for level=1,2 do
        for _,id in ipairs(Cards.packs) do
            local r=shop("falseBottom")
            if level==2 then assert(r:add("falseBottom2")) end
            r.packs[1],r.dryPacks=id,9
            assert(r:buy("packs",1))
            r=resume(r)
            local count=Cards[id].count+level
            assert(#r.pack.choices==count and r.pack.remaining==Cards[id].picks)
            local rare=false
            for _,card in ipairs(r.pack.choices) do
                if Cards[card].rarity==4 then rare=true end
            end
            assert(rare and r.dryPacks==0 and r:take(count))
            if r.pack then assert(r:take(1)) end
            assert(not r.pack)
            r.perks.collector=true
            assert(r:collect() and #r.pack.choices==2 and r.dryPacks==0)
        end
    end
end

local function held()
    local r=shop("space","hourglass")
    r.token="space2"
    assert(r:buy("token") and #r.offers==4)
    r.offers[4]="battery"
    assert(r:reserve(4) and r:offerPrice("offers",4)==20)
    assert(r:reroll() and r:offerPrice("offers",4)==20)
    r=resume(r)
    assert(r:begin())
    r=resume(r)
    r:finish("draw","material")
    assert(r.offers[4]=="battery" and r:offerPrice("offers",4)==19)
    assert(r:add("hourglass2") and r:offerPrice("offers",4)==19)
    r:visit()
    assert(r:offerPrice("offers",4)==17 and r:cost("battery")==20)
    r=resume(r)
    r.cash=17
    assert(r:buy("offers",4) and r.cash==0 and r:sale("jokers",1)==8)
    assert(not r.reserved)
    r.offers={"quake","quake"}
    assert(r:reserve(1))
    r:visit()
    r.offers[2]="quake"
    assert(r:offerPrice("offers",1)==3 and r:offerPrice("offers",2)==5)
    assert(r:reserve(2) and r:offerPrice("offers",2)==5)
    for _=1,3 do r:visit() end
    assert(r:offerPrice("offers",2)==1)
end

local function mail()
    local r=shop("time","time2","time2")
    assert(r:begin())
    Effects.init(r,{gambits={"time4"}},987)
    assert(not Effects.use(r,5) and #r.mail==0)
    assert(Effects.use(r,1) and Effects.use(r,1))
    r=resume(r)
    assert(r.mail[1]=="time2" and r.mail[2]=="time")
    assert(Effects.use(r,1) and Effects.play(r,"e2e4") and Effects.use(r,1))
    assert(r.mail[1]=="time2" and r.mail[2]=="time2")
    r:finish("draw","material")
    assert(not r:buy("mail",1))
    r.token="royalMail"
    assert(r:buy("token") and not r:buy("mail",2))
    assert(r:buy("mail",1) and not r:buy("mail",1))
    r=resume(r)
    assert(r:add("royalMail2") and r:reroll() and r:buy("mail",2) and #r.gambits==2)
    assert(not r:buy("mail",2) and r:begin() and #r.mail==0)
    r:finish("draw","material")
    assert(not r:canBuy("mail",1))
end

local function counter()
    local r=shop("C29","counteroffer")
    r.offers={"battery","freeze"}
    r.perks.front=true
    assert(r:reserve(2) and not r:counter(2))
    assert(r:counter(1) and r:counterLeft()==0 and not r:counter(1))
    local id=r.offers[1]
    assert(id~="battery" and Cards[id].kind=="joker" and Cards[id].rarity==4)
    assert(r:add("counteroffer2") and r:counterLeft()==1)
    assert(r:reserve(2) and r:counter(2) and r:canBarter(2))
    assert(Cards[r.offers[2]].rarity==1 and Cards[r.offers[2]].kind=="gambit")
    assert(r.cash==150 and r.rerolls==0 and r.perks.front and r.dryPacks==0)
    r=resume(r)
    assert(r:reroll() and not r:counter(1))
    r:visit()
    assert(r:counterLeft()==2 and r:buy("packs",1) and not r:counter(1))
end

local function legacy()
    local r=shop("space","reroll","discount","luck")
    r.offers[3]="time2"
    assert(r:reserve(3))
    local saved=r:snapshot()
    local state=Codec.decode(saved.state)
    state.mail=nil
    saved.state=Codec.encode(state)
    local old=assert(Run.restore(saved))
    assert(old:price()==3 and old:offerPrice("offers",3)==old:cost("time2") and #old.mail==0)
    state.tokens[2]="space2"
    saved.state=Codec.encode(state)
    assert(not Run.restore(saved))
end

return function()
    local state=love.math.getRandomState()
    love.math.setRandomSeed(25016)
    families()
    priceAndOdds()
    bottom()
    held()
    mail()
    counter()
    legacy()
    love.math.setRandomState(state)
    print("OK  8 famílias, evolução 100/75, pacotes, reserva, recompra, trocas e salvamentos antigos")
end
