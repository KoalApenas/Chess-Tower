-- Exercise the trial shop via the same mouse events as the smoke test.
local View = require("src.viewport")

return function(a,t)
    local campaign=a.storage.run
    local balance=campaign and campaign.cash
    local function button(id)
        for _,b in ipairs(a.buttons) do
            if b.id==id then return b end
        end
    end

    local function onScreen(box,id)
        local x,y,w,h=View.rect(box.x,box.y,box.w,box.h)
        assert(w>0 and h>0 and x>=View.left and y>=View.top and
            x+w<=View.left+View.width and y+h<=View.top+View.height,
            id.." outside "..View.width.."x"..View.height)
    end

    local function tooltip(key)
        local tip=a.cardUI.tooltip
        assert(tip and tip.key==key,"Missing tooltip for "..key)
        onScreen(tip,"Tooltip "..key)
        local card=a.cardUI.slots[key]
        assert(tip.x+tip.w<=card.x-card.w/2 or tip.x>=card.x+card.w/2
            or tip.y+tip.h<=card.y-card.h/2 or tip.y>=card.y+card.h/2,
            "Tooltip covers "..key)
        for _,alt in pairs(a.cardUI.slots) do
            if alt.group==card.group then
                assert(tip.x+tip.w<=alt.x-alt.w/2 or tip.x>=alt.x+alt.w/2
                    or tip.y+tip.h<=alt.y-alt.h/2 or tip.y>=alt.y+alt.h/2,"Covered option "..alt.key)
            end
        end
    end

    local function preview(key,shot)
        local card=assert(a.cardUI.slots[key],key)
        t.hover(card.x,card.y)
        tooltip(key)
        assert(not a.cardUI.selection and not button("sell"),"Hover selected "..key)
        t.capture(shot)
        t.hover(1,1)
        assert(not a.cardUI.tooltip,"Tooltip persisted after leaving "..key)
    end

    local function selectCard(key,action,shot)
        t.click(key)
        t.hover(1,1)
        assert(a.cardUI.selection==key,"Lost selection for "..key)
        tooltip(key)
        if action then
            local b=assert(button(action),"Missing "..action.." for "..key)
            local card=a.cardUI.slots[key]
            onScreen(b,action)
            assert(b.x<=card.x and card.x<=b.x+b.w and b.y>=card.y+card.h/2,
                action.." must be below "..key)
            t.hover(b.x+b.w/2,b.y+b.h/2)
            assert(a.cardUI.selection==key and button(action),"Cannot reach "..action)
        end
        if shot then t.capture(shot) end
        if action then
            t.click(action)
            t.hover(1,1)
        end
    end

    assert(a.screen=="test")
    t.click("trialShop")
    local r=a.run
    assert(r.mode=="test" and r.phase=="shop")
    r.offers,r.packs={"poison","goldN"},{"jokers3","gambits3"}
    for _,id in ipairs({"freeze","time4","cavalier","midas","infinity",
        "goldQ","refund","sadist","evilRook","monitor"}) do
        assert(r:add(id))
    end

    local function sell(group,i,shot,drag)
        local key=group..i
        local p=r.pack
        local picks,choices=p.remaining,{unpack(p.choices)}
        local expected=r.cash+r:sale(group,i)
        local before=#r[group]
        if drag then t.drag(key,350,525) else selectCard(key,"sell",shot) end
        assert(#r[group]==before-1 and r.cash==expected,"Incorrect sale of "..key)
        assert(r.pack==p and p.remaining==picks and button("skip"),"Sale interrupted the pack")
        for n,id in ipairs(choices) do
            local slot=a.cardUI.slots["choice"..n]
            assert(p.choices[n]==id and (slot and slot.id or false)==id,
                "Sale changed pack choice "..n)
        end
    end

    t.resize(880,495)
    t.click("offers1")
    t.hover(1,1)
    tooltip("offers1")
    onScreen(assert(button("reserve")),"reserve")
    t.capture("reserve-880")
    t.click("reserve")
    assert(r.reserved and r.reserved.id=="poison")
    t.hover(1,1)
    t.capture("reserved-880")
    t.click("offers1")
    t.click("reserve")
    assert(not r.reserved)
    preview("packs1","pack-chance-880")
    r.dryPacks=r.legendaryInterval-1
    preview("packs1","guarantee-880")
    preview("jokers5","card-hover-880")
    t.click("gambits5")
    assert(button("sell"))
    love.keypressed("escape")
    t.frame()
    assert(a.screen=="shop" and not a.cardUI.selection and not button("sell"))
    assert(#r.gambits==5 and r.cash==50)
    selectCard("packs1","buy")
    local p=assert(r.pack)
    assert(p.id=="jokers3" and p.remaining==2 and #p.choices==4)
    selectCard("choice4",nil,"pack-full-880")
    assert(not button("take") and not button("reroll") and not button("next"))
    -- Freeing a gambit must not count as a free joker slot.
    sell("gambits",5)
    assert(not r:canTake(1))
    sell("jokers",5,"pack-sell-880")
    local first,second=p.choices[1],p.choices[4]
    selectCard("choice1","take","pack-take-880")
    assert(r.jokers[5]==first and p.remaining==1 and not p.choices[1])
    sell("jokers",4,nil,true)
    selectCard("choice4","take")
    assert(not r.pack and r.jokers[4]==first and r.jokers[5]==second)

    t.resize(1280,720)
    selectCard("offers1","buy","card-buy")
    assert(r.gambits[5]=="poison" and not r.offers[1])
    selectCard("packs2","buy")
    preview("gambits5","pack-hover")
    sell("gambits",5,"pack-sell")
    local chosen=r.pack.choices[2]
    t.drag("choice2",960,260)
    assert(r.gambits[5]==chosen and r.pack.remaining==1 and not r.pack.choices[2])
    t.capture("pack-skip")
    local cash=r.cash
    t.click("skip")
    assert(not r.pack and r.cash==cash and r.gambits[5]==chosen and button("save"))
    t.click("save")
    assert(a.screen=="test" and not a.run and a.prefs.language=="pt")
    assert(a.storage.run==campaign and (not campaign or campaign.cash==balance))
    assert(#a.practice.build.gambits==0 and #a.practice.build.jokers==0)

    -- Special shop actions must remain reachable even while a selected
    -- card has its own buy/sell action and inspection tooltip.
    t.click("trialShop")
    r=a.run
    for _,id in ipairs({"C29","C34","C30","C18","C20","hammer","freeze","virus"}) do
        assert(r:add(id))
    end
    r.perks.front,r.perks.mirror,r.perks.collector=true,true,true
    r.pocket,r.lightPack=30,true
    r.offers,r.packs={"time","mistress"},{"gambits2","jokers2"}
    t.resize(880,495)
    selectCard("offers1",nil,"shop-bazaar-880")
    for _,id in ipairs({"barter","collect","save"}) do
        onScreen(assert(button(id),id),id)
    end
    for _,control in ipairs(a.cardUI.tools) do onScreen(control,control.id) end
    t.click("barter")
    assert(require("src.cards")[r.offers[1]].group=="jokers" and not button("barter"))
    t.click("gambits3")
    t.click("mirror_gambits")
    assert(r.gambits[3]~="virus" and not button("mirror_jokers"))
    t.click("gambits1")
    t.click("forge")
    assert(a.cardUI.forge==1)
    selectCard("gambits2",nil,"shop-fuse-880")
    t.click("forge")
    assert(r.pack.reward=="C34")
    t.capture("forge-choice")
    selectCard("choice1","take")
    assert(not r.pack and r:sale("gambits",2)==0 and not button("forge"))
    t.click("collect")
    assert(r.pack.reward=="C28")
    selectCard("choice2","take")
    assert(not r.pack and r:sale("gambits",3)==0 and not button("collect"))
    selectCard("packs1","buy")
    r.pack.choices={"hammer","virus","poison","freeze"}
    t.frame()
    selectCard("choice1",nil,"swap-common")
    t.click("replaceChoice")
    assert(r.pack.choices[1]~="hammer" and not button("replaceChoice"))
    local spent,refund=r.cash,assert(r:refund())
    t.click("skip")
    assert(r.cash==spent+refund)
    t.resize(1280,720)
    t.click("save")

    t.click("build")
    local cards=require("src.cards")
    for _,group in ipairs({"gambits","jokers"}) do
        t.click("tab_"..group)
        local list=cards[group]
        for i,id in ipairs(list) do
            if i>1 and i%10==1 then t.click("pageNext") end
            assert(a.cardUI.slots["catalog_"..id],id.." missing from build editor")
        end
        assert(a.cardUI.page==math.ceil(#list/10) and not a.cardUI.slots.catalog_C06)
        t.capture("build-last-"..group)
        t.click("catalog_"..list[#list])
        assert(a.practice.build[group][1]==list[#list])
        t.click(group.."1")
        assert(#a.practice.build[group]==0)
    end
    print("OK  Loja especial e editor de 67 gambitos e 65 coringas")
    t.click("tab_jokers")
    t.click("catalog_monitor")
    assert(not a.cardUI.slots.catalog_monitor and a.cardUI.slots.jokers1.id=="monitor")
    t.click("jokers1")
    assert(a.cardUI.slots.catalog_monitor)
    t.click("tab_gambits")
    t.click("catalog_pawnLeap")
    t.click("catalog_pawnLeap")
    assert(#a.practice.build.gambits==2 and a.cardUI.slots.catalog_pawnLeap)
    t.click("back")
    t.click("start")
    r=a.run
    r.board=require("src.chess").new("7k/8/8/8/3n4/3p1p2/4P3/1K6 w - - 0 1")
    require("src.effects").init(r)
    a:analyze()
    t.frame()
    preview("gambits1","pawn-card")
    t.click("gambits1")
    t.move(396,540,396,540)
    assert(r.effects.marks.e2.pawnLeap and #r.gambits==1)
    t.move(396,540,396,540)
    assert(a.selected=="e2" and a.targets.d4 and a.targets.f4)
    assert(not (a.targets.e3 or a.targets.e4 or a.targets.d3 or a.targets.f3))
    t.waitUntil(function() return #a.cardBurns==0 end)
    t.capture("pawn-targets")
    t.move(324,396,324,396)
    assert(r.moves[1]=="e2d4" and r.board:piece("d4")=="P")
    assert(not r.effects.marks.d4.pawnLeap)
    t.click("pause")
    t.click("save")
    a.practice.build=require("src.run").new("test")
    t.click("new")
    t.click("test")
end
