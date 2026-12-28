-- Interact with the actual practice screen, including a return visit after play.
local Cards=require("src.cards")
return function(a,t)
    local campaign,original=a.storage.run,a.practice.build
    local build=require("src.run").new("test")
    a.practice.build=build
    t.resize(880,495)
    t.click("build")
    t.click("tab_tokens")
    for _,id in ipairs(Cards.tokens) do
        assert(a.cardUI.slots["catalog_"..id],id)
        if Cards[id].level==1 then t.click("catalog_"..id) end
    end
    assert(#build.tokens==8)
    for _,id in ipairs(Cards.tokens) do
        if Cards[id].level==2 then
            t.click("catalog_"..id)
            assert(#build.tokens==8 and build:has(id),id)
        end
    end
    t.hover(1,1)
    t.capture("tokens-editor-880")
    t.click("tokens8")
    assert(#build.tokens==7)
    t.click("catalog_counteroffer2")
    t.click("back")
    assert(build:add("time") and build:add("time2") and build:add("C29"))
    t.click("trialShop")
    local r=a.run
    assert(#r.tokens==8 and #r.offers==4 and r.token==nil and r.cash==50)
    r.offers={"freeze","hammer","time2","battery"}
    r.packs={"gambits3","jokers3"}
    r.perks.collector=true
    t.frame()
    t.click("offers1")
    t.click("counter")
    assert(r.offers[1]~="freeze" and r:counterLeft()==1 and r.cash==50)
    t.click("offers4")
    t.click("reserve")
    assert(r.reserved.slot==4 and r:offerPrice("offers",4)==5)
    t.click("next")
    t.click("gambits1")
    t.click("gambits1")
    assert(r.mail[1]=="time2" and r.mail[2]=="time")
    a:finish("b","resign")
    t.frame()
    t.click("practiceReturn")
    assert(a.screen=="shop" and r:offerPrice("offers",4)==3 and r:counterLeft()==2)
    r.packs={"gambits3","jokers3"}
    r.perks.collector=true
    t.hover(1,1)
    t.capture("tokens-shop-880")
    t.click("mail1")
    t.click("buy")
    assert(r.gambits[1]=="time2" and not r.mail[1] and r.mail[2])
    t.click("mail2")
    t.click("buy")
    assert(r.gambits[2]=="time" and not r.mail[2])
    t.click("offers4")
    t.click("buy")
    assert(r:has("battery") and not r.reserved)
    t.click("packs2")
    t.click("buy")
    assert(#r.pack.choices==6)
    t.hover(1,1)
    t.capture("tokens-pack-880")
    t.click("choice6")
    t.click("take")
    assert(r.pack.remaining==1 and not r.pack.choices[6])
    t.click("skip")
    t.click("save")
    assert(a.screen=="test" and a.storage.run==campaign)
    a.practice.build=original
    t.resize(1280,720)
    print("OK  16 tokens no editor, 4 ofertas, reserva, recompra, contraproposta e 6 opções")
end
