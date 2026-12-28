local Run=require("src.run")
local Codec=require("src.codec")

local function shop()
    local r=Run.new("offline")
    r.phase,r.cash="shop",100
    r:visit()
    return r
end

local function open(r,id,...)
    local slot=id:match("^jokers") and 2 or 1
    r.packs[slot]=id
    assert(r:buy("packs",slot))
    for i,choice in ipairs({...}) do r.pack.choices[i]=choice end
    assert(r:packBudget()==r.pack.paid)
end

local function reload(r)
    local copy=assert(Run.restore(r:snapshot()))
    assert(copy.cash==r.cash)
    return copy
end

local function sell(r,group,i,expected)
    local cash=r.cash
    assert(r:sale(group,i)==expected and r:sell(group,i))
    assert(r.cash==cash+expected)
end

local function singles()
    for size,price in ipairs({4,6}) do
        local r=shop()
        assert(r:add("C30"))
        open(r,"jokers"..size,"battery","goldR")
        local now,later=r:packSale(1)
        assert(now==price and later==10 and r:packSale(2)==2)
        assert(r:refund()==price/2)
        local skipped=reload(r)
        assert(skipped:skip() and skipped.cash==100-price/2)
        assert(r:take(1) and not r:refund() and not r:sharedBudget("jokers",2))
        assert(r:reroll() and r:swap("jokers",1,2))
        r=reload(r)
        assert(r:normalSale("jokers",1)==10)
        sell(reload(r),"jokers",1,price)
        assert(r:begin())
        r=reload(r)
        r:finish("draw","material")
        sell(reload(r),"jokers",1,10)
    end

    local r=shop()
    assert(r:add("discount") and r:add("discount2") and r:add("C30"))
    open(r,"jokers1","battery")
    assert(r:packBudget()==1 and not r:refund() and r:packSale(1)==1)
    assert(r:take(1) and r:normalSale("jokers",2)==2)
    sell(r,"jokers",2,1)
    r.offers[1]="battery"
    assert(r:buy("offers",1))
    sell(r,"jokers",2,2)
end

local function shared()
    local r=shop()
    assert(r:add("goldQ"))
    open(r,"jokers3","queenKnight","goldVirus")
    assert(r:take(1) and r:sharedBudget("jokers",2)==8 and not r:packSale(1))
    assert(r:take(2) and r:sharedBudget("jokers",3)==8)
    for first=1,2 do
        local copy=reload(r)
        assert(copy:swap("jokers",3,1) and not copy:sharedBudget("jokers",3))
        sell(copy,"jokers",first,5)
        copy=reload(copy)
        assert(not copy:sharedBudget("jokers",1))
        sell(copy,"jokers",1,3)
        sell(copy,"jokers",1,2)
    end
    assert(r:remove("jokers",1) and r:remove("jokers",1))
    sell(reload(r),"jokers",1,5)

    -- One card can exhaust the entire balance inside the still-open picker.
    r=shop()
    r.perks.mirror=true
    assert(r:add("C30"))
    open(r,"jokers3","press","phalanx")
    assert(r:refund()==4 and r:take(1) and not r:refund())
    sell(r,"jokers",2,8)
    r=reload(r)
    local now,later=r:packSale(2)
    assert(now==0 and later==10 and not r:refund())
    local skipped=reload(r)
    assert(skipped:skip() and skipped.cash==100)
    assert(r:take(2) and r:mirror("jokers",2))
    sell(reload(r),"jokers",2,0)
    assert(r:begin())
    r:finish("w","mate")
    sell(r,"jokers",2,10)
end

local function copies()
    local r=shop()
    assert(r:add("infinity"))
    open(r,"gambits3","infinity","infinity")
    assert(r:take(1) and r:take(2))
    open(r,"gambits1","infinity")
    assert(r:take(1) and r:swap("gambits",4,2))
    open(r,"jokers1","battery")
    assert(r:take(1))
    r=reload(r)
    sell(r,"gambits",4,5)
    sell(r,"gambits",1,5)
    sell(r,"jokers",1,4)
    sell(r,"gambits",1,4)
    sell(r,"gambits",1,3)
    assert(not r:sell("gambits",1) and not r:sale("tokens",1))

    r=shop()
    assert(r:add("C34") and r:add("freeze"))
    open(r,"gambits1","infinity")
    assert(r:take(1) and r:add("hammer") and r:forge(1,3))
    assert(r:packBudget()==0 and r:packSale(1)==0 and r:take(1))
    r=reload(r)
    sell(r,"gambits",1,4)
    assert(r:begin())
    r:finish("draw","material")
    sell(r,"gambits",1,0)
end

local function mail()
    local r=shop()
    assert(r:add("C18") and r:add("discount"))
    r.stamps,r.mail,r.token=2,{"infinity","time"},"royalMail"
    assert(r:mailPrice(1)==5 and r:mailPrice(1,true)==3 and r:mailPrice(2,true)==1)
    assert(not r:canBuy("mail",1) and not r:offerPrice("mail",1) and not r:mailPrice(3,true))
    assert(r:buy("token") and r:offerPrice("mail",1)==3 and not r:offerPrice("mail",2))
    assert(r:buy("mail",1) and not r:mailPrice(1,true))
    r.token="royalMail2"
    assert(r:buy("token") and r:offerPrice("mail",2)==1)
end

local function saves()
    local r=shop()
    open(r,"jokers3","press","phalanx")
    assert(r:take(1))
    local save=r:snapshot()
    local function changed(change)
        local s=Codec.decode(r:snapshot().state)
        change(s)
        save.state=Codec.encode(s)
        return Run.restore(save)
    end
    assert(not changed(function(s) s.resale.left[1]=-1 end))
    assert(not changed(function(s) s.resale.jokers[1]=2 end))
    assert(not changed(function(s) s.pack.cap=2 end))
    -- Older saves have no provenance for previous choices.
    local old=assert(changed(function(s) s.resale,s.pack.cap=nil,nil end))
    assert(old:sale("jokers",1)==10 and old:take(2))
    sell(old,"jokers",2,8)
end

return function()
    singles()
    shared()
    copies()
    mail()
    saves()
    print("OK  Revenda por pacote, duas escolhas, trocas, remoção, recarga, Café e Correio")
end
