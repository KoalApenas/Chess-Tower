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
    check("gambits","6,10,7,4",{1,2,5,10})
    check("jokers","7,6,7,6",{4,7,10,20})
    check("tokens","4,0,0,0",{10})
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
    assert(r.ante==3 and r.token=="discount")
    assert(r:buy("token"))
    for _=1,3 do r:begin() r:finish("w","time") end
    assert(r.ante==4 and not r.token and #r.tokens==4)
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
    assert(duplicatePack and duplicateOffer and soldAgain)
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
    packs()
    salesInPack()
    legacyOffers()
    repeatedDraws()
    codec()
    print("OK  53 cartas, 4 tokens, 6 pacotes, preços, probabilidades, compra e venda")
end
