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
    s.action,s.holdAction,s.tooltip=nil,nil,nil
    s.tools={}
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
    a.cardUI.selection,a.cardUI.action,a.cardUI.holdAction=nil,nil,nil
    a.cardUI.forge,a.cardUI.tools=nil,{}
    a.notice=nil
    if a.screen=="shop" and a.run.mode~="test" then a:save() end
    return true
end

-- These contextual controls must receive the click before a click outside
-- a card dismisses the selection. Keyboard actions share the same callback.
local function tool(s,key,title,x,y,w,fn,style)
    s.tools[#s.tools+1]={id=key,x=x,y=y,w=w,h=36,fn=fn}
    button(key,title,x,y,w,36,fn,style)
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
    for i=b.i+1,math.max(5,#s.run[b.group]+1) do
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
        local index=#s.run[group]
        if group=="tokens" then
            -- A level II token replaces level I in its original slot.
            for i,id in ipairs(s.run.tokens) do if id==b.id then index=i break end end
        end
        s.transfers={[group..index]={id=b.id,pose=b.pose}}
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
    if s and s.screen==a.screen and (s.grab or s.selection or s.forge) then
        s.grab,s.selection,s.action,s.holdAction=nil,nil,nil,nil
        s.forge,s.tools=nil,{}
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
    for _,entry in ipairs(s.tools) do
        if UI.contains(entry.x,entry.y,entry.w,entry.h,x,y) then
            if entry.fn then a:invoke(entry) end
            return true
        end
    end
    local action=s.action
    if action and UI.contains(action.x,action.y,action.w,action.h,x,y) then
        if action.fn then a:invoke(action) end
        return true
    end
    local hold=s.holdAction
    if hold and UI.contains(hold.x,hold.y,hold.w,hold.h,x,y) then
        a:invoke(hold)
        return true
    end
    local b=slotAt(s,x,y)
    if not b then
        if s.selection or s.forge then CardUI.dismiss(a) end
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
    local x,y=p and p.x or b.x,p and p.y or b.y
    FX.draw(b.id,x,y,b.w,b.h,p)
    if b.expiry then
        local tint=b.expiry=="turn" and c.pink or c.mint
        UI.box(x-31,y+b.h/2-17,62,19,tint,3)
        label(b.expiryLabel,x,y+b.h/2-8,c.ink,"center",57,14)
    end
end

-- Every face has one stable ID for pointer, controller/keyboard and drag.
-- Only pose state carries over between frames. Gameplay lives in Run.
local function face(a,id,group,i,x,y,w)
    local s=a.cardUI
    local key=group=="catalog" and "catalog_"..id or group..i
    local h=Cards[id].kind=="token" and w or w*4/3
    local owned=group=="gambits" or group=="jokers" or group=="tokens"
    local b={id=id,key=key,i=i,group=group,x=x,y=y,w=w,h=h,owned=owned}
    if a.screen=="battle" and group=="gambits" then
        local expiry=s.run.effects.players[s.run.side].expiry
        b.expiry=expiry and expiry[i]
        b.expiryLabel=b.expiry=="turn" and a:t("Turno","Turn") or a:t("Partida","Match")
    end
    s.slots[key]=b
    local hit=UI.hit(key,x-w/2,y-h/2,w,h,function() activate(a,b) end)
    local grabbed=s.grab and s.grab.key==key
    local hot=grabbed or (hit and not s.grab)
    if hot then s.hot=b end
    local aiming=a.screen=="battle" and group=="gambits" and a.aim==i
    local selected=s.selection==key
    local pair=s.forge and group=="gambits" and (i==s.forge or s.run:canForge(s.forge,i))
    if hot or aiming or selected or pair then
        local glow=(aiming or pair and i~=s.forge) and c.mint or c.gold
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

local function description(a,b,card)
    local desc=a:t(card.desc,card.descEn)
    local r=a.cardUI.run
    if b.expiry=="turn" then
        return desc..a:t(" Expira no fim deste turno."," Expires at the end of this turn.")
    elseif b.expiry=="match" then
        if card.id=="quake" then
            return a:t("Cópia da Gráfica. Cause 2 de dano em 3 × 3, inclusive a aliados. Reis são imunes. Aguarde 3 rodadas para repetir Terremoto na mesma peça. Expira nesta partida.",
                "Press copy. Deal 2 damage in a 3 × 3 area, including allies. Kings are immune. Wait 3 rounds to repeat Earthquake on a piece. Expires after this match.")
        end
        return desc..a:t(" Expira no fim desta partida."," Expires at the end of this match.")
    end
    if b.group=="packs" then
        local count=r:packCount(card.id)
        if count~=card.count then
            local family=card.family=="gambits" and "gambitos" or "coringas"
            desc=a:t("Revele "..count.." "..family.." e escolha até "..card.picks..".",
                "Reveal "..count.." "..card.family.." and pick up to "..card.picks..".")
        end
        local weights=r:odds(true)
        local function percent(points)
            return (tostring(points/100):gsub("%.",a:t(",","."))).."%"
        end
        local left=r.legendaryInterval-r.dryPacks
        if left==1 then
            return desc..a:t(" Este pacote garante uma lendária!"," This pack guarantees a legendary!")
        end
        return desc..a:t(" Chances base por carta de "," Base odds per draw are ")..percent(weights[3])..a:t(" rara e "," rare and ")
            ..percent(weights[4])..a:t(" lendária. Lendária em até "," legendary. Legendary within ")
            ..left..a:t(" pacotes."," packs.")
    elseif b.group=="mail" then
        return desc..a:t(" Correio Real permite recomprar este gambito da partida anterior.",
            " Royal Mail lets you buy back this gambit from the previous match.")
    elseif b.group=="offers" and a.cardUI.selection==b.key then
        if r.reserved and r.reserved.slot==b.i and r:tokenLevel("hourglass")>0 then
            return desc..a:t(" A reserva fica mais barata a cada nova visita. Preço mínimo de $1.",
                " This hold gets cheaper with each new visit. Minimum price $1.")
        end
        return desc..a:t(" Reserve uma carta para mantê-la nos rerolls e nas próximas lojas.",
            " Reserve one card to keep it through rerolls and future visits.")
    elseif a.screen=="shop" and b.owned then
        if b.group~="tokens" and r:normalSale(b.group,b.i)==0 then
            desc=desc..a:t(" Carta grátis, sem revenda."," Free card, no resale value.")
        end
        if b.id=="C18" then
            return desc..a:t(" Carimbos "," Stamps ")..r.stamps.."/3."
        elseif b.id=="C27" then
            return desc..a:t(" Reserva de "," Banked ")..r.pocket.." s."
        elseif b.id=="C34" and r.lastForgeAnte==r.ante then
            return desc..a:t(" Já usada neste ante."," Already used this ante.")
        end
    elseif a.screen=="battle" and b.group=="jokers" then
        local player=r.effects.players[r.side]
        if b.id=="check" then
            return desc..a:t(" Xeques pagos nesta partida "," Checks paid this match ")..(player.checksPaid or 0).."/3."
        elseif b.id=="sacrifice" or b.id=="refund" then
            return desc..a:t(" Já recebeu $"," Already paid $")..(player.lossPaid or 0)..a:t(" de $12."," of $12.")
        end
    end
    return desc
end

local damageCards={hammer=true,quake=true,virus=true,strongVirus=true,pandemic=true,
    ultimatum=true,G09=true,G18=true,G26=true,G27=true,C09=true,C25=true}

-- The shop previews the next starting position. During play, count the
-- pieces still on the board instead, including promotions and conversions.
local function details(a,b,card)
    local r=a.cardUI.run
    local lines={}
    local function add(s,tint)
        lines[#lines+1]={s,tint or c.mint}
    end
    if b.id=="virus" or b.id=="pandemic" or b.id=="strongVirus" or b.id=="zombie" then
        add(a:t("Vírus   ·   3 de vida inicial, −1 por turno.","Virus   ·   3 starting HP, −1 each turn."),c.amber)
        add(a:t("Dose temporária cura. Vacina também protege.","Temporary dose cures. Vaccine also protects."))
    elseif b.id=="poison" or b.id=="antidote" or b.id=="immunity" then
        add(a:t("Veneno   ·   Antídoto interrompe a contagem.","Poison   ·   Antidote stops the countdown."))
        add(a:t("Contra vírus, use Dose temporária ou Vacina.","Use Temporary dose or Vaccine against viruses."),c.amber)
    elseif b.id=="vaccine" or b.id=="dose" then
        add(a:t("A cura cancela a conversão por Vírus zombie.","Curing cancels a pending Zombie virus conversion."))
        add(a:t("Contra veneno, use Antídoto.","Use Antidote against poison."),c.amber)
    elseif damageCards[b.id] then
        add(a:t("Cada peça começa com 3 de vida.","Pieces start with 3 HP."),c.amber)
        add(a:t("Ao chegar a 0, ela cai.","At 0 HP, the piece falls."),c.amber)
    elseif b.id=="goldR" or b.id=="rookMan" then
        if a.screen=="battle" then
            local rook=r.side=="w" and "r" or "R"
            local n=0
            for sq in pairs(r.effects.marks) do
                if r.board:piece(sq)==rook then n=n+1 end
            end
            add(a:t("Torres rivais em jogo","Enemy rooks in play").."   "..n)
        elseif r:has("evilRook") then
            add(a:t("0 alvos no início da partida.","0 targets at the start of the match."),c.pink)
            add(a:t("EvilRookMan remove as duas torres.","EvilRookMan removes both rooks."),c.pink)
        else
            add(a:t("2 torres rivais no início da partida.","2 enemy rooks at the start of the match."))
            add(a:t("Com EvilRookMan, restam 0.","With EvilRookMan, 0 remain."),c.amber)
        end
    elseif b.id=="evilRook" and a.screen~="battle" then
        add(a:t("RookMan e Torres de ouro   ·   0 alvos iniciais","RookMan and Golden rooks   ·   0 starting targets"),c.pink)
        add(a:t("A remoção não conta como captura.","Removing a rook is not a capture."),c.amber)
    elseif b.id=="doubleGold" then
        local n=0
        for _,id in ipairs(r.gambits) do if id=="midas" then n=n+1 end end
        add(a:t("Toque de Midas na mão","Midas touch in hand").."   "..n,n>0 and c.mint or c.amber)
        if a.screen=="battle" then
            local gold=0
            for sq,m in pairs(r.effects.marks) do
                local p=r.board:piece(sq)
                if m.gold and p and (p==p:upper())==(r.side=="w") then gold=gold+1 end
            end
            add(a:t("Suas peças douradas","Your golden pieces").."   "..gold,c.gold)
        else
            add(a:t("Capturar um cavalo de $3 rende $6.","Taking a $3 knight earns $6."),c.gold)
        end
    end
    if a.screen~="shop" then return lines end
    if b.group=="token" and card.base=="royalMail" then
        for i=1,card.level do
            local price=r:mailPrice(i,true)
            if price then
                add(name(a,r.mail[i]).."   ·   $"..price)
            end
        end
        if #lines==0 then
            add(a:t("Nenhuma recompra nesta visita.","No buybacks this visit."),c.amber)
        elseif card.level==2 and not r.mail[2] then
            add(a:t("Sem segunda opção nesta visita.","No second option this visit."),c.amber)
        end
    elseif b.group=="choice" or b.owned and card.kind~="token" then
        local now,normal,shared
        if b.group=="choice" then
            now,normal=r:packSale(b.i)
        else
            now,normal=r:sale(b.group,b.i),r:normalSale(b.group,b.i)
            shared=r:sharedBudget(b.group,b.i)
        end
        if shared then
            add(a:t("Limite do pacote nesta loja","Shared pack limit this visit").."   $"..shared,c.amber)
        end
        if now<normal then
            add(a:t("Revenda agora","Resell now").."   $"..now.."   /   "..a:t("Após a partida","After a match").."   $"..normal,c.gold)
        end
    end
    return lines
end

-- Reuse the other inventory row as a reading panel. Leave the offer,
-- its alternatives, the matching inventory and the exchange controls visible.
local function tooltip(a,b)
    local card=Cards[b.id]
    local battle=a.screen=="battle"
    local family=card.family or card.group
    local x,y,w,h=704,family=="gambits" and 419 or 120,530,279
    if battle then y,h=22,296 end
    -- A pinned description must yield to mouse input over the covered row.
    if not a.cardUI.hot and not UI.keys and UI.contains(x,y,w,h) then return end
    local lines,line={},""
    for word in description(a,b,card):gmatch("%S+") do
        local joined=line=="" and word or line.." "..word
        if line~="" and UI.measure(joined,20,nil,true)>w-56 then
            lines[#lines+1],line=line,word
        else line=joined end
    end
    lines[#lines+1]=line
    local extra=details(a,b,card)
    local step=math.min(27,math.floor((h-104)/(#lines+#extra)))
    local body=h-(#extra>0 and 20+#extra*step or 0)
    local mid=x+w/2
    local rank,tint=rarity(a,b.id)
    if card.kind=="token" then
        rank=card.level==2 and a:t("Aprimorado","Upgraded") or a:t("Básico","Basic")
        tint=card.level==2 and c.gold or c.mint
    end
    if b.group=="offers" or b.group=="mail" then rank=rank.."  /  $"..a.cardUI.run:offerPrice(b.group,b.i) end
    a.cardUI.tooltip={key=b.key,x=x,y=y,w=w,h=h}
    UI.panel(x,y,w,h,"16132e",tint)
    text(name(a,b.id),mid,y+25,38,c.white,"center",w-48)
    label(kind(a,b.id).."  /  "..rank,mid,y+55,tint,"center",w-48,18)
    UI.rect(x+19,y+72,w-38,2,"40395b")
    UI.rect(mid-7,y+71,14,4,tint)
    local cy=y+73+(body-73)/2-1
    for i,v in ipairs(lines) do
        label(v,mid,cy+(i-(#lines+1)/2)*step,c.pale,"center",w-50,math.min(20,step-1))
    end
    if #extra>0 then
        UI.rect(x+19,y+body-2,w-38,2,"40395b")
        for i,row in ipairs(extra) do
            label(row[1],mid,y+body-4+i*step,row[2],"center",w-50,math.min(19,step-1))
        end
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

local function inventoryTools(a,group,y)
    local s=a.cardUI
    local r=s.run
    local b=s.slots[s.selection]
    local selected=b and b.group==group and b.i
    local x=1146
    if group=="gambits" and r:has("C34") and r.lastForgeAnte~=r.ante then
        local first=s.forge
        local active=selected and (not first and r:canForge(selected) or first and r:canForge(first,selected))
        local title=a:t("Fundição","Forge")
        if first then
            title=active and a:t("Fundir ","Fuse ")..first.."+"..selected or a:t("Escolha o par","Pick a pair")
        end
        x=x-132
        tool(s,"forge",title,x,y-18,132,active and function()
            if first then
                commit(a,r:forge(first,selected))
            else
                s.forge,s.selection=selected,nil
                audio.play("select")
            end
        end or nil,active and "gold" or nil)
        x=x-7
    end
    if r.perks.mirror then
        local allowed=selected and r:normalSale(group,selected)>0
        tool(s,"mirror_"..group,a:t("Espelho","Mirror"),x-105,y-18,105,allowed and function()
            commit(a,r:mirror(group,selected))
        end or nil)
    end
end

local function inventory(a)
    local s=a.cardUI
    local compact=a.screen~="shop" and a.screen~="build"
    for j,group in ipairs({"gambits","jokers"}) do
        local list=s.run[group]
        local y=(compact and 339 or 120)+(j-1)*(compact and 190 or 299)
        local tint=j==1 and c.gold or "f997a8"
        local middle=compact and y+27 or y+34
        UI.panel(704,y,530,compact and 169 or 279)
        icon(j==1 and "bolt" or "joker",738,middle,2,tint)
        text(j==1 and a:t("Gambitos","Gambits") or a:t("Coringas","Jokers"),762,middle-2,33,c.white)
        label(#list>5 and ("5 + "..(#list-5)) or (#list.." / 5"),1205,middle,#list>=5 and tint or c.muted,"right")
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
        local slots=math.max(5,#list)
        local spacing=compact and 485/slots or 100
        local width=compact and math.min(75,math.floor(spacing-14)) or 84
        for i=1,slots do
            local x=969+(i-(slots+1)/2)*spacing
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
        if a.screen=="shop" and not s.pack then inventoryTools(a,group,middle) end
    end
end

function CardUI.battle(a)
    begin(a,a.run)
    inventory(a)
end

local function pace(r)
    return Stages.names[r.game].."  "..(Stages.seconds[r.game]/60).." min"
end

local function header(a)
    local r=a.cardUI.run
    local slots=math.max(4,#r.tokens)
    local step=math.min(64,348/slots)
    local space=1217-728-step*slots-10
    UI.panel(704,22,530,79)
    if a.screen=="shop" then
        text(r.mode=="test" and a:t("Treino","Practice") or "Ante "..r.ante.." / 4",728,47,32,c.white,nil,space)
        local nextGame=space<170 and pace(r) or a:t("Próxima","Next").."  ·  "..pace(r)
        label(nextGame,729,77,c.pale,nil,space)
    else
        text(a:t("Sua seleção","Your loadout"),728,61,36,c.white,nil,space)
    end
    for i=1,slots do
        local id,x=r.tokens[i],1217-(slots-i+.5)*step
        if id then face(a,id,"tokens",i,x,61,math.min(53,step-6))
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
        local price=r:sale(b.group,b.i)
        action=price==0 and a:t("Descartar","Discard") or a:t("Vender","Sell").." $"..price
    elseif b.group=="choice" then
        key,style="take","gold"
        ok,why=r:canTake(b.i)
        action=a:t("Escolher","Take")
    else
        key,style="buy","gold"
        ok,why=r:canBuy(b.group,b.i)
        local verb=b.group=="packs" and a:t("Abrir","Open")
            or b.group=="mail" and a:t("Recomprar","Buy back") or a:t("Comprar","Buy")
        action=verb.." $"..r:offerPrice(b.group,b.i)
    end
    local reservable=b.group=="offers"
    local stacked=reservable and #r.offers>3
    local w=b.owned and 98 or b.actionWidth or 153
    local x,y,h=b.x-w/2,b.y+b.h/2+10,stacked and 34 or 41
    if reservable then
        if stacked then x,w=b.x-66,132 else x,w=b.x-100,108 end
        local held=r.reserved and r.reserved.slot==b.i
        local title=held and a:t("Liberar","Release") or a:t("Reservar","Reserve")
        local function toggle()
            if s.selection==b.key and r.offers[b.i]==b.id then commit(a,r:reserve(b.i)) end
        end
        local left,top,width=stacked and x or x+114,stacked and y+41 or y,stacked and w or 86
        s.holdAction={id="reserve",x=left,y=top,w=width,h=h,fn=toggle}
        button("reserve",title,left,top,width,h,toggle,held and "sale" or nil)
    end
    local function confirm()
        if s.selection~=b.key or s.run.pack~=s.pack then return end
        if b.owned then remove(a,b) else buy(a,b) end
    end
    local fn=ok and confirm or nil
    s.action={id=key,x=x,y=y,w=w,h=h,fn=fn}
    local disabled=why=="funds" and (a:t("Falta $","Need $")..(r:offerPrice(b.group,b.i)-r.cash))
    button(key,ok and action or disabled or reason(a,why),x,y,w,h,fn,style)
end

local function displayItem(a,id,group,i,x,y,spacing)
    local w=spacing and 84 or group=="token" and 114 or 102
    local limit=spacing and spacing-10 or 187
    if not id then
        local width=spacing and 84 or 100
        UI.box(x-width/2,y-width*.65,width,width*1.3,"232247",7)
        icon("tick",x,y,3,c.mint)
        label(a:t("Vendido","Sold"),x,y+95,c.muted,"center",limit)
        return
    end
    local price=a.run:offerPrice(group,i)
    local hot=face(a,id,group,i,x,y,w)
    a.cardUI.slots[group..i].captionWidth=limit
    if spacing then a.cardUI.slots[group..i].actionWidth=limit end
    if a.cardUI.selection==group..i then return end
    caption(name(a,id),x,y+(spacing and 80 or 89),hot and c.gold or c.white,limit,spacing and 23 or 27,group=="packs")
    local held=group=="offers" and a.run.reserved and a.run.reserved.slot==i
    local prefix=held and a:t("Reservada  ","Reserved  ") or ""
    text(prefix.."$"..price,x,y+(spacing and 112 or 121),27,held and c.mint or a.run.cash>=price and c.gold or c.pink,"center",limit)
end

local function pack(a)
    local s=a.cardUI
    local p=s.pack
    local family=Cards[p.id].family
    local free=5-#s.run[family]
    local tint=family=="gambits" and c.gold or "f997a8"
    UI.panel(34,22,650,676)
    icon(family=="gambits" and "bolt" or "joker",80,66,3,tint)
    text(name(a,p.reward or p.id),116,64,40,c.white,nil,421)
    UI.gold(566,64,s.run.cash)
    UI.rect(62,102,594,2,"474269")
    label(a:t("Escolhas restantes","Picks left").."   "..p.remaining,64,132,c.gold,nil,nil,19)
    label(a:t("Espaços livres","Free slots").."   "..free,654,132,free>0 and c.mint or c.pink,"right",nil,19)
    local budget=s.run:packBudget()
    if budget and not p.reward then
        local limit=Cards[p.id].picks>1 and a:t("Limite de revenda das duas cartas nesta loja","Combined resale limit this visit")
            or a:t("Limite de revenda nesta loja","Resale limit this visit")
        if budget<p.paid then limit=a:t("Limite de revenda restante nesta loja","Resale limit left for this pack") end
        label(limit.."   ·   $"..budget,359,168,c.pale,"center",580,18)
    end
    local n=#p.choices
    local spacing=n==2 and 228 or math.min(153,612/n)
    local w=n==2 and 146 or math.min(118,spacing-18)
    for i,id in ipairs(p.choices) do
        local x=359+(i-(n+1)/2)*spacing
        local y=292
        if id then
            local hot=face(a,id,"choice",i,x,y,w)
            local slot=s.slots["choice"..i]
            slot.actionWidth=math.min(128,spacing-8)
            slot.captionWidth=math.min(208,spacing-7)
            if s.selection~="choice"..i then
                caption(name(a,id),x,424,hot and c.gold or c.white,slot.captionWidth,n>4 and 23 or 27)
            end
            local rank,color=rarity(a,id)
            label(rank,x,460,color,"center",spacing-8)
            local sale=s.run:packSale(i)
            label(a:t("Revenda","Resale").." $"..sale,x,489,sale>0 and c.gold or c.muted,"center",spacing-8,17)
        else
            UI.box(x-w/2,y-w*2/3,w,w*4/3,c.panel,7)
            icon("tick",x,y,3,c.mint)
            label(a:t("Escolhida","Taken"),x,424,c.muted,"center",spacing-8)
        end
    end
    UI.rect(62,516,594,2,"474269")
    local note
    if free==0 then
        note=family=="gambits" and a:t("Venda um gambito à direita para liberar espaço.","Sell a gambit on the right to free a slot.")
            or a:t("Venda um coringa à direita para liberar espaço.","Sell a joker on the right to free a slot.")
    elseif p.reward then
        note=a:t("Escolha um gambito grátis. Sem valor de venda.","Pick one free gambit. No resale value.")
    elseif p.light then
        note=a:t("Mochila Leve permite trocar uma opção comum.","Light Pack lets you replace a common option.")
    else
        note=a:t("Selecione uma carta ou arraste para o inventário.","Select a card or drag it to your inventory.")
    end
    label(note,359,551,free==0 and c.pink or c.pale,"center",570,19)
    local skip=a:t("Pular","Skip").."   +$"..(s.run:refund() or 0)
    button("skip",skip,p.light and 393 or 228,590,262,54,function() commit(a,s.run:skip()) end,nil,"next")
    if p.light then
        local b=s.slots[s.selection]
        local allowed=b and b.group=="choice" and Cards[b.id].rarity==1
        tool(s,"replaceChoice",a:t("Trocar comum","Replace common"),64,599,304,allowed and function()
            commit(a,s.run:replaceChoice(b.i))
        end or nil)
    end
    header(a)
    inventory(a)
end

local function specials(a,r)
    local level=r:tokenLevel("royalMail")
    local mail=r.mail or {}
    local slots=math.min(level,#mail)
    if slots==0 and level>0 then slots=1 end
    local spacing=slots>0 and 610/(3+slots) or nil
    local x=spacing and 54+spacing/2 or 155
    local y=spacing and 431 or 425
    UI.rect(spacing and 53+spacing or 253,354,2,197,"474269")
    displayItem(a,r.token,"token",1,x,y,spacing)
    for i,id in ipairs(r.packs) do
        displayItem(a,id,"packs",i,spacing and x+i*spacing or 353+(i-1)*207,y,spacing)
    end
    if slots==0 then return end
    local left=54+spacing*3
    UI.rect(left-1,354,2,197,"474269")
    label(a:t("Correio Real","Royal Mail"),(left+664)/2,354,c.mint,"center",spacing*slots-8,16)
    if #mail==0 then
        local mid=(left+664)/2
        icon("bolt",mid,420,3,c.muted)
        label(a:t("Use um gambito","Use a gambit"),mid,470,c.pale,"center",spacing-14,16)
        label(a:t("na partida.","in a match."),mid,492,c.pale,"center",spacing-14,16)
    else
        for i=1,slots do displayItem(a,mail[i],"mail",i,x+(i+2)*spacing,y,spacing) end
    end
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
    local notes={}
    if r.perks.front then notes[#notes+1]=a:t("−$2 até reroll","−$2 until reroll") end
    if r.perks.book then notes[#notes+1]=a:t("Caderneta −$2","Stamp card −$2")
    elseif r:has("C18") then notes[#notes+1]=a:t("Carimbos ","Stamps ")..r.stamps.."/3" end
    if r.pocket>0 then notes[#notes+1]="+"..r.pocket.." s" end
    if #notes>0 then label(table.concat(notes,"   /   "),359,91,c.mint,"center",551,14) end
    UI.rect(62,102,594,2,"474269")
    local spacing=#r.offers>3 and 153 or nil
    for i,id in ipairs(r.offers) do
        displayItem(a,id,"offers",i,359+(i-(#r.offers+1)/2)*(spacing or 212),spacing and 185 or 193,spacing)
    end
    UI.rect(62,337,594,2,"474269")
    specials(a,r)
    UI.rect(62,565,594,2,"474269")
    local cost=r:price()
    button("reroll","Reroll   $"..cost,64,586,210,52,r.cash>=cost and function() commit(a,r:reroll()) end or nil,nil,"continue")
    local proceed=a:t("Jogar","Play").."   ·   "..pace(r)
    button("next",proceed,290,586,364,52,function() a:resumeGame() end,"gold","play")
    local leave=test and a:t("Voltar ao treino","Back to practice") or a:t("Salvar e voltar ao menu","Save and return to menu")
    local counter=r:counterLeft()
    local bazaar=r:has("C29") and not r.perks.barter
    local crowded=counter>0 and bazaar and r.perks.collector
    local x,w=64,crowded and 140 or 159
    if r.perks.collector then
        tool(s,"collect",a:t("Gambito grátis","Free gambit"),x,650,w,function() commit(a,r:collect()) end,"gold")
        x=x+w+9
    end
    local selected=s.slots[s.selection]
    local index=selected and selected.group=="offers" and selected.i
    if bazaar then
        tool(s,"barter",a:t("Bazar Noturno","Night Market"),x,650,w,index and r:canBarter(index) and function()
            commit(a,r:barter(index))
        end or nil)
        x=x+w+9
    end
    if counter>0 then
        w=crowded and 169 or 186
        local title=a:t("Contraproposta","Counteroffer").."  "..counter
        tool(s,"counter",title,x,650,w,index and r:canCounter(index) and function()
            commit(a,r:counter(index))
        end or nil)
        x=x+w+9
    end
    if crowded then leave=test and a:t("Voltar","Back") or a:t("Salvar e sair","Save and exit") end
    local hot=UI.hit("save",x,651,654-x,44,function() if test then a:back() else a:home() end end)
    label(leave,(x+654)/2,673,hot and c.gold or c.pale,"center",650-x)
    header(a)
    inventory(a)
end

-- Keep both tiers next to each other. Selecting an upgrade takes the same
-- inventory slot as its base, even when the practice loadout is full.
local function tokenCatalogue(a)
    local r=a.cardUI.run
    local n=0
    for _,id in ipairs(Cards.tokens) do
        local card=Cards[id]
        if card.level==1 then
            local x,y=134+150*(n%4),258+184*math.floor(n/4)
            local owned=r:tokenLevel(id)
            UI.box(x-71,y-84,142,164,c.panel,6)
            caption(name(a,id),x,y-58,owned>0 and c.gold or c.white,130,24)
            for level,token in ipairs({id,card.upgrade}) do
                local cx=x+(level==1 and -34 or 34)
                local active=owned==level
                local hot=face(a,token,"catalog",n*2+level,cx,y+4,58)
                local color=active and c.mint or hot and c.gold or c.muted
                if active then icon("tick",cx-11,y+57,2,color) end
                text(level==1 and "I" or "II",active and cx+11 or cx,y+56,26,color,"center")
            end
            n=n+1
        end
    end
    label(a:t("Escolha o nível I ou II.","Choose level I or II."),65,581,c.pale,nil,288,19)
end

local function cardCatalogue(a)
    local s=a.cardUI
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
end

local function catalogue(a)
    local s=a.cardUI
    local titles={a:t("Gambitos","Gambits"),a:t("Coringas","Jokers"),"Tokens"}
    for i,group in ipairs({"gambits","jokers","tokens"}) do
        button("tab_"..group,titles[i],60+(i-1)*201,106,193,43,function()
            s.category,s.page,s.selection=group,1,nil
        end,group==s.category and "gold" or nil)
    end
    local tokens=s.category=="tokens"
    if tokens then tokenCatalogue(a) else cardCatalogue(a) end
    button("back",a:t("Concluir","Done"),367,555,287,53,function() a:back() end,"gold","tick")
    UI.rect(62,633,594,2,"474269")
    local hint=tokens and a:t("O nível II substitui o I. Clique no token à direita para remover.",
        "Level II replaces I. Click a token on the right to remove it.")
        or a:t("Clique no inventário para remover. Arraste para reordenar.",
        "Click an owned card to remove it. Drag to reorder.")
    label(hint,359,665,c.muted,"center",599,16)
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
        elseif b.group~="tokens" then
            local price=s.run:sale(b.group,b.i)
            note=price==0 and a:t("Solte para descartar","Drop to discard") or a:t("Solte para vender","Drop to sell").."   $"..price
            local normal=s.run:normalSale(b.group,b.i)
            if price<normal then
                note=note..a:t("   /   Após a partida $","   /   After a match $")..normal
            end
        end
    elseif a.screen=="build" then
        local limit=buildLimit(s.run,b.id)
        note=limit and reason(a,limit) or a:t("Solte para adicionar","Drop to add")
    else
        local ok,why=s.run:canBuy(b.group,b.i)
        note=ok and a:t("Solte para comprar","Drop to buy").."   $"..s.run:offerPrice(b.group,b.i) or reason(a,why)
        if ok and fullPack(s.run,b.id) then note=a:t("Abrir com inventário cheio","Open with full inventory").."   $"..s.run:offerPrice(b.group,b.i) end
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
