local UI = require("src.ui")
local Cards = require("src.cards")
local Faces = require("src.card_art")
local FX = require("src.card_fx")
local Stages = require("src.stages")
local icon = require("src.art").icon
local audio = require("src.audio")
local c,button,label,text = UI.c,UI.button,UI.label,UI.text
local CardUI = {}

local function begin(a,run)
    local s=a.cardUI
    if not s or s.screen~=a.screen or s.run~=run or s.pack~=run.pack then
        s={screen=a.screen,run=run,pack=run.pack,slots={},page=1,category="gambits"}
        a.cardUI=s
    end
    s.prev,s.slots,s.hot=s.slots,{},nil
    s.action,s.tooltip=nil,nil
    if s.transfers then
        for key,b in pairs(s.transfers) do s.prev[key]=b end
        s.transfers=nil
    end
    s.active=UI.active
    if not s.active then s.grab=nil end
    return s
end

local function slotAt(s,x,y)
    for _,b in pairs(s.slots) do
        if UI.contains(b.x-b.w/2,b.y-b.h/2,b.w,b.h,x,y) then return b end
    end
end

local function reason(a,why)
    if why=="full" then return a:t("Sem espaço","No room") end
    if why=="funds" then return a:t("Saldo insuficiente","Not enough gold") end
    if why=="duplicate" then return a:t("Já adquirido","Already owned") end
    return a:t("Indisponível","Unavailable")
end

local function commit(a,ok,why)
    if not ok then a:message(reason(a,why)) return false end
    a.cardUI.selection,a.cardUI.action=nil,nil
    a.notice=nil
    if a.screen=="shop" and a.run.mode~="test" then a:save() end
    return true
end

local function ignite(a,b)
    if not a.prefs.animation or not b then return end
    local p=b.pose
    local f={id=b.id,x=p and p.x or b.x,y=p and p.y or b.y,
        w=b.w,h=b.h,t=0,pose=p,screen=a.screen,pack=a.cardUI.pack}
    a.cardBurns=a.cardBurns or {}
    table.insert(a.cardBurns,f)
    -- Leave the next copy with its own pose when two gambits are identical.
    b.pose=nil
end

-- Preserve each face's momentum as its inventory index changes.
local function shiftLeft(a,b)
    if not b or not a.prefs.animation then return end
    local s=a.cardUI
    s.transfers={}
    for i=b.i+1,5 do
        s.transfers[b.group..(i-1)]=s.slots[b.group..i]
    end
end

function CardUI.burn(a,id,i)
    local b=a.cardUI and a.cardUI.slots["gambits"..i]
    if b and b.id==id then
        ignite(a,b)
        shiftLeft(a,b)
    end
end

local function buy(a,b)
    local s=a.cardUI
    if b.group=="choice" then
        if not commit(a,s.run:take(b.i)) then return end
    elseif b.group=="catalog" then
        if not commit(a,s.run:add(b.id)) then return end
    else
        if not commit(a,s.run:buy(b.group,b.i)) then return end
        if b.group=="packs" then
            a.cardBurns=nil
            audio.play("shop")
            return
        end
    end
    if b.dragged and b.pose and b.group~="choice" then
        local group=Cards[b.id].group
        s.transfers={[group..#s.run[group]]={id=b.id,pose=b.pose}}
        b.pose=nil
    end
end

local function remove(a,b)
    local r=a.cardUI.run
    if a.screen=="build" then
        if commit(a,r:remove(b.group,b.i)) then shiftLeft(a,b) end
    elseif a.screen=="shop" and b.group~="tokens" then
        if commit(a,r:sell(b.group,b.i)) then
            ignite(a,b)
            shiftLeft(a,b)
        end
    end
end

local function activate(a,b)
    if a.screen=="battle" then
        if b.group=="gambits" and a:canGambit() then a:useGambit(b.i,nil) end
    elseif b.group=="catalog" then
        buy(a,b)
    elseif a.screen=="build" then
        remove(a,b)
    else
        local s=a.cardUI
        if s.selection==b.key then s.selection=nil else s.selection=b.key end
        a.notice=nil
    end
end

function CardUI.dismiss(a)
    local s=a.cardUI
    if s and s.screen==a.screen and (s.grab or s.selection) then
        s.grab,s.selection,s.action=nil,nil,nil
        return true
    end
end

local function dragging(grab,px,py)
    return grab and not grab.fixed and ((px-grab.x)^2+(py-grab.y)^2>36)
end

function CardUI.press(a,x,y,buttonIndex)
    local s=a.cardUI
    if not s or not s.active or s.screen~=a.screen then return false end
    if buttonIndex==2 then return CardUI.dismiss(a) end
    if buttonIndex~=1 then return false end
    local action=s.action
    if action and UI.contains(action.x,action.y,action.w,action.h,x,y) then
        if action.fn then a:invoke(action) end
        return true
    end
    local b=slotAt(s,x,y)
    if not b then
        if s.selection then CardUI.dismiss(a) end
        return false
    end
    local fixed=(a.screen=="battle" and (b.group~="gambits" or not a:canGambit()))
        or (a.screen=="shop" and b.group=="tokens")
    s.grab={key=b.key,id=b.id,x=x,y=y,fixed=fixed}
    audio.play("select")
    return true
end

function CardUI.release(a,x,y,buttonIndex)
    local s=a.cardUI
    if not s or not s.grab or buttonIndex~=1 then return false end
    local grab=s.grab
    s.grab=nil
    local b=s.slots[grab.key]
    if not s.active or s.screen~=a.screen or not b or b.id~=grab.id then return true end
    if grab.fixed then
        if b.group=="tokens" then activate(a,b) end
    elseif not dragging(grab,x,y) or slotAt(s,x,y)==b then
        activate(a,b)
    elseif a.screen=="battle" then
        if b.group=="gambits" and a:canGambit() then
            local square=require("src.battle").square(a.run,x,y)
            if square or UI.contains(704,145,530,173,x,y) then a:useGambit(b.i,square) end
        end
    elseif b.owned then
        local target=slotAt(s,x,y)
        if target and b.group==target.group and b.group~="tokens" then
            if commit(a,s.run:swap(b.group,b.i,target.i)) then
                s.transfers={[target.key]=b,[b.key]=target}
            end
        elseif UI.contains(34,22,650,676,x,y) then
            remove(a,b)
        end
    elseif UI.contains(704,22,530,676,x,y) then
        buy(a,b)
    end
    return true
end

function CardUI.update(a,dt)
    a.cardDt=dt
    local s=a.cardUI
    if s and s.screen~=a.screen then a.cardUI=nil end
    local fires=a.cardBurns
    if fires then
        for i=#fires,1,-1 do
            local f=fires[i]
            f.t=f.t+dt/.78
            local pack=a.screen=="shop" and a.run.pack or nil
            if f.t>=1 or f.screen~=a.screen or f.pack~=pack or not a.prefs.animation then table.remove(fires,i) end
        end
    end
end

local function paint(b)
    local p=b.pose
    FX.draw(b.id,p and p.x or b.x,p and p.y or b.y,b.w,b.h,p)
end

-- Every face has one stable ID for pointer, controller/keyboard and drag.
-- Only pose state carries over between frames. Gameplay lives in Run.
local function face(a,id,group,i,x,y,w)
    local s=a.cardUI
    local key=group=="catalog" and "catalog_"..id or group..i
    local h=Cards[id].kind=="token" and w or w*4/3
    local owned=group=="gambits" or group=="jokers" or group=="tokens"
    local b={id=id,key=key,i=i,group=group,x=x,y=y,w=w,h=h,owned=owned}
    s.slots[key]=b
    local hit=UI.hit(key,x-w/2,y-h/2,w,h,function() activate(a,b) end)
    local grabbed=s.grab and s.grab.key==key
    local hot=grabbed or (hit and not s.grab)
    if hot then s.hot=b end
    local aiming=a.screen=="battle" and group=="gambits" and a.aim==i
    local selected=s.selection==key
    if hot or aiming or selected then
        local glow=aiming and c.mint or c.gold
        UI.box(x-w/2-4,y-h/2-4,w+8,h+8,glow,7,.82)
        UI.box(x-w/2-2,y-h/2-2,w+4,h+4,c.ink,6)
    end
    local mx,my=UI.mouseX,UI.mouseY
    local drag=grabbed and dragging(s.grab,mx,my)
    if drag then
        b.dragged=true
        -- Keep the grab point fixed, then expose the board square under it.
        x=x+mx-s.grab.x
        y=y+my-s.grab.y
        if a.screen=="battle" then x,y=mx+44,my-54 end
    end
    if a.prefs.animation then
        local previous=s.prev[key]
        local p=previous and previous.id==id and previous.pose or nil
        if not p and group=="choice" then
            p=FX.start(x,y+17,.82,(x-359)*.00035)
        end
        local rx,ry=(mx-x)*2/w,(my-y)*2/h
        if UI.keys then rx,ry=0,0 end
        b.pose=FX.pose(p,x,y-(hot and 4 or selected and 3 or 0),rx,ry,hot,drag,a.cardDt or 0)
    elseif drag then
        b.pose={x=x,y=y,z=1,a=0,light=0,tx=0,ty=0}
    end
    if not hot then paint(b) end
    return hot
end

local function name(a,id)
    return a:t(Cards[id].name,Cards[id].en)
end

local function rarity(a,id)
    local k=Cards[id].rarity
    local pt={"Comum","Incomum","Raro","Lendário"}
    local en={"Common","Uncommon","Rare","Legendary"}
    return a:t(pt[k],en[k]),Faces.rarity[k]
end

local function kind(a,id)
    local t=Cards[id].kind
    if t=="gambit" then return a:t("Gambito","Gambit") end
    if t=="joker" then return a:t("Coringa","Joker") end
    if t=="pack" then return a:t("Pacote","Pack") end
    return "Token"
end

-- Anchor to the card slot, so the panel stays steady while the illustration
-- tilts. Mirror the whole tip near the right edge, never over the selected card.
local function tooltip(a,b)
    local card=Cards[b.id]
    local w=322
    local lines,line={},""
    for word in a:t(card.desc,card.descEn):gmatch("%S+") do
        local joined=line=="" and word or line.." "..word
        if line~="" and UI.measure(joined,18,nil,true)>w-36 then
            lines[#lines+1],line=line,word
        else line=joined end
    end
    lines[#lines+1]=line
    local h=math.max(157,103+#lines*23)
    local right=b.x+b.w/2+18+w<=1266
    local x=right and b.x+b.w/2+18 or b.x-b.w/2-18-w
    local y=math.min(704-h,math.max(10,b.y-b.h/2-23))
    local mid=x+w/2
    local rank,tint=rarity(a,b.id)
    a.cardUI.tooltip={key=b.key,x=x,y=y,w=w,h=h}
    UI.panel(x,y,w,h,"16132e",tint)
    for i=0,3 do
        local dx=right and x-2-i*2 or x+w-1+i*2
        local dy=math.min(y+h-18,math.max(y+18,b.y-6))
        UI.rect(dx,dy-8+i*2,3,16-4*i,tint)
    end
    text(name(a,b.id),mid,y+25,32,c.white,"center",w-28)
    label(kind(a,b.id).."  /  "..rank,mid,y+53,tint,"center",w-26,16)
    UI.rect(x+19,y+72,w-38,2,"40395b")
    UI.rect(mid-7,y+71,14,4,tint)
    local cy=y+73+(h-73)/2-1
    for i,v in ipairs(lines) do
        label(v,mid,cy+(i-(#lines+1)/2)*23,c.pale,"center",w-34,18)
    end
end

-- Balance long names across two lines before letting the text renderer fit.
local function caption(s,x,y,tint,w,size,wrap)
    local split,best
    if wrap or UI.measure(s,20)>w then
        for index in s:gmatch("() ") do
            local wide=math.max(UI.measure(s:sub(1,index-1),22),UI.measure(s:sub(index+1),22))
            if not best or wide<best then split,best=index,wide end
        end
    end
    if split then
        text(s:sub(1,split-1),x,y-7,22,tint,"center",w)
        text(s:sub(split+1),x,y+11,22,tint,"center",w)
    else
        text(s,x,y,size,tint,"center",w)
    end
end

local function inventory(a)
    local s=a.cardUI
    local compact=a.screen=="battle"
    for j,group in ipairs({"gambits","jokers"}) do
        local list=s.run[group]
        local y=(compact and 339 or 120)+(j-1)*(compact and 190 or 299)
        local tint=j==1 and c.gold or "f997a8"
        local middle=compact and y+27 or y+34
        UI.panel(704,y,530,compact and 169 or 279)
        icon(j==1 and "bolt" or "joker",738,middle,2,tint)
        text(j==1 and a:t("Gambitos","Gambits") or a:t("Coringas","Jokers"),762,middle-2,33,c.white)
        label(#list.." / 5",1205,middle,#list==5 and tint or c.muted,"right")
        if j==1 and compact and #list>0 then
            local can=a:canGambit()
            label(can and a:t("Clique ou arraste","Click or drag") or a:t("Aguarde sua vez","Wait for your turn"),
                1124,middle,can and c.mint or c.muted,"right",186,15)
        elseif not compact then
            UI.rect(726,y+62,486,2,"39365b")
            if s.pack and Cards[s.pack.id].family==group then
                label(#list==5 and a:t("Cheio","Full") or a:t("Pacote aberto","Open pack"),
                    1124,middle,#list==5 and c.pink or c.mint,"right",173,16)
            end
        end
        local cy=compact and y+102 or y+143
        local width=compact and 75 or 84
        for i=1,5 do
            local x=969+(i-3)*(compact and 97 or 100)
            local edge=width/2+2
            local top=cy-width*2/3-2
            UI.box(x-edge,top,width+4,2*(cy-top),"3f3b65",6)
            UI.box(x-edge+2,top+2,width,2*(cy-top)-4,"10112a",5)
            icon("cog",x,cy,1,"4b466b")
            if list[i] then
                local hot=face(a,list[i],group,i,x,cy,width)
                if not compact and s.selection~=group..i then
                    caption(name(a,list[i]),x,y+232,hot and c.gold or c.pale,95,23)
                end
            end
        end
    end
end

function CardUI.battle(a)
    begin(a,a.run)
    inventory(a)
end

local function header(a)
    local r=a.cardUI.run
    UI.panel(704,22,530,79)
    if a.screen=="shop" then
        text(r.mode=="test" and a:t("Treino","Practice") or "Ante "..r.ante.." / 4",728,47,32,c.white)
        label(Stages.names[r.game].."   /   "..(Stages.seconds[r.game]/60).." min",729,77,c.pale)
    else
        text(a:t("Sua seleção","Your loadout"),728,61,36,c.white)
    end
    for i=1,4 do
        local id,x=r.tokens[i],993+(i-1)*64
        if id then face(a,id,"tokens",i,x,61,53)
        else
            UI.box(x-23,38,46,46,"232247",8)
            icon("coin",x,61,2,"4f4974")
        end
    end
end

local function fullPack(r,id)
    local card=Cards[id]
    return card.kind=="pack" and #r[card.family]>=5
end

local function buildLimit(r,id)
    local group=Cards[id].group
    if group~="gambits" and r:has(id) then return "duplicate" end
    if group~="tokens" and #r[group]>=5 then return "full" end
end

-- Shop actions are explicit. Hover only inspects, clicking selects, and the
-- attached button confirms. Keep the price and the action on the same slot.
local function shopAction(a,b)
    local s=a.cardUI
    local r=s.run
    if b.group=="tokens" then return end
    local key,action,style,ok,why
    if b.owned then
        key,style,ok="sell","sale",true
        action=a:t("Vender","Sell").." $"..r:sale(b.group,b.i)
    elseif b.group=="choice" then
        key,style="take","gold"
        ok,why=r:canTake(b.i)
        action=a:t("Escolher","Take")
    else
        key,style="buy","gold"
        ok,why=r:canBuy(b.group,b.i)
        local verb=b.group=="packs" and a:t("Abrir","Open") or a:t("Comprar","Buy")
        action=verb.." $"..r:cost(b.id)
    end
    local w=b.owned and 98 or b.group=="choice" and 128 or 153
    local x,y=b.x-w/2,b.y+b.h/2+10
    local function confirm()
        if s.selection~=b.key or s.run.pack~=s.pack then return end
        if b.owned then remove(a,b) else buy(a,b) end
    end
    local fn=ok and confirm or nil
    s.action={id=key,x=x,y=y,w=w,h=41,fn=fn}
    button(key,ok and action or reason(a,why),x,y,w,41,fn,style)
end

local function displayItem(a,id,group,i,x,y)
    if not id then
        UI.box(x-50,y-65,100,130,"232247",7)
        icon("tick",x,y,3,c.mint)
        label(a:t("Vendido","Sold"),x,y+95,c.muted,"center")
        return
    end
    local price=a.run:cost(id)
    local hot=face(a,id,group,i,x,y,group=="token" and 114 or 102)
    if a.cardUI.selection==group..i then return end
    caption(name(a,id),x,y+89,hot and c.gold or c.white,187,27,group=="packs")
    text("$"..price,x,y+121,27,a.run.cash>=price and c.gold or c.pink,"center")
end

local function pack(a)
    local s=a.cardUI
    local p=s.pack
    local family=Cards[p.id].family
    local free=5-#s.run[family]
    local tint=family=="gambits" and c.gold or "f997a8"
    UI.panel(34,22,650,676)
    icon(family=="gambits" and "bolt" or "joker",80,66,3,tint)
    text(name(a,p.id),116,64,40,c.white,nil,421)
    UI.gold(566,64,s.run.cash)
    UI.rect(62,102,594,2,"474269")
    label(a:t("Escolhas restantes","Picks left").."   "..p.remaining,64,141,c.gold,nil,nil,19)
    label(a:t("Espaços livres","Free slots").."   "..free,654,141,free>0 and c.mint or c.pink,"right",nil,19)
    local n=#p.choices
    local w=n==2 and 146 or 118
    for i,id in ipairs(p.choices) do
        local x=359+(i-(n+1)/2)*(n==2 and 228 or 153)
        local y=292
        if id then
            local hot=face(a,id,"choice",i,x,y,w)
            if s.selection~="choice"..i then
                caption(name(a,id),x,424,hot and c.gold or c.white,n==2 and 208 or 146,27)
            end
            local rank,color=rarity(a,id)
            label(rank,x,469,color,"center")
        else
            UI.box(x-w/2,y-w*2/3,w,w*4/3,c.panel,7)
            icon("tick",x,y,3,c.mint)
            label(a:t("Escolhida","Taken"),x,424,c.muted,"center")
        end
    end
    UI.rect(62,507,594,2,"474269")
    local note
    if free==0 then
        note=family=="gambits" and a:t("Venda um gambito à direita para liberar espaço.","Sell a gambit on the right to free a slot.")
            or a:t("Venda um coringa à direita para liberar espaço.","Sell a joker on the right to free a slot.")
    else
        note=a:t("Selecione uma carta ou arraste para o inventário.","Select a card or drag it to your inventory.")
    end
    label(note,359,551,free==0 and c.pink or c.pale,"center",570,19)
    button("skip",a:t("Pular","Skip"),228,590,262,54,function() commit(a,s.run:skip()) end,nil,"next")
    header(a)
    inventory(a)
end

function CardUI.shop(a)
    local r=a.run
    local s=begin(a,r)
    if s.pack then return pack(a) end
    local test=r.mode=="test"
    UI.panel(34,22,650,676)
    icon("tower",81,66,4,c.gold)
    text(test and a:t("Loja de teste","Practice shop") or a:t("Loja da torre","Tower shop"),117,62,49,c.white)
    UI.lives(441,63,r.lives)
    UI.gold(566,64,r.cash)
    UI.rect(62,102,594,2,"474269")
    for i,id in ipairs(r.offers) do
        displayItem(a,id,"offers",i,359+(i-(#r.offers+1)/2)*212,193)
    end
    UI.rect(62,337,594,2,"474269")
    UI.rect(253,354,2,197,"474269")
    displayItem(a,r.token,"token",1,155,425)
    for i,id in ipairs(r.packs) do displayItem(a,id,"packs",i,353+(i-1)*207,425) end
    UI.rect(62,565,594,2,"474269")
    local cost=r:price()
    button("reroll","Reroll   $"..cost,64,586,210,52,r.cash>=cost and function() commit(a,r:reroll()) end or nil,nil,"continue")
    local proceed=test and a:t("Jogar","Play") or a:t("Próximo jogo","Next game")
    button("next",proceed,290,586,364,52,function() a:resumeGame() end,"gold","play")
    local leave=test and a:t("Voltar ao treino","Back to practice") or a:t("Salvar e voltar ao menu","Save and return to menu")
    local hot=UI.hit("save",166,651,386,44,function() if test then a:back() else a:home() end end)
    label(leave,359,673,hot and c.gold or c.pale,"center")
    header(a)
    inventory(a)
end

local function catalogue(a)
    local s=a.cardUI
    local titles={a:t("Gambitos","Gambits"),a:t("Coringas","Jokers"),"Tokens"}
    for i,group in ipairs({"gambits","jokers","tokens"}) do
        button("tab_"..group,titles[i],60+(i-1)*201,106,193,43,function()
            s.category,s.page,s.selection=group,1,nil
        end,group==s.category and "gold" or nil)
    end
    local list=Cards[s.category]
    local pages=math.ceil(#list/10)
    for i=1,10 do
        local id=list[(s.page-1)*10+i]
        local x,y=117+121*((i-1)%5),247+191*math.floor((i-1)/5)
        if id and s.category=="jokers" and s.run:has(id) then
            UI.box(x-48,y-64,96,128,c.panel,7)
            icon("tick",x,y,3,c.mint)
            label(a:t("No baralho","In deck"),x,y+87,c.muted,"center",114,16)
        elseif id then
            local hot=face(a,id,"catalog",i,x,y,96)
            caption(name(a,id),x,y+87,hot and c.gold or c.white,115,23)
            if s.run:has(id) then
                UI.box(x+29,y-66,24,24,c.mint,3)
                icon("tick",x+41,y-54,2,c.ink)
            end
        end
    end
    if pages>1 then
        button("pagePrev","",65,562,68,40,s.page>1 and function() s.page=s.page-1 end or nil,nil,"back")
        text(s.page.."  /  "..pages,188,581,28,c.white,"center")
        button("pageNext","",244,562,68,40,s.page<pages and function() s.page=s.page+1 end or nil,nil,"next")
    end
    button("back",a:t("Concluir","Done"),367,555,287,53,function() a:back() end,"gold","tick")
    UI.rect(62,633,594,2,"474269")
    label(a:t("Clique no inventário para remover. Arraste para reordenar.",
        "Click an owned card to remove it. Drag to reorder."),359,665,c.muted,"center",599,16)
end

function CardUI.build(a)
    begin(a,a.practice.build)
    UI.panel(34,22,650,676)
    icon("edit",84,64,3,c.gold)
    text(a:t("Montar baralho","Build a deck"),120,61,48,c.white)
    label(a:t("Modo teste","Practice"),650,63,c.mint,"right")
    catalogue(a)
    header(a)
    inventory(a)
end

local function dropHint(a,b)
    local s=a.cardUI
    local note
    if a.screen=="battle" then
        note=a:t("Solte aqui para usar ou mire no tabuleiro.","Drop here to use or aim at the board.")
    elseif b.group=="choice" then
        local ok,why=s.run:canTake(b.i)
        note=ok and a:t("Solte para escolher","Drop to take") or reason(a,why)
    elseif b.owned then
        if a.screen=="build" then note=a:t("Solte para remover","Drop to remove")
        elseif b.group~="tokens" then note=a:t("Solte para vender","Drop to sell").."   $"..s.run:sale(b.group,b.i) end
    elseif a.screen=="build" then
        local limit=buildLimit(s.run,b.id)
        note=limit and reason(a,limit) or a:t("Solte para adicionar","Drop to add")
    else
        local ok,why=s.run:canBuy(b.group,b.i)
        note=ok and a:t("Solte para comprar","Drop to buy").."   $"..s.run:cost(b.id) or reason(a,why)
        if ok and fullPack(s.run,b.id) then note=a:t("Abrir com inventário cheio","Open with full inventory").."   $"..s.run:cost(b.id) end
    end
    if not note then return end
    local x,y,w,h=704,120,530,145
    if a.screen=="battle" then x,y,w,h=704,145,530,173
    elseif b.owned then x,y,w,h=34,265,650,145 end
    local tint=b.owned and c.pink or c.mint
    UI.panel(x,y,w,h,c.night,tint)
    text(name(a,b.id),x+w/2,y+h/2-23,30,c.pale,"center",w-48)
    text(note,x+w/2,y+h/2+17,33,tint,"center",w-48)
end

function CardUI.drawEffects(a)
    local s=a.cardUI
    if not s or s.screen~=a.screen or not s.active then return end
    local selected=s.slots[s.selection]
    local b=s.hot or selected
    local drag=dragging(s.grab,UI.mouseX,UI.mouseY)
    if a.cardBurns then
        for _,f in ipairs(a.cardBurns) do
            if f.screen==a.screen and f.pack==s.pack then FX.burn(f) end
        end
    end
    if b and drag then
        dropHint(a,b)
        paint(b)
    else
        if selected and a.screen=="shop" then shopAction(a,selected) end
        if s.hot then paint(s.hot) end
        if b then tooltip(a,b) end
    end
end

return CardUI
