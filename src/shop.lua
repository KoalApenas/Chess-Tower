local Cards = require("src.cards")
local Shop = {legendaryInterval=10}
-- Stockfish never plays an infection or poison card in the offline campaign.
local counters={antidote=true,dose=true,vaccine=true,immunity=true}

local function indexOf(list,id)
    for i,value in ipairs(list) do
        if value==id then return i end
    end
end

-- An upgrade replaces its basic medal. Older saves already store one ID per family.
function Shop:tokenLevel(base)
    for i,id in ipairs(self.tokens) do
        if Cards[id].base==base then return Cards[id].level,i end
    end
    return 0
end

function Shop:has(id)
    local card=Cards[id]
    if card and card.kind=="token" then return self:tokenLevel(card.base)>=card.level end
    return card~=nil and card.group~=nil and card.kind~="pack" and indexOf(self[card.group],id)~=nil
end

function Shop:cost(id)
    local card=Cards[id]
    if not card or not card.price then return nil end
    local price=math.ceil(card.price/2^self:tokenLevel("discount"))
    return math.max(1,price-self:discount())
end

-- The discount token applies first. A reroll retires the front-line bonus
-- but the stamp book covers the whole visit. Neither discounts rerolls.
function Shop:discount()
    if self.phase~="shop" then return 0 end
    return (self.perks.front and 2 or 0)+(self.perks.book and 2 or 0)
end

function Shop:price()
    return math.max(1,5+self.rerolls-2*self:tokenLevel("reroll")-(self.perks.slow and 2 or 0))
end

-- Relative boosts use the common pool as their source. Weights are basis
-- points so the two independent boosts remain exact when multiplied.
function Shop:odds(inPack)
    local lucky=self:tokenLevel("luck")
    local uncommon=2000*(inPack and 1.5 or 1)*(1+.25*lucky)
    local rare=500*(inPack and 2.5 or 1)*(1+.5*lucky)
    local legendary=100*(inPack and 4 or 1)*(1+lucky)
    return {10000-uncommon-rare-legendary,uncommon,rare,legendary}
end

function Shop:packCount(id)
    return Cards[id].count+self:tokenLevel("falseBottom")
end

-- One possible entry per family. Weights are relative to each other, not a
-- separate 75% roll that could leave a shop without its offer.
function Shop:tokenWeight(id)
    local card=Cards[id]
    if not card or card.kind~="token" or self:tokenLevel(card.base)~=card.level-1 then return 0 end
    return card.level==1 and 100 or 75
end

local function drawToken(r)
    local total,weights=0,{}
    for i,id in ipairs(Cards.tokens) do
        weights[i]=r:tokenWeight(id)
        total=total+weights[i]
    end
    if total==0 then return end
    local roll=love.math.random(total)
    for i,id in ipairs(Cards.tokens) do
        roll=roll-weights[i]
        if roll<=0 then return id end
    end
end

local function pick(list,seen)
    -- Keep the rolled rarity and the number of random draws. Only repeat
    -- a gambit if this pack has already shown every eligible card in it.
    if seen and #seen>0 then
        local fresh={}
        for _,id in ipairs(list) do
            if not indexOf(seen,id) then fresh[#fresh+1]=id end
        end
        if #fresh>0 then list=fresh end
    end
    return list[love.math.random(#list)]
end

function Shop.inMode(r,id)
    return r.mode~="offline" or not counters[id]
end

local function available(r,group,id,seen)
    if group=="jokers" then return not indexOf(seen,id) and not r:has(id) end
    if r.mode~="offline" then return true end
    if id=="G09" then
        return r:has("hammer") or r:has("quake") or r:has("G26") or r:has("virus") or r:has("poison")
    end
    return Shop.inMode(r,id)
end

local function specificPool(r,group,rarity,seen)
    local pool={}
    for _,id in ipairs(Cards[group]) do
        if Cards[id].rarity==rarity and not indexOf(seen,id) and available(r,group,id,seen) then
            pool[#pool+1]=id
        end
    end
    return pool
end

local function specific(r,group,rarity,seen,count)
    local pool,choices=specificPool(r,group,rarity,seen),{}
    if #pool<count then return end
    for i=1,count do choices[i]=table.remove(pool,love.math.random(#pool)) end
    return choices
end

local function deal(r,group,seen,inPack,guaranteed)
    local pool = {{},{},{},{}}
    for _,id in ipairs(Cards[group]) do
        if available(r,group,id,seen) then
            table.insert(pool[Cards[id].rarity],id)
        end
    end
    local avoid=inPack and group=="gambits" and seen
    if guaranteed and #pool[4]>0 then return pick(pool[4],avoid) end
    -- A player may own an entire rarity tier. Draw only from unlocked slots.
    local weights,total = r:odds(inPack),0
    for rarity,list in ipairs(pool) do
        if #list>0 then total=total+weights[rarity] end
    end
    local roll=love.math.random(total)
    for rarity,list in ipairs(pool) do
        if #list>0 then
            roll=roll-weights[rarity]
            if roll<=0 then return pick(list,avoid) end
        end
    end
end

-- A joker taken from a pack may also be on the shelf. Replace just that
-- slot, preferring the same price tier. Deterministic replacements keep
-- loading an old save from becoming a free reroll.
function Shop:repairJokers()
    local choices=self.pack and self.pack.choices or {}
    for _,slots in ipairs({self.offers,choices}) do
        for i,id in ipairs(slots) do
            if id and Cards[id].kind=="joker" and self:has(id) then
                local replacement,distance=nil,math.huge
                for _,candidate in ipairs(Cards.jokers) do
                    local gap=math.abs(Cards[candidate].rarity-Cards[id].rarity)
                    if gap<distance and not self:has(candidate) and not indexOf(self.offers,candidate)
                        and not indexOf(choices,candidate) then
                        replacement,distance=candidate,gap
                        if gap==0 then break end
                    end
                end
                slots[i]=replacement or false
                if slots==self.offers and self.reserved and self.reserved.slot==i then
                    self.reserved=nil
                end
            end
        end
    end
end

local function addOffer(r)
    local group=love.math.random(2)==1 and "gambits" or "jokers"
    table.insert(r.offers,deal(r,group,r.offers,false))
end

local function restock(r)
    r.offers={}
    local hold=r.reserved
    if hold then r.offers[1]=hold.id end
    for _=#r.offers+1,2+r:tokenLevel("space") do addOffer(r) end
    if hold then r.offers[1],r.offers[hold.slot]=r.offers[hold.slot],r.offers[1] end
end

function Shop:reserve(i)
    if self.phase~="shop" or self.pack or not self.offers[i] then return false,"invalid" end
    if self.reserved and self.reserved.slot==i then
        self.reserved=nil
    else
        self.reserved={slot=i,id=self.offers[i]}
    end
    return true
end

function Shop:visit(player)
    player=player or {}
    self.perks={front=player.C04,slow=player.C11,mirror=player.C20,collector=player.C28}
    self.rerolls,self.pack,self.resale=0,nil,nil
    local hold=self.reserved
    if hold then hold.discount=(hold.discount or 0)+self:tokenLevel("hourglass") end
    restock(self)
    self.packs={}
    for _,group in ipairs({"gambits","jokers"}) do
        local roll=love.math.random(100)
        local size=roll<=74 and 1 or roll<=94 and 2 or 3
        table.insert(self.packs,group..size)
    end
    -- A sold token stays sold until the ante changes. Rerolls affect only
    -- individual cards, never the two sealed packs or this ante's token.
    if self.tokenAnte~=self.ante then
        self.tokenAnte,self.token=self.ante,drawToken(self)
    end
end

function Shop:reroll()
    if self.phase~="shop" then return false,"invalid" end
    if self.pack then return false,"pack" end
    local price=self:price()
    if self.cash<price then return false,"funds" end
    self.cash,self.rerolls=self.cash-price,self.rerolls+1
    self.perks.front,self.perks.slow=nil,nil
    restock(self)
    return true
end

local function canAdd(r,id)
    local card=Cards[id]
    if not card or not card.group or card.kind=="pack" then return false,"invalid" end
    if card.kind~="gambit" and r:has(id) then return false,"duplicate" end
    if card.kind=="token" and not (r.mode=="test" and r.phase=="ready") and r:tokenWeight(id)==0 then
        return false,"invalid"
    end
    if card.kind~="token" and #r[card.group]>=5 then return false,"full" end
    return true
end

function Shop:add(id,paid)
    local ok,err=canAdd(self,id)
    if not ok then return false,err end
    local group=Cards[id].group
    if group=="tokens" and Cards[id].level==2 then
        local _,slot=self:tokenLevel(Cards[id].base)
        if slot then
            self.tokens[slot]=id
            return true
        end
    end
    -- Store the paid price per copy so later discounts, duplicate gambits,
    -- swaps and consumptions cannot change another card's sale value.
    if group~="tokens" then
        self.paid[group][#self[group]+1]=paid or self:cost(id)
    end
    table.insert(self[group],id)
    if group=="jokers" and self.phase=="shop" then self:repairJokers() end
    return true
end

function Shop:removeCost(group,i)
    local list=self.paid[group]
    if list and list[i] then table.remove(list,i) end
end

local function cardAt(r,group,i)
    return (group=="jokers" or group=="gambits") and r[group][i]
end

function Shop:remove(group,i)
    if not cardAt(self,group,i) and not (group=="tokens" and self.tokens[i]) then return false,"invalid" end
    if self[group][i]=="C27" then self.pocket=0 end
    if self[group][i]=="C18" then self.stamps=0 end
    local origins=self.resale and self.resale[group]
    if origins then
        -- Sparse by design. Singles and old cards do not belong to a pack.
        for n=i,#self[group] do origins[n]=origins[n+1] end
    end
    self:removeCost(group,i)
    table.remove(self[group],i)
    return true
end

function Shop:swap(group,i,j)
    if self.phase~="shop" and self.mode~="test" then return false,"invalid" end
    if not cardAt(self,group,i) or not cardAt(self,group,j) then return false,"invalid" end
    local list,paid=self[group],self.paid[group]
    list[i],list[j]=list[j],list[i]
    paid[i],paid[j]=paid[j],paid[i]
    if self.resale then
        local origins=self.resale[group]
        origins[i],origins[j]=origins[j],origins[i]
    end
    return true
end

local function saleValue(paid)
    return paid==0 and 0 or math.max(1,math.floor(paid/2))
end

function Shop:normalSale(group,i)
    local id=cardAt(self,group,i)
    if not id then return nil end
    return saleValue(self.paid[group][i] or Cards[id].price)
end

function Shop:sale(group,i)
    local normal=self:normalSale(group,i)
    local cap=normal and self.resale and self.resale[group][i]
    return cap and math.min(normal,self.resale.left[cap]) or normal
end

function Shop:sharedBudget(group,i)
    local origins=self.resale and self.resale[group]
    local cap=origins and origins[i]
    if not cap then return nil end
    if self.pack and self.pack.cap==cap then return self.resale.left[cap] end
    for slot,other in pairs(origins) do
        if slot~=i and other==cap then return self.resale.left[cap] end
    end
end

function Shop:sell(group,i)
    if self.phase~="shop" then return false,"invalid" end
    local price=self:sale(group,i)
    if not price then return false,"invalid" end
    local cap=self.resale and self.resale[group][i]
    if cap then self.resale.left[cap]=self.resale.left[cap]-price end
    self:remove(group,i)
    self.cash=self.cash+price
    return true
end

-- The last two plays are recorded even before unlocking Royal Mail.
-- A token bought as the first purchase can complete the stamp book.
function Shop:mailPrice(i,preview)
    local id=self.mail[i]
    if not id then return nil end
    local price=self:cost(id)
    if preview and not self.perks.bought and self.stamps==2 and self:has("C18") then
        price=math.max(1,price-2)
    end
    return price
end

local function offer(r,group,i)
    if group=="token" then return r.token end
    if group=="mail" and (i==1 or i==2) and i<=r:tokenLevel("royalMail") then return r.mail[i] end
    if group=="offers" or group=="packs" then return r[group][i] end
end

-- Reservation credit belongs to the slot, never to other copies of that card.
function Shop:offerPrice(group,i)
    local id=offer(self,group,i)
    if not id then return end
    if group=="mail" then return self:mailPrice(i) end
    local hold=self.reserved
    local credit=group=="offers" and hold and hold.slot==i and hold.discount or 0
    return math.max(1,self:cost(id)-credit)
end

function Shop:canBuy(group,i)
    local id=offer(self,group,i)
    if self.phase~="shop" or not id then return false,"invalid" end
    if self.pack then return false,"pack" end
    if self.cash<self:offerPrice(group,i) then return false,"funds" end
    if group=="packs" then return true end
    return canAdd(self,id)
end

function Shop:buy(group,i)
    local ok,err=self:canBuy(group,i)
    if not ok then return false,err end
    local id=offer(self,group,i)
    local card,price=Cards[id],self:offerPrice(group,i)
    if group=="token" then self.token=nil else self[group][i]=false end
    if group=="offers" and self.reserved and self.reserved.slot==i then self.reserved=nil end
    if group=="packs" then
        local choices,legendary={},false
        -- Only replace the last roll if the rest of the pack missed.
        local count=self:packCount(id)
        for n=1,count do
            local guarantee=n==count and not legendary and self.dryPacks>=self.legendaryInterval-1
            local choice=deal(self,card.family,choices,true,guarantee)
            choices[n]=choice
            if Cards[choice].rarity==4 then legendary=true end
        end
        self.dryPacks=legendary and 0 or self.dryPacks+1
        self.pack={id=id,choices=choices,remaining=card.picks,paid=price}
        if card.family=="gambits" and self.lightPack then
            self.pack.light,self.lightPack=true,nil
        end
    else
        self:add(id,price)
        if card.base=="space" then addOffer(self) end
    end
    self.cash=self.cash-price
    if not self.perks.bought then
        self.perks.bought=true
        if self:has("C18") then
            self.stamps=(self.stamps+1)%3
            if self.stamps==0 then self.perks.book=true end
        end
    end
    return true
end

function Shop:canTake(i)
    if self.phase~="shop" or not self.pack then return false,"invalid" end
    return canAdd(self,self.pack.choices[i])
end

function Shop:packBudget()
    local p=self.pack
    if not p then return nil end
    if p.reward then return 0 end
    return p.cap and self.resale.left[p.cap] or p.paid
end

local function choiceCost(r,id)
    return (r.pack.reward or r.pack.paid==0) and 0 or r:cost(id)
end

function Shop:packSale(i)
    local id=self.pack and self.pack.choices[i]
    if not id then return nil end
    local normal=saleValue(choiceCost(self,id))
    return math.min(normal,self:packBudget() or normal),normal
end

function Shop:take(i)
    local ok,err=self:canTake(i)
    if not ok then return false,err end
    local p=self.pack
    local id=p.choices[i]
    p.choices[i],p.remaining=false,p.remaining-1
    -- A large pack can still exchange a common after the first pick,
    -- even if that pick has already been sold and the game reloaded.
    if p.light and p.remaining>0 then p.firstPick=id end
    self:add(id,choiceCost(self,id))
    -- Each purchase gets one shared balance. The picker keeps its index
    -- even if the first card is sold before the second one is chosen.
    if not p.reward and p.paid and p.paid>0 then
        self.resale=self.resale or {left={},gambits={},jokers={}}
        if not p.cap then
            p.cap=#self.resale.left+1
            self.resale.left[p.cap]=p.paid
        end
        local group=Cards[id].group
        self.resale[group][#self[group]]=p.cap
    end
    if p.remaining==0 then self.pack=nil end
    return true
end

function Shop:skip()
    if self.phase~="shop" or not self.pack then return false,"invalid" end
    local refund=self:refund()
    if refund then
        self.cash=self.cash+refund
        self.perks.coffee=true
    end
    self.pack=nil
    return true
end

function Shop:refund()
    local p=self.pack
    if p and (p.paid or 0)>=2 and p.remaining==Cards[p.id].picks and self:has("C30") and not self.perks.coffee then
        return math.floor(p.paid/2)
    end
end

function Shop:replaceChoice(i)
    local p=self.pack
    local id=p and p.choices[i]
    if self.phase~="shop" or not id or not p.light or Cards[id].rarity~=1 then return false,"invalid" end
    local seen={p.firstPick}
    for _,choice in ipairs(p.choices) do
        if choice then seen[#seen+1]=choice end
    end
    local choices=specific(self,"gambits",1,seen,1)
    if not choices then return false,"invalid" end
    p.choices[i],p.light=choices[1],nil
    return true
end

function Shop:mirror(group,i)
    local id=cardAt(self,group,i)
    if self.phase~="shop" or self.pack or not self.perks.mirror or not id or self:normalSale(group,i)==0 then
        return false,"invalid"
    end
    local choices=specific(self,group,Cards[id].rarity,{id},1)
    if not choices then return false,"invalid" end
    if id=="C27" then self.pocket=0 end
    if id=="C18" then self.stamps=0 end
    self[group][i],self.perks.mirror=choices[1],nil
    if group=="jokers" then self:repairJokers() end
    return true
end

function Shop:counterLeft()
    return self:tokenLevel("counteroffer")-(self.perks.counters or 0)
end

local function counterOptions(r,i)
    local id=r.offers[i]
    if r.phase~="shop" or r.pack or not id or r:counterLeft()<=0
        or (r.reserved and r.reserved.slot==i) then return {} end
    local c=Cards[id]
    return specificPool(r,c.group,c.rarity,r.offers)
end

function Shop:canCounter(i)
    return #counterOptions(self,i)>0
end

function Shop:counter(i)
    local options=counterOptions(self,i)
    if #options==0 then return false,"invalid" end
    self.offers[i]=pick(options)
    self.perks.counters=(self.perks.counters or 0)+1
    return true
end

function Shop:canBarter(i)
    local id=self.offers[i]
    return self.phase=="shop" and not self.pack and self:has("C29") and not self.perks.barter
        and not (self.reserved and self.reserved.slot==i) and id and Cards[id].rarity<=3
end

function Shop:barter(i)
    if not self:canBarter(i) then return false,"invalid" end
    local card=Cards[self.offers[i]]
    local group=card.group=="gambits" and "jokers" or "gambits"
    local choices=specific(self,group,card.rarity,self.offers,1)
    if not choices then return false,"invalid" end
    self.offers[i],self.perks.barter=choices[1],true
    return true
end

-- Reward choices reuse the pack picker and its save format, but never
-- change the legendary counter or trigger purchase and refund effects.
local function reward(r,source,rarity,count)
    local choices=specific(r,"gambits",rarity,{},count)
    if not choices then return false,"invalid" end
    r.pack={id="gambits1",choices=choices,remaining=1,reward=source}
    return true
end

function Shop:collect()
    if self.phase~="shop" or self.pack or not self.perks.collector then return false,"invalid" end
    if not reward(self,"C28",2,2) then return false,"invalid" end
    self.perks.collector=nil
    return true
end

function Shop:canForge(i,j)
    local id=self.gambits[i]
    if self.phase~="shop" or self.pack or not self:has("C34") or self.lastForgeAnte==self.ante
        or not id or Cards[id].rarity>2 or self.paid.gambits[i]==0 then return false end
    if not j then
        for n=1,#self.gambits do if self:canForge(i,n) then return true end end
        return false
    end
    return i~=j and self.gambits[j] and Cards[id].rarity==Cards[self.gambits[j]].rarity
        and self.paid.gambits[j]~=0
end

function Shop:forge(i,j)
    if not self:canForge(i,j) then return false,"invalid" end
    if not reward(self,"C34",Cards[self.gambits[i]].rarity+1,3) then return false,"invalid" end
    self:remove("gambits",math.max(i,j))
    self:remove("gambits",math.min(i,j))
    self.lastForgeAnte=self.ante
    return true
end

return Shop
