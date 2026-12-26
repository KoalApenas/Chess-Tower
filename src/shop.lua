local Cards = require("src.cards")
local Shop = {}

local function indexOf(list,id)
    for i,value in ipairs(list) do
        if value==id then return i end
    end
end

function Shop:has(id)
    local card=Cards[id]
    return card~=nil and card.group~=nil and card.kind~="pack" and indexOf(self[card.group],id)~=nil
end

function Shop:cost(id)
    local card=Cards[id]
    if not card or not card.price then return nil end
    return self:has("discount") and math.max(1,math.ceil(card.price/2)) or card.price
end

function Shop:price()
    return 5+self.rerolls-(self:has("reroll") and 2 or 0)
end

-- Relative boosts use the common pool as their source. Weights are basis
-- points so the two independent boosts remain exact when multiplied.
function Shop:odds(inPack)
    local lucky = self:has("luck")
    local uncommon=2000*(inPack and 1.5 or 1)*(lucky and 1.25 or 1)
    local rare=500*(inPack and 2.5 or 1)*(lucky and 1.5 or 1)
    local legendary=100*(inPack and 4 or 1)*(lucky and 2 or 1)
    return {10000-uncommon-rare-legendary,uncommon,rare,legendary}
end

local function pick(list)
    return list[love.math.random(#list)]
end

local function deal(r,group,seen,inPack)
    local pool = {{},{},{},{}}
    for _,id in ipairs(Cards[group]) do
        if group=="gambits" or (not indexOf(seen,id) and not r:has(id)) then
            table.insert(pool[Cards[id].rarity],id)
        end
    end
    -- A player may own an entire rarity tier. Draw only from unlocked slots.
    local weights,total = r:odds(inPack),0
    for rarity,list in ipairs(pool) do
        if #list>0 then total=total+weights[rarity] end
    end
    local roll=love.math.random(total)
    for rarity,list in ipairs(pool) do
        if #list>0 then
            roll=roll-weights[rarity]
            if roll<=0 then return pick(list) end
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
    for _=1,r:has("space") and 3 or 2 do addOffer(r) end
end

function Shop:visit()
    self.rerolls,self.pack=0,nil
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
        local available={}
        for _,id in ipairs(Cards.tokens) do
            if not self:has(id) then table.insert(available,id) end
        end
        self.tokenAnte,self.token=self.ante,#available>0 and pick(available) or nil
    end
end

function Shop:reroll()
    if self.phase~="shop" then return false,"invalid" end
    if self.pack then return false,"pack" end
    local price=self:price()
    if self.cash<price then return false,"funds" end
    self.cash,self.rerolls=self.cash-price,self.rerolls+1
    restock(self)
    return true
end

local function canAdd(r,id)
    local card=Cards[id]
    if not card or not card.group or card.kind=="pack" then return false,"invalid" end
    if card.kind~="gambit" and r:has(id) then return false,"duplicate" end
    if card.kind~="token" and #r[card.group]>=5 then return false,"full" end
    return true
end

function Shop:add(id)
    local ok,err=canAdd(self,id)
    if not ok then return false,err end
    local group=Cards[id].group
    -- Store the paid price per copy so later discounts, duplicate gambits,
    -- swaps and consumptions cannot change another card's sale value.
    if group~="tokens" then
        self.paid[group][#self[group]+1]=self:cost(id)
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
    return true
end

function Shop:sale(group,i)
    local id=cardAt(self,group,i)
    if not id then return nil end
    return math.max(1,math.floor((self.paid[group][i] or Cards[id].price)/2))
end

function Shop:sell(group,i)
    if self.phase~="shop" then return false,"invalid" end
    local price=self:sale(group,i)
    if not price then return false,"invalid" end
    self:remove(group,i)
    self.cash=self.cash+price
    return true
end

local function offer(r,group,i)
    if group=="token" then return r.token end
    if group=="offers" or group=="packs" then return r[group][i] end
end

function Shop:canBuy(group,i)
    local id=offer(self,group,i)
    if self.phase~="shop" or not id then return false,"invalid" end
    if self.pack then return false,"pack" end
    if self.cash<self:cost(id) then return false,"funds" end
    if group=="packs" then return true end
    return canAdd(self,id)
end

function Shop:buy(group,i)
    local ok,err=self:canBuy(group,i)
    if not ok then return false,err end
    local id=offer(self,group,i)
    local card,price=Cards[id],self:cost(id)
    if group=="token" then self.token=nil else self[group][i]=false end
    if group=="packs" then
        local choices={}
        for _=1,card.count do
            table.insert(choices,deal(self,card.family,choices,true))
        end
        self.pack={id=id,choices=choices,remaining=card.picks}
    else
        self:add(id)
        if id=="space" then addOffer(self) end
    end
    self.cash=self.cash-price
    return true
end

function Shop:canTake(i)
    if self.phase~="shop" or not self.pack then return false,"invalid" end
    return canAdd(self,self.pack.choices[i])
end

function Shop:take(i)
    local ok,err=self:canTake(i)
    if not ok then return false,err end
    local p=self.pack
    local id=p.choices[i]
    p.choices[i],p.remaining=false,p.remaining-1
    self:add(id)
    if p.remaining==0 then self.pack=nil end
    return true
end

function Shop:skip()
    if self.phase~="shop" or not self.pack then return false,"invalid" end
    self.pack=nil
    return true
end

return Shop
