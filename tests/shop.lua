local Cards = require("src.cards")
local Run = require("src.run")
local Codec = require("src.codec")

local function catalog()
    local function check(group,counts,prices)
        local found={0,0,0,0}
        for _,id in ipairs(Cards[group]) do
            local c=Cards[id]
            assert(c.id==id and c.group==group and c.price==prices[c.rarity])
            assert(#c.name>0 and #c.en>0 and #c.desc>0 and #c.descEn>0)
            found[c.rarity]=found[c.rarity]+1
        end
        assert(table.concat(found,",")==counts)
    end
    check("gambits","26,20,12,9",{1,2,5,10})
    check("jokers","26,16,12,11",{4,7,10,20})
    assert(not Cards.C06)
    check("tokens","16,0,0,0",{10})
    check("packs","2,2,2,0",{4,6,8})
end

local function visit()
    local r=Run.new("offline")
    assert(not r:buy("offers",1))
    r:begin()
    r:finish("w","mate")
    assert(r.cash==9 and r.phase=="shop" and r.token and #r.offers==2 and #r.packs==2)
    r.cash=200
    return r
end

local function restore(r)
    local copy=assert(Run.restore(r:snapshot()))
    assert(copy.cash==r.cash and copy.phase==r.phase and copy.token==r.token)
    for _,group in ipairs({"offers","gambits","jokers","tokens","packs"}) do
        assert(#copy[group]==#r[group])
        for i,id in ipairs(r[group]) do assert(id==copy[group][i]) end
    end
    assert(copy.price and copy:price()==r:price())
    return copy
end

local function inventory()
    local r=visit()
    r.offers={"mistress","sadist"}
    r.cash=4
    assert(not r:canBuy("offers",1) and not r:buy("offers",1) and r.cash==4)
    r.cash=100
    assert(r:buy("offers",1) and r.cash==95 and r.gambits[1]=="mistress")
    assert(not r:buy("offers",1) and r.cash==95)
    assert(r:buy("offers",2) and r.cash==88 and r:sale("jokers",1)==3)
    assert(not r:add("sadist") and not r:add("invalid"))
    r.token="discount"
    assert(r:buy("token") and r.cash==78 and not r:buy("token"))
    assert(r:cost("gambits1")==2 and r:cost("space")==5)
    assert(r:cost("time")==1 and r:cost("mistress")==3)
    r.offers={"mistress","time"}
    assert(r:buy("offers",1) and r.cash==75)
    assert(r:buy("offers",2) and r.cash==74)
    assert(r:sale("gambits",1)==2 and r:sale("gambits",2)==1)
    assert(r:swap("gambits",1,2))
    r=restore(r)
    assert(r:sale("gambits",1)==1 and r:sale("gambits",2)==2)
    assert(r:sell("gambits",1) and r.cash==75 and r:sale("gambits",1)==2)
    assert(r:sell("jokers",1) and r.cash==78 and not r:sell("jokers",1))
    assert(not r:sell("tokens",1) and not r:swap("tokens",1,1))
    assert(r:begin())
    assert(not r:sell("gambits",1))
    assert(r:remove("gambits",1) and r.gambits[1]=="time" and r.paid.gambits[1]==1)
end

local function tokens()
    local r=visit()
    assert(table.concat(r:odds(false),",")=="7400,2000,500,100")
    assert(table.concat(r:odds(true),",")=="5350,3000,1250,400")
    r.token="space"
    local p1,p2=r.packs[1],r.packs[2]
    assert(r:reroll() and r.cash==195 and r:price()==6 and r.token=="space")
    assert(r:buy("token") and #r.offers==3 and not r.token)
    assert(r:reroll() and #r.offers==3 and not r.token and r.packs[1]==p1 and r.packs[2]==p2)
    r=restore(r)
    r:begin()
    r:finish("draw","material")
    assert(r.game==3 and r.ante==1 and not r.token and r:price()==5)
    r:begin()
    r:finish("b","resign")
    assert(r.game==1 and r.ante==2 and r.token and r.token~="space")
    local offer=r.token
    r:begin()
    r:finish("w","mate")
    assert(r.token==offer)
    r.token="reroll"
    assert(r:buy("token") and r:price()==3)
    assert(r:reroll() and r:price()==4)
    assert(r:add("luck"))
    assert(table.concat(r:odds(false),",")=="6550,2500,750,200")
    assert(table.concat(r:odds(true),",")=="3575,3750,1875,800")
    for _=1,3 do r:begin() r:finish("w","mate") end
    assert(r.ante==3 and r:tokenWeight(r.token)>0)
    r.token="discount"
    assert(r:buy("token"))
    for _=1,3 do r:begin() r:finish("w","time") end
    assert(r.ante==4 and #r.tokens==4 and r:tokenWeight(r.token)>0)
end

local function packs()
    for _,id in ipairs(Cards.packs) do
        local card,r=Cards[id],visit()
        r.packs[1]=id
        assert(r:buy("packs",1) and r.cash==200-card.price)
        assert(not r:buy("packs",2) and not r:reroll() and not r:begin())
        assert(r.pack.remaining==card.picks and #r.pack.choices==card.count)
        local seen={}
        for _,choice in ipairs(r.pack.choices) do
            assert(Cards[choice].group==card.family)
            if card.family=="jokers" then assert(not seen[choice]) end
            seen[choice]=true
        end
        local first=r.pack.choices[1]
        assert(r:canTake(1) and r:take(1))
        assert(not r:take(1) and r[card.family][1]==first)
        if card.picks==2 then
            local copy=restore(r)
            assert(copy.pack.remaining==1 and not copy.pack.choices[1])
            for i=2,4 do assert(r.pack.choices[i]==copy.pack.choices[i]) end
            assert(copy:skip() and not copy.pack and #copy[card.family]==1)
            assert(r:take(2) and not r:take(3))
        end
        assert(not r.pack and not r:skip() and not r:buy("packs",1))
        assert(#r[card.family]==card.picks and r.cash==200-card.price)
    end

    local r=visit()
    for i=1,5 do
        assert(r:add("time") and r:add(Cards.jokers[i]))
    end
    assert(not r:add("time") and not r:add("monitor"))
    r.offers={"time","monitor"}
    assert(not r:buy("offers",1) and not r:buy("offers",2))
    assert(r:buy("packs",2) and not r:canTake(1) and not r:take(1))
    assert(r:skip() and not r.pack and #r.jokers==5)
    assert(r:buy("packs",1) and not r:take(1) and r:skip())
end

local function salesInPack()
    local r=visit()
    for _,id in ipairs({"infinity","time","time","freeze","hammer",
        "timeBoost","strongVirus","monitor","goldPoison","sadist","discount"}) do
        assert(r:add(id))
    end
    r.offers={"goldQ","time"}
    r.packs={"gambits3","jokers3"}
    assert(r:buy("packs",2) and r.cash==196 and not r:canTake(1))
    r.pack.choices={"goldQ","goldP","goldN","goldPromo"}
    assert(r:sell("jokers",3) and r.cash==199)
    assert(r:sell("gambits",1) and r.cash==204)
    assert(not r:sell("tokens",1) and not r:sell("offers",1))
    assert(r.pack.remaining==2 and table.concat(r.pack.choices,",")=="goldQ,goldP,goldN,goldPromo")
    assert(r:take(1) and r:has("goldQ") and r.cash==204)
    local replacement=r.offers[1]
    assert(replacement~="goldQ" and Cards[replacement].kind=="joker")
    assert(r:cost(replacement)==r:cost("goldQ") and r.offers[2]=="time")
    assert(not r:reroll() and not r:buy("offers",1) and not r:buy("packs",1))
    r=restore(r)
    assert(not r:canTake(2) and r:sale("jokers",5)==1)
    assert(r:sell("jokers",5) and not r:sell("jokers",5) and r.cash==205)
    assert(not r:take(1) and r.pack.remaining==1 and r:take(2) and not r.pack)
    assert(r:has("goldP") and r.offers[1]==replacement and r.cash==205 and r:price()==5)

    assert(r:buy("packs",1) and r.cash==201)
    r.pack.choices={"time","time","time","time"}
    assert(r:take(1) and #r.gambits==5 and not r:take(2))
    assert(r:sell("gambits",1) and r.cash==202)
    r=restore(r)
    assert(not r:take(1) and r:canTake(2) and r:skip() and not r.pack)
    assert(#r.gambits==4 and r.cash==202 and not r:buy("packs",1))
end

local function legacyOffers()
    local r=visit()
    assert(r:add("goldQ") and r:add("goldP"))
    -- A save from before shelf conflicts were repaired. Loading the same
    -- file twice must preserve all unrelated offers, choices and payments.
    r.offers={"goldQ","goldB",false}
    r.packs[2]=false
    r.pack={id="jokers3",choices={false,"goldP","goldR","sadist"},remaining=1}
    r.rerolls=3
    local save=r:snapshot()
    local state=love.math.getRandomState()
    local a,b=assert(Run.restore(save)),assert(Run.restore(save))
    assert(love.math.getRandomState()==state)
    assert(a.offers[1]==b.offers[1] and a.pack.choices[2]==b.pack.choices[2])
    assert(a.offers[1]~=a.pack.choices[2] and not a:has(a.offers[1]) and a:canTake(2))
    assert(a.offers[2]=="goldB" and not a.offers[3] and not a.packs[2])
    assert(a.pack.choices[3]=="goldR" and a.pack.choices[4]=="sadist")
    assert(not a:take(1) and a.pack.remaining==1 and a.cash==200 and a:price()==8)
    assert(restore(a):take(2))
end

local function repeatedDraws()
    local state=love.math.getRandomState()
    love.math.setRandomSeed(8371)
    local r=visit()
    assert(r:add("goldQ") and r:add("goldR") and r:add("space"))
    local duplicatePack,duplicateOffer,soldAgain=false,false,false
    for round=1,256 do
        if round==129 then assert(r:sell("jokers",1)) end
        r.cash=100
        r:visit()
        r.packs={"gambits3","jokers3"}
        for i=0,2 do
            if i>0 then assert(r:buy("packs",i)) end
            local seen={}
            for _,id in ipairs(i==0 and r.offers or r.pack.choices) do
                if Cards[id].kind=="joker" then
                    assert(not seen[id] and not r:has(id))
                    if id=="goldQ" then soldAgain=true end
                elseif seen[id] then
                    if i==0 then duplicateOffer=true else duplicatePack=true end
                end
                seen[id]=true
            end
            if i>0 then assert(r:skip()) end
        end
    end
    love.math.setRandomState(state)
    assert(not duplicatePack and duplicateOffer and soldAgain)
end

local function protection()
    local r=Run.new("offline")
    r.phase,r.cash="shop",100
    r:visit()
    r.offers={"time","extraPawn"}
    assert(not r:reserve(3) and r:reserve(1) and r:reserve(2))
    assert(r:reroll() and r.offers[2]=="extraPawn" and r.cash==95)
    assert(r:begin())
    r=assert(Run.restore(r:snapshot()))
    r:finish("draw","stalemate")
    r=restore(r)
    assert(r.offers[2]=="extraPawn" and r:reserve(2) and not r.reserved)
    assert(r:reserve(2) and r:buy("offers",2) and not r.reserved)
    r.offers={"time","monitor"}
    assert(r:reserve(2))
    r.pack={id="jokers1",remaining=1,choices={"monitor","goldB"}}
    assert(not r:reserve(1) and r:take(1) and not r.reserved and r.offers[2]~="monitor")
    assert(r:add("space"))
    r.offers[3]="freeze"
    assert(r:reserve(3) and r:reroll() and r.offers[3]=="freeze")
    assert(r:reserve(3) and not r.reserved)
    local old=r:snapshot()
    local stateBefore=Codec.decode(old.state)
    stateBefore.dryPacks=nil
    stateBefore.perks,stateBefore.stamps,stateBefore.pocket=nil,nil,nil
    old.state=Codec.encode(stateBefore)
    local legacy=assert(Run.restore(old))
    assert(legacy.dryPacks==0 and legacy.stamps==0 and legacy.pocket==0 and legacy:discount()==0)

    -- Guarantee applies across both pack families. Even a skipped legendary
    -- breaks the streak. Restoring a shop or a pack must not reroll the reward.
    local state=love.math.getRandomState()
    love.math.setRandomSeed(18612)
    local streak=0
    local guaranteed=0
    for i=1,150 do
        r.cash=100
        r:visit()
        local function inspect(ids)
            for _,id in ipairs(ids) do
                assert(id~="antidote" and id~="dose" and id~="vaccine" and id~="immunity" and id~="G09")
            end
        end
        inspect(r.offers)
        if i%9==0 then r=restore(r) end
        assert(r:buy("packs",1+i%2))
        inspect(r.pack.choices)
        local found=false
        for _,id in ipairs(r.pack.choices) do if Cards[id].rarity==4 then found=true end end
        if streak==9 then guaranteed=guaranteed+1 assert(found) end
        streak=found and 0 or (streak+1)
        if i%13==0 then r=restore(r) end
        assert(r.dryPacks==streak and r:skip())
    end
    assert(guaranteed>0)
    for _,mode in ipairs({"online","test"}) do
        local p=Run.new(mode)
        p.phase,p.cash="shop",5000
        local seen={}
        for i=1,200 do
            p:visit()
            assert(p:buy("packs",1))
            for _,id in ipairs(p.pack.choices) do seen[id]=true end
            assert(p:skip())
        end
        assert(seen.antidote and seen.dose and seen.vaccine and seen.immunity)
    end
    love.math.setRandomState(state)
end

local covered={}
local function shopJokers()
    -- Stamp Book counts a token or a pack too, but never twice per visit.
    local r=visit()
    r.token="reroll"
    r.offers={"C18","mistress"}
    assert(r:buy("offers",1) and r.stamps==1)
    assert(r:buy("offers",2) and r.stamps==1)
    assert(r:begin())
    r:finish("draw","material")
    assert(r:buy("packs",2) and r.stamps==2 and r:skip())
    r=restore(r)
    assert(r.stamps==2 and r:begin())
    r:finish("draw","material")
    r.token="reroll"
    assert(r:buy("token") and r.stamps==0 and r:discount()==2)
    assert(r:cost("mistress")==3 and r:cost("jokers1")==2 and r:cost("space")==8)
    r=restore(r)
    assert(r:reroll() and r:discount()==2)
    covered.C18=true
    assert(r:begin())
    r:finish("draw","material")
    assert(r:discount()==0)

    -- Night Market must not turn a held joker into a cheap legendary gambit.
    assert(r:add("C29"))
    r.offers={"mistress","extraPawn"}
    assert(not r:barter(2))
    assert(r:reserve(1) and not r:barter(1) and r:reserve(1))
    local cash=r.cash
    assert(r:barter(1) and r.cash==cash)
    assert(Cards[r.offers[1]].group=="jokers" and Cards[r.offers[1]].rarity==3)
    assert(r:cost(r.offers[1])==10 and not r:has(r.offers[1]))
    assert(r:reroll() and not restore(r):barter(1))
    r:visit()
    r.offers={"queenKnight","extraPawn"}
    assert(r:barter(1) and Cards[r.offers[1]].group=="gambits" and Cards[r.offers[1]].rarity==3)
    covered.C29=true

    -- Café pays half the price actually paid, rounded down. A partial pack
    -- does not trigger it. Free cards can be discarded but never sold for gold.
    assert(r:add("C30") and r:add("discount"))
    r.packs={"gambits3","jokers2"}
    assert(r:buy("packs",1) and r:refund()==2 and r:take(1))
    cash=r.cash
    assert(not r:refund() and r:skip() and r.cash==cash)
    assert(r:buy("packs",2) and r:refund()==1)
    r=restore(r)
    assert(r:skip() and r.cash==cash-2)
    r.packs[1]="gambits1"
    assert(r:buy("packs",1) and not r:refund() and r:skip())

    r=visit()
    assert(r:add("C30") and r:add("discount"))
    r.perks.front=true
    r.packs={"gambits1","jokers3"}
    assert(r:buy("packs",1) and r.pack.paid==1 and not r:refund() and r:skip())
    assert(not r.perks.coffee and r:buy("packs",2) and r:refund()==1 and r:skip() and r.perks.coffee)
    covered.C30=true

    -- Foundry consumes the two chosen copies, retains unrelated paid prices
    -- and cannot be reused by reloading or passing to the next shop.
    r=visit()
    for _,id in ipairs({"C34","C30","hammer","virus","freeze","time2","poison"}) do assert(r:add(id)) end
    assert(not r:forge(1,1) and not r:forge(1,4) and not r:forge(2,3))
    r.dryPacks=9
    assert(r:canForge(1) and r:forge(3,1))
    assert(table.concat(r.gambits,",")=="virus,time2,poison")
    assert(r.dryPacks==9 and #r.pack.choices==3 and not r:refund())
    r=restore(r)
    local function checkReward(tier,count)
        local seen={}
        assert(r.pack.reward and #r.pack.choices==count)
        for _,id in ipairs(r.pack.choices) do
            assert(not seen[id] and Cards[id].group=="gambits" and Cards[id].rarity==tier)
            seen[id]=true
        end
    end
    checkReward(2,3)
    assert(r:take(2) and r:sale("gambits",4)==0 and not r:forge(2,3))
    assert(r:begin())
    r:finish("draw","material")
    assert(not restore(r):forge(2,3))
    assert(r:begin())
    r:finish("draw","material")
    assert(r.ante==2 and not r:forge(2,4) and r:forge(2,3))
    checkReward(3,3)
    assert(r:take(1) and r:sale("gambits",3)==0)
    cash=r.cash
    assert(r:swap("gambits",3,1) and r:sell("gambits",1) and r.cash==cash)
    covered.C34=true
    print("OK  C18 C29 C30 C34 — carimbos, bazar, reembolso e fundição")
end

local function rewardsFromBoard()
    local Effects=require("src.effects")
    local Chess=require("src.chess")
    local r=Run.new("offline")
    for _,id in ipairs({"C04","C11","C16","C27","C28","time","time2","time4","hammer","reroll"}) do
        assert(r:add(id))
    end
    assert(r:begin())
    Effects.init(r,nil,152)
    for _=1,3 do assert(Effects.use(r,1)) end
    for move in ("e2e4 d7d5 d2d4 e7e6 g1f3 b8c6 b1c3 g8f6 f1d3"):gmatch("%S+") do
        assert(Effects.play(r,move),move)
    end
    r.cash=80
    r:finish("draw","repetition")
    r=restore(r)
    assert(r:discount()==2 and r:cost("space")==8 and r:cost("freeze")==1)
    assert(r:cost("gambits2")==4 and r:price()==1 and r.lightPack)
    assert(r.pocket==30 and r:collect() and r.pack.reward=="C28" and r:skip())
    assert(not r:collect())
    assert(r:reroll() and r:discount()==0 and r:price()==4 and r:cost("gambits2")==6)
    r.packs[1]="gambits2"
    assert(r:buy("packs",1) and r.pack.light and not r.lightPack)
    r.pack.choices={"hammer","virus","poison","freeze"}
    r=restore(r)
    assert(not r:replaceChoice(2) and r:replaceChoice(1))
    assert(Cards[r.pack.choices[1]].rarity==1 and r.pack.choices[1]~="hammer" and not r:replaceChoice(1))
    assert(r:take(1) and r:begin("b"))
    Effects.init(r,nil,153)
    assert(r.clocks.b==330 and r.clocks.w==300)
    r.effects.infinite.b=true
    r:finish("draw","material")
    assert(r.pocket==0)
    print("OK  C04 C11 C16 C27 C28 — bônus da partida e da próxima loja")
    covered.C04,covered.C11,covered.C16,covered.C27,covered.C28=true,true,true,true,true

    r=Run.new("offline")
    for _,id in ipairs({"C20","C28","time","time","time2","time4","virus"}) do assert(r:add(id)) end
    assert(r:begin())
    r.board=Chess.new("3qk3/8/8/8/8/8/8/3QK3 w - - 0 1")
    Effects.init(r,nil,154)
    for _=1,3 do assert(Effects.use(r,1)) end
    assert(not r.effects.players.w.C28 and Effects.use(r,1))
    assert(Effects.play(r,"d1d8") and Effects.play(r,"e8d8"))
    r:finish("draw","material")
    r=restore(r)
    assert(r:collect() and #r.pack.choices==2 and r.pack.choices[1]~=r.pack.choices[2])
    for _,id in ipairs(r.pack.choices) do assert(Cards[id].rarity==2) end
    assert(r:take(1) and r:sale("gambits",2)==0 and not r:mirror("gambits",2))
    local copy=restore(r)
    assert(copy:mirror("jokers",2) and copy.jokers[2]~="C28" and Cards[copy.jokers[2]].rarity==2)
    local cash=r.cash
    assert(r:mirror("gambits",1) and r.gambits[1]~="virus" and Cards[r.gambits[1]].rarity==3)
    assert(r.cash==cash and not restore(r):mirror("gambits",1))
    covered.C20=true
    print("OK  C20 — troca das damas e substituição de carta")
end

local function codec()
    local t = {name="João\n=>a:b",arr={false,"a:b",true},v=1.3e-8, [9]={}}
    local encoded=Codec.encode(t)
    assert(not encoded:match("%c"))
    local copy=assert(Codec.decode(encoded))
    assert(copy.name==t.name and copy.arr[1]==false and copy.arr[2]=="a:b" and copy.arr[3])
    assert(copy.v==t.v and copy[9])
    assert(not Codec.decode("invalid") and not Codec.decode(""))
    assert(not Codec.decode(love.data.encode("string","base64","{1:x}")))
    assert(not Codec.decode(love.data.encode("string","base64",'return os.exit()')))
end

return function()
    catalog()
    inventory()
    tokens()
    require("tests.tokens")()
    packs()
    salesInPack()
    legacyOffers()
    repeatedDraws()
    require("tests.pack_variety")()
    protection()
    shopJokers()
    rewardsFromBoard()
    codec()
    print("OK  132 cartas, 16 tokens, 6 pacotes, preços, probabilidades, compra e venda")
    return covered
end
