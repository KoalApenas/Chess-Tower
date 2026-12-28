local UI = require("src.ui")
local Art = require("src.art")
local Stages = require("src.stages")
local themes = require("src.themes")
local audio = require("src.audio")
local Effects = require("src.effects")
local Cards = require("src.cards")
local CardUI = require("src.card_ui")
local T = require("src.tactics")
local G = require("src.gambits")
local Legends = require("src.legend_actions")
local Battle = {}
local button, label, text, icon = UI.button, UI.label, UI.text, Art.icon
local c = UI.c
local bx,by,cell = 72,72,72

function Battle.square(r,x,y)
    local col,row=math.floor((x-bx)/cell),math.floor((y-by)/cell)
    if col<0 or col>7 or row<0 or row>7 then return end
    if r.side=="b" then col,row=7-col,7-row end
    return string.char(97+col)..(8-row)
end

local function center(r,square)
    local col,row=square:byte(1)-97,8-tonumber(square:sub(2))
    if r.side=="b" then col,row=7-col,7-row end
    return bx+(col+.5)*cell,by+(row+.5)*cell
end

local function marks(x,y,size,color,span)
    for _,dx in ipairs({0,1}) do
        for _,dy in ipairs({0,1}) do
            UI.rect(x+dx*(size-span),y+dy*(size-4),span,4,color)
            UI.rect(x+dx*(size-4),y+dy*(size-span),4,span,color)
        end
    end
end

local function evaluation(a)
    local r=a.run
    if not r:has("monitor") then return end
    local cp=(a.engine.score or 0)*(r.side==r.board.turn and 1 or -1)
    local fraction=1/(1+math.exp(-cp/310))
    local split=by+math.floor(576*(1-fraction))
    local white,black="fff4db","161127"
    local mine,enemy=r.side=="w" and white or black,r.side=="w" and black or white
    UI.box(669,68,24,584,c.edge,4)
    UI.rect(672,72,18,576,enemy)
    UI.rect(672,split,18,648-split,mine)
    UI.rect(668,math.max(72,math.min(split-2,644)),26,4,c.gold)
    local value=math.abs(cp)>90000 and "M" or string.format("%.1f",math.abs(cp)/100)
    text(a.engine.score and value or "–",681,cp>=0 and 665 or 55,21,c.pale,"center",38)
end

local function pieceState(a,square,x,y,hovered,quakeRisk)
    local m=a.run.effects.marks[square]
    if not m then return end
    local names={}
    local function tag(pt,en)
        if hovered then names[#names+1]=a:t(pt,en) end
    end
    if quakeRisk then
        tag("Outro Terremoto aqui pode derrubar a peça","Another quake here could destroy this piece")
    end
    if m.ultimatum then
        marks(x+5,y+5,62,c.pink,18)
        UI.box(x+4,y+25,19,22,c.ink,3)
        text("!",x+13,y+35,24,c.pink,"center")
        tag("Ultimato · mova ou sofra 3 de dano","Ultimatum · move or take 3 damage")
    end
    if m.gold then marks(x+2,y+2,68,c.gold,22) tag("Dourada","Golden") end
    if m.frozen then
        UI.rect(x+2,y+2,68,68,"61e5ff",.45)
        marks(x+2,y+2,68,"8afaff",25)
        tag("Congelada","Frozen")
    end
    if m.intangible then marks(x+2,y+2,68,"e3aaff",19) tag("Intangível","Intangible") end
    if m.shield then marks(x+4,y+4,64,c.mint,14) tag("Escudo","Shield") end
    if m.noDouble then tag("Sem avanço duplo","No double step") end
    if m.smoke then tag("Fumaça","Smoke") end
    if m.trojanUntil then tag("Cavalo de Troia","Trojan Horse") end
    if m.baitUntil then tag("Isca","Bait") end
    if m.maneuver then tag(Cards[m.maneuver].name,Cards[m.maneuver].en) end
    if m.passport or m.maneuver or m.pawnLeap or m.yin or m.yang or m.mistress then
        icon("bolt",x+59,y+16,1.5,"ffda65")
        tag("Movimento especial","Special move")
    end
    if m.smoke or m.noDouble or m.trojanUntil or m.baitUntil then
        UI.box(x+3,y+4,19,20,c.ink,3)
        text("!",x+12,y+13,22,c.amber,"center")
    end
    if m.vaccine or m.immunity then
        UI.box(x+4,y+4,14,14,c.ink,2)
        icon("tick",x+11,y+11,1,c.mint)
        if m.vaccine then tag("Vacina","Vaccine") end
        if m.immunity then tag("Imune a veneno","Poison immunity") end
    end
    if m.zombie then tag("Zumbi","Zombie") end
    if m.hp<3 or m.virus or m.zombie then
        local col=m.virus and "ff6382" or m.zombie and c.mint or c.amber
        UI.box(x+16,y+59,40,11,c.ink,2)
        for k=1,3 do UI.rect(x+9+k*10,y+62,8,5,k<=m.hp and col or c.edge) end
        if m.virus and not m.pending then
            if m.shield then tag("Vírus · escudo absorve o próximo dano","Virus · shield absorbs next hit")
            else tag("Vírus · −1 no fim do turno","Virus · −1 at turn end") end
        end
        if m.hp<3 then tag("Vida "..m.hp.."/3","HP "..m.hp.."/3") end
    end
    if m.poison then
        UI.box(x+49,y+3,20,22,c.ink,4)
        text(m.poison,x+59,y+14,23,"bbfa6d","center")
        tag("Veneno · cai em "..m.poison.." turno(s)","Poison · falls in "..m.poison.." turn(s)")
    end
    if m.value then
        UI.box(x+2,y+38,26,20,c.ink,3)
        text("$"..m.value,x+15,y+48,21,c.gold,"center",24)
    end
    if m.pending then
        marks(x+2,y+2,68,"ff6393",18)
        UI.box(x+49,y+43,21,22,c.ink,3)
        text("Z",x+59,y+54,24,"ff8bb2","center")
        if hovered then
            local soon=m.pending-a.run.effects.turn<=2
            return {square=square.."   /   "..a:t("Conversão pendente","Conversion pending"),
                first=soon and a:t("1 de vida · Pode mudar de lado na próxima vez do dono.",
                    "1 HP · May switch sides on its owner's next turn.")
                    or a:t("1 de vida · O dono ainda terá um turno para reagir.",
                    "1 HP · The owner still has a turn to respond."),
                second=a:t("Dose ou Vacina curam. Remendo adia.","Dose or Vaccine cures it. Patch delays it.")}
        end
    elseif quakeRisk then
        -- Keep the HP bar, poison counters and corner status icons readable.
        UI.box(x+52,y+46,18,21,c.ink,3)
        text("!",x+61,y+56,23,"ff8568","center")
    end
    if hovered and (#names>0 or m.value) then
        local v=Effects.value(a.run,square)
        if quakeRisk then
            return {square=square.."   /   "..a:t("Risco de dano","Damage risk"),
                first=names[1],second=table.concat(names,"   ·   ",2)}
        end
        return {square=square..(v>0 and "   /   $"..v or ""),
            first=table.concat(names,"   ·   ",1,math.min(#names,3)),
            second=#names>3 and table.concat(names,"   ·   ",4) or nil}
    end
end

local colors={ally="42edc0",enemy="ff526d",watch="ffdc46",pin="df80ff"}
local function candidate(a,id,square,index)
    local key=id=="G30" and a.aimChoice or id
    local cache=a.aimCache
    if not cache or cache.id~=key or cache.index~=index then
        cache={id=key,index=index}
        a.aimCache=cache
    end
    if cache[square]==nil then
        local first,choice=a:aimParams(id,square)
        cache[square]=not not (Effects.canTarget(a.run,id,first,choice,index)
            and (not G.motion[key] or G.canArm(a.run,key,square,Effects.rules)))
    end
    return cache[square]
end

-- Preview only the source squares. Position, clocks and marks stay live.
local rotations={{key="l",x=735},{key="r",x=977}}
local function rotationPreview(a)
    for _,item in ipairs(rotations) do
        local hover=not UI.keys and UI.contains(item.x,256,226,43)
        if UI.keys and a.buttons[a.focus] then hover=a.buttons[a.focus].id=="rotate_"..item.key end
        if hover and a.aimCache[item.key] then
            local map={}
            for _,step in ipairs(a.aimCache[item.key]) do map[step.from]=false end
            for _,step in ipairs(a.aimCache[item.key]) do map[step.to]=step.from end
            return map
        end
    end
end

local function legendarySquare(a,square,x,y,hover)
    local e=a.run.effects
    local portal=e.wormhole
    local status
    if portal and (portal.a==square or portal.b==square) then
        local other=portal.a==square and portal.b or portal.a
        marks(x+5,y+5,62,"7040c9",20)
        marks(x+7,y+7,58,"debfff",17)
        UI.box(x+44,y+46,25,22,c.ink,3)
        text(portal.left,x+56,y+56,23,"debfff","center")
        if hover then
            status={square="Portal   "..square.."  /  "..other,
                first=a:t("Turnos restantes   ","Turns left   ")..portal.left,
                second=a:t("Mova até a saída. Ambos os lados podem usar.","Move to the exit. Both sides can use it.")}
        end
    end
    if not (e.players.w.phoenix or e.players.b.phoenix) then return status end
    for _,side in ipairs({"w","b"}) do
        local f=e.players[side].phoenix
        if f and f.square==square then
            marks(x+1,y+1,70,c.amber,21)
            UI.box(x+2,y+46,23,22,c.ink,3)
            text(a:t("F","P"),x+13,y+56,22,c.amber,"center")
            if hover then
                status={square=a:t("Fênix","Phoenix").."   /   "..square,
                    first=side=="w" and a:t("Dama branca","White queen") or a:t("Dama preta","Black queen"),
                    second=a:t("Turnos até a tentativa   ","Turns until rebirth attempt   ")..(f.turn-e.turn)}
            end
        end
    end
    return status
end

local function board(a,hint)
    local r = a.run
    local e=r.effects
    local me=e.players[r.side]
    local forecast=me.forecast and me.forecast.turn==e.turn and me.forecast
    a.tactical=a.tactical or T.inspect(r)
    local palette = themes[a.prefs.theme]
    local last = r.moves[#r.moves] or ""
    local check = r.board:inCheck(Effects.rules(r))
    local quakeRisk=require("src.danger").scan(r)
    local mine=Effects.controller(r)==r.side
    local aim=a.aim and r.gambits[a.aim]
    local aimIndex=a.aim
    local grab=a.cardUI and a.cardUI.grab
    if grab and a:canGambit() and Cards[grab.id].kind=="gambit" then
        local slot=a.cardUI.slots[grab.key]
        aim,aimIndex=grab.id,slot and slot.i or tonumber(grab.key:match("(%d+)$"))
    end
    if not Effects.targets[aim] then aim=nil end
    local status
    evaluation(a)
    local over=Battle.square(r,UI.mouseX,UI.mouseY)
    local area=Effects.targets[aim]=="area" and over and Effects.canTarget(r,aim,over,nil,aimIndex)
    local centerAim,preview
    if aim=="compass" then
        if a.aimFirst and a.aim and r.gambits[a.aim]==aim then
            centerAim=a.aimFirst
            candidate(a,aim,centerAim,aimIndex)
            for _,item in ipairs(rotations) do
                if a.aimCache[item.key]==nil then
                    a.aimCache[item.key]=Legends.rotation(r,centerAim,item.key,Effects.rules) or false
                end
            end
            preview=rotationPreview(a)
        elseif over and candidate(a,aim,over,aimIndex) then
            centerAim=over
        end
    end
    local drag = a.drag and (math.abs(a.drag.x-UI.mouseX)+math.abs(a.drag.y-UI.mouseY))>6
    UI.panel(bx-10,by-10,596,596,"241938","a57160")
    marks(bx-10,by-10,596,c.gold,20)
    for j=0,7 do
        local left = Battle.square(r,bx,by+j*cell)
        local bottom = Battle.square(r,bx+j*cell,by+575)
        text(left:sub(2),bx-29,by+(j+.5)*cell,25,c.pale,"center")
        for i=0,7 do
            local x,y = bx+i*cell,by+j*cell
            local square = Battle.square(r,x,y)
            local source=square
            if preview and preview[square]~=nil then source=preview[square] end
            local piece = source and r.board:piece(source)
            local dark=(i+j)%2==1
            UI.rect(x,y,cell,cell,palette[dark and 2 or 1])
            if last:sub(1,2)==square or last:sub(3,4)==square then UI.rect(x,y,cell,cell,"ffcc46",.57) end
            if check and piece==(r.board.turn=="w" and "K" or "k") then
                UI.rect(x,y,cell,cell,"ee5263",.85)
            end
            if square==a.selected then
                UI.rect(x,y,cell,cell,"f9c251",.96)
                marks(x,y,cell,"fff5c9",16)
            end
            if hint and (hint:sub(1,2)==square or hint:sub(3,4)==square) then
                UI.rect(x,y,cell,cell,c.mint,.58)
                marks(x,y,cell,"1e9d7d",18)
            end
            local lock=e.curfew and e.curfew[square:sub(1,1)]
            if lock and lock>=e.turn then UI.rect(x+3,y,6,cell,c.pink,.82) end
            if me.tolls and me.tolls[square] then
                UI.box(x+44,y+44,25,24,c.ink,4)
                icon("time",x+56,y+56,1.5,c.gold)
            end
            if aim and candidate(a,aim,square,aimIndex) and not preview then
                marks(x,y,cell,over==square and c.white or "30c594",14)
                if over==square then UI.hot="target" end
            end
            if area and Effects.inArea(over,square) and (not piece
                or Effects.areaHit(r,aim,over,square,aimIndex)) then
                UI.rect(x,y,cell,cell,aim=="pandemic" and c.mint or c.pink,.55)
            end
            if centerAim and Effects.inArea(centerAim,square) then
                UI.rect(x,y,cell,cell,c.gold,.52)
            end
            if square==a.aimFirst or square==a.aimSecond then
                UI.rect(x,y,cell,cell,c.amber,.65)
                marks(x,y,cell,c.white,21)
            end
            if square==over and UI.active and mine then
                UI.rect(x,y,cell,cell,"fff5d7",.18)
                if piece or a.targets[square] then UI.hot="board" end
            end
            if a.targets[square] and a.prefs.hints then
                if piece then marks(x,y,cell,"e34d53",22)
                else
                    UI.box(x+25,y+25,22,22,"2c2143",6,.48)
                    UI.box(x+30,y+30,12,12,"e9ffce",3,.88)
                end
            end
            if piece and not (drag and square==a.selected) and not (a.motion and a.motion.to==square) then
                Art.piece(piece,x+36,y+36,cell)
                status=pieceState(a,source,x,y,square==over and UI.active,quakeRisk and quakeRisk[source]) or status
            end
            status=legendarySquare(a,square,x,y,square==over and UI.active) or status
            if aim=="council" and square==a.aimSecond then
                Art.piece(r.board.turn=="w" and "B" or "b",x+36,y+36,cell-12)
            end
            local kind=a.tactical[square]
            if kind then
                marks(x+3,y+3,66,c.ink,18)
                marks(x+4,y+4,64,colors[kind],16)
            end
            if forecast and forecast.escapes[square] then marks(x+6,y+6,60,"63f7ff",25) end
            if a.unsafe and a.unsafe[square] then
                UI.box(x+23,y+23,26,26,c.ink,6)
                text("X",x+36,y+35,27,c.pink,"center")
            end
        end
        text(bottom:sub(1,1),bx+(j+.5)*cell,by+593,19,c.pale,"center")
    end
    if a.motion then
        local f=1-(1-math.min(1,(a.elapsed-a.motion.started)/.16))^3
        local x,y=center(r,a.motion.from)
        local x2,y2=center(r,a.motion.to)
        Art.piece(r.board:piece(a.motion.to),x+(x2-x)*f,y+(y2-y)*f,cell)
    end
    if drag and a.selected then Art.piece(r.board:piece(a.selected),UI.mouseX,UI.mouseY-5,81) end
    return status
end

local function clock(seconds)
    local s=math.max(0,math.ceil(seconds))
    return string.format("%02d:%02d",math.floor(s/60),s%60)
end

local function player(a,mine)
    local r = a.run
    local y = mine and 697 or 31
    local side = mine and r.side or (r.side=="w" and "b" or "w")
    local name = mine and a.prefs.name or a.opponent
    if not mine and r.mode~="online" then
        local level=r:rating()
        name="Stockfish  "..(level=="max" and a:t("Máximo","Maximum") or level)
    end
    local active = side==Effects.controller(r)
    local tint = active and c.gold or c.pale
    if not mine then
        button("pause","",62,9,44,41,function() a:pause() end,nil,"pause")
    end
    local x = mine and 76 or 130
    UI.box(x-11,y-11,22,22,c.edge,3)
    UI.box(x-9,y-9,18,18,side=="w" and "fff0c2" or "17102f",3)
    local pass=mine and r.board.again and Effects.controller(r)==side
    text(name or "Multiplayer",x+24,y-1,32,tint,nil,pass and 198 or 314)
    if pass then
        button("pass",a:t("Passar","Pass"),310,y-22,170,41,function() a:submit("pass") end,"gold")
    end
    local secs=r.clocks[side]
    local infinite=r.effects.infinite[side]
    local fill = active and (not infinite and secs<=20 and "ff7580" or c.gold) or c.panel
    UI.box(501,y-21,156,42,active and c.white or c.edge,5)
    UI.box(503,y-19,152,38,fill,4)
    icon("time",527,y,2,active and c.ink or c.muted)
    text(infinite and "INF" or clock(secs),592,y-1,38,active and c.ink or c.pale,"center")
end

local function progress(a)
    local r=a.run
    UI.panel(704,22,530,104)
    icon("tower",742,61,4,c.gold)
    if r.mode=="test" then
        text(a:t("Modo teste","Practice"),782,58,41,c.white)
        text(Stages.names[r.game],1204,58,38,c.gold,"right")
        UI.gold(794,94,r.cash)
        label((Stages.seconds[r.game]/60).." min",1204,96,c.pale,"right")
    else
        text("Ante "..r.ante.." / 4",782,55,37,c.white)
        label(Stages.names[r.game].."   "..r.game.."/3",784,91,c.muted)
        UI.lives(1010,51,r.lives)
        UI.gold(1136,51,r.cash)
        for i=1,12 do
            local n = (r.ante-1)*3+r.game
            UI.box(988+(i-1)*17+math.floor((i-1)/3)*7,85,14,13,i==n and c.gold or i<n and c.mint or "423c65",2)
        end
    end
end

-- Number full moves, grouping both halves of an optional double move.
local function rows(r)
    local out={}
    local prev
    for i,san in ipairs(r.san) do
        local side=(r.effects.sides or {})[i] or (i%2==1 and "w" or "b")
        if not prev or (prev=="b" and side=="w") then out[#out+1]={} end
        local row=out[#out]
        row[side]=row[side] and row[side].." → "..san or san
        prev=side
    end
    return out,prev
end

local function aimHelp(a,card)
    local first,second=a.aimFirst,a.aimSecond
    local message=a:t("Escolha o alvo no tabuleiro. Esc cancela.","Pick a target on the board. Esc cancels.")
    local title=a:t(card.name,card.en)
    if first then title=title.."   /   "..first..(second and "  +  "..second or "") end
    if card.id=="compass" then
        if first and a.aimCache and a.aimCache.id=="compass" then
            text(title,969,230,29,c.gold,"center",458)
            for _,item in ipairs(rotations) do
                local name=item.key=="l" and a:t("Anti-horário","Counterclockwise") or a:t("Horário","Clockwise")
                button("rotate_"..item.key,name,item.x,256,226,43,a.aimCache[item.key] and function()
                    if a.aimFirst==first and a.run.gambits[a.aim]=="compass" then
                        a:useGambit(a.aim,first,item.key)
                    end
                end or nil)
            end
            return
        end
        message=a:t("Escolha o centro da área de 3 × 3.","Choose the center of the 3 × 3 area.")
    elseif card.id=="council" then
        message=second and a:t("Escolha a casa do cavalo.","Pick the knight's square.")
            or first and a:t("Escolha a casa do bispo.","Pick the bishop's square.")
            or a:t("Escolha a dama que dará lugar à torre.","Pick the queen to replace with a rook.")
    elseif card.id=="ultimatum" then
        message=first and a:t("Escolha a segunda peça rival.","Pick a second enemy piece.")
            or a:t("Marque duas peças rivais que possam jogar.","Mark two enemy pieces with legal moves.")
    elseif card.id=="wormhole" then
        message=first and a:t("Escolha uma casa vazia na metade oposta.","Choose an empty square on the opposite half.")
            or a:t("Escolha uma casa vazia para o primeiro portal.","Choose an empty square for the first portal.")
    end
    text(title,969,235,30,c.gold,"center",458)
    label(message,969,272,c.pale,"center",455)
end

local function history(a,hint,status)
    local r=a.run
    local e=r.effects
    local mine=Effects.controller(r)==r.side
    local check=r.board:inCheck(Effects.rules(r))
    local turn=mine and a:t("Sua vez","Your turn") or a:t("Vez do oponente","Opponent's turn")
    if e.controller then
        turn=mine and a:t("Controle o rival","Control opponent") or a:t("Sob controle","Under control")
    elseif r.board.again then
        turn=mine and a:t("Lance extra","Bonus move") or a:t("Extra do rival","Opponent's bonus")
    elseif e.takeover then
        turn=a:t("Controle armado","Control ready")
    end
    if check then turn=turn.."  /  "..a:t("Xeque","Check") end
    UI.panel(704,145,530,173)
    local col=check and c.pink or mine and c.mint or c.pale
    icon("cog",737,181,1.5,col)
    text(turn,759,178,35,col,nil,276)
    local state = a.engine.error and a:t("Motor offline","Engine offline") or "Stockfish  "..(a.engine.depth and "d"..a.engine.depth or "…")
    label(state,1205,180,a.engine.error and c.pink or c.muted,"right",161,16)
    UI.rect(728,208,482,2,"403964")
    local card=a.aim and Cards[a.aimChoice or r.gambits[a.aim]]
    if card then return aimHelp(a,card) end
    local me=e.players[r.side]
    if me.preview==e.turn then
        local f=me.forecast
        if f and f.turn==e.turn then
            text(a:t("Fugas após ","Escapes after ")..f.move.."   "..(#f.list==0 and "0" or table.concat(f.list," ")),969,237,30,"63f7ff","center",460)
            label(a:t("Agora faça seu lance real.","Now play your actual move."),969,275,c.pale,"center",458)
        else
            text(a:t("Casa de Fuga","Escape Square"),969,237,30,c.gold,"center")
            label(a:t("Simule um lance. Você ainda vai jogar.","Preview a move. You keep the turn."),969,275,c.pale,"center",458)
        end
        return
    end
    if mine and not a.selected then
        for sq,m in pairs(e.marks) do
            local id=m.maneuver
            if id=="G31" or id=="G32" or id=="G34" then
                local action=id=="G31" and a:t("Mova o rei até a torre.","Move the king onto the rook.")
                    or id=="G32" and a:t("Avance um peão vizinho da mesma fileira.","Push a neighboring pawn on the same rank.")
                    or a:t("Mova a torre sobre o peão. Sem dar xeque.","Move the rook onto your pawn. No check.")
                text(a:t(Cards[id].name,Cards[id].en).."   /   "..sq,969,237,30,c.gold,"center")
                label(action,969,275,c.pale,"center",460)
                return
            end
        end
    end
    if a.unsafe or me.xray==e.turn or next(a.tactical or {}) then
        local y=234
        local function legend(s,color)
            label(s,969,y,color,"center",460)
            y=y+28
        end
        if a.unsafe then legend(a:t("X   Pode sofrer captura na resposta","X   Can be captured in reply"),c.pink) end
        if me.xray==e.turn then legend(a:t("Roxo   Peça cravada ao rei","Purple   Pinned to the king"),colors.pin) end
        for _,untilTurn in pairs(me.watch or {}) do
            if untilTurn>=e.turn then
                legend(a:t("Sentinela   Verde aliado  /  Vermelho rival","Sentry   Green ally  /  Red rival"),c.gold)
                break
            end
        end
        return
    end
    if e.hint and mine then
        text(a:t("Sugestão","Suggestion").."   "..(hint or "..."),969,240,34,c.gold,"center")
        label(a:t("Válida somente neste lance","Valid for this move only"),969,277,c.pale,"center")
        return
    end
    if status then
        text(status.square,969,232,30,c.gold,"center")
        label(status.first,969,261,c.pale,"center",453)
        if status.second then label(status.second,969,288,c.pale,"center",453) end
        return
    end
    if #r.san==0 then
        label(a:t("O histórico aparece após o primeiro lance.","Moves will appear here after the first turn."),969,260,c.muted,"center",470)
        return
    end
    local pairs,last=rows(r)
    local steps=math.max(0,#pairs-3)
    a.scroll=math.min(steps,a.scroll)
    local start=math.max(1,#pairs-2-a.scroll)
    for j=0,2 do
        local pair=start+j
        local yy=232+j*30
        if pairs[pair] then
            label(pair..".",747,yy,c.muted)
            for i,side in ipairs({"w","b"}) do
                local san=pairs[pair][side]
                if san then
                    local arrow=san:find("→",1,true)~=nil
                    text(san,815+185*(i-1),yy,arrow and 19 or 28,
                        pair==#pairs and last==side and c.gold or c.pale,nil,178,arrow)
                end
            end
        end
    end
    if steps>0 then
        UI.rect(1202,227,4,68,c.edge)
        UI.rect(1201,227+math.floor((1-a.scroll/steps)*44),6,24,c.pale)
    end
end

local function pause(a)
    local online=a.run.mode=="online"
    local training=a.run.mode=="test"
    local _,y=UI.dialog(online and "Multiplayer" or a:t("Pausa","Paused"),482,388)
    if online then
        label(a:t("O relógio continua em rede.","The online clock keeps running."),640,y+120,c.pink,"center")
    else
        label(a:t("O relógio está parado.","The clock is paused."),640,y+120,c.muted,"center")
    end
    button("resume",a:t("Continuar","Resume"),456,y+162,368,54,function() a:unpause() end,"gold","play")
    if not online then
        button("save",training and a:t("Encerrar teste","End practice") or a:t("Salvar e sair","Save and exit"),456,y+232,368,49,function() a:home() end)
    end
    button("resign",a:t("Desistir","Resign"),456,y+(online and 240 or 298),368,49,function() a:go("resign") end)
end

local function result(a)
    local d,r=a.result,a.run
    local messages={
        mate=a:t("Xeque-mate","Checkmate"),stalemate=a:t("Rei afogado","Stalemate"),
        material=a:t("Material insuficiente","Insufficient material"),
        repetition=a:t("Repetição tripla","Threefold repetition"),
        fifty=a:t("Regra dos 50 lances","Fifty-move rule"),
        time=a:t("Tempo esgotado","Time expired"),resign=a:t("Desistência","Resignation"),
        disconnect=a:t("Desconexão","Disconnect"),
    }
    local done=r.phase=="won" or r.phase=="lost"
    local titles={won=a:t("Torre conquistada!","Tower conquered!"),lost=a:t("Fim da campanha","Run over"),
        win=a:t("Vitória","Victory"),loss=a:t("Derrota","Defeat"),draw=a:t("Empate","Draw")}
    local thinking=r.thinking
    local extra=thinking and 43 or 0
    local _,y=UI.dialog(titles[r.phase] or titles[d.outcome],560,384+extra)
    local timeDraw=d.reason=="time" and d.outcome=="draw"
    if timeDraw then
        messages.time=r.clocks.w==0 and a:t("Tempo das brancas esgotado","White ran out of time")
            or a:t("Tempo das pretas esgotado","Black ran out of time")
    end
    label("Ante "..d.ante.."   /   "..Stages.names[d.game].."   /   "..messages[d.reason],640,y+(timeDraw and 103 or 119),c.pale,"center",500,20)
    if timeDraw then
        local why=r.clocks.w==0 and a:t("As pretas não tinham material para dar mate.","Black lacked the material to checkmate.")
            or a:t("As brancas não tinham material para dar mate.","White lacked the material to checkmate.")
        label(why,640,y+132,c.mint,"center",500,17)
    end
    if r.mode~="test" then
        UI.lives(610,y+173,r.lives)
        local p=d.pay
        local summary=a:t("Partida","Match").." $"..p.base.."   /   "..a:t("Bônus","Bonus").." $"..p.bonus
            .."   /   "..a:t("Juros","Interest").." $"..p.interest
        if p.sadist>0 then summary=summary.."   /   "..a:t("Sádico","Sadist").." $"..p.sadist end
        label(summary,640,y+211,c.pale,"center",495)
        text("+$"..d.reward.."     "..a:t("Saldo","Balance").."  $"..r.cash,640,y+248,34,c.gold,"center",495)
    else
        label(a:t("Continue o treino com seu inventário.","Keep practicing with your inventory."),640,y+169,c.pale,"center",490)
        button("practiceReturn",a:t("Loja de teste  ·  $50","Practice shop  ·  $50"),452,y+196,376,56,function()
            r.cash,r.phase=50,"shop"
            r:visit()
            a:go("shop")
            audio.play("shop")
        end)
    end
    if thinking then
        local function spent(t) return t==0 and "–" or ("%.1f s"):format(t) end
        label(a:t("Seu tempo","Your time").."    1–10   "..spent(thinking[1])
            .."    /    11–30   "..spent(thinking[2]).."    /    31+   "..spent(thinking[3]),
            640,y+292,c.mint,"center",505,17)
    end
    y=y+extra
    button("home",a:t("Menu","Menu"),401,y+286,157,56,function() a:home() end)
    local action=done and a:t("Novo jogo","New game") or r.phase=="shop" and a:t("Ir à loja","Visit shop") or a:t("Jogar de novo","Play again")
    button("next",action,578,y+286,302,56,function()
        if done then a:home() a:go("modes")
        elseif r.mode=="test" then a:testGame()
        elseif r.phase=="shop" then a:go("shop") audio.play("shop")
        else a:resumeGame() end
    end,"gold","play")
end

local function book(a)
    local choice,r=a.choice,a.run
    local _,y=UI.dialog(a:t(Cards.grimoire.name,Cards.grimoire.en),1080,650)
    local side=r.side
    local time=r.effects.infinite[side] and "INF" or clock(r.clocks[side])
    icon("time",1011,y+40,2,c.gold)
    text(time,1080,y+38,35,r.clocks[side]<=20 and c.pink or c.pale,"center",96)
    if choice.first then
        local card=Cards[choice.first.id]
        button("bookReturn",a:t("Trocar comum","Change common"),141,y+94,322,42,function() a:bookTab(1) end,nil,"back")
        text(a:t(card.name,card.en)..a:t("   +   Escolha uma incomum","   +   Pick an uncommon"),
            804,y+114,29,c.mint,"center",658)
    else
        button("bookRare",a:t("Uma rara","One rare"),142,y+94,488,42,
            function() a:bookTab(3) end,choice.tier==3 and "gold" or nil)
        local labelPair=choice.pair and a:t("Uma comum + uma incomum","One common + one uncommon")
            or a:t("Sem espaço para duas cartas","No room for two cards")
        button("bookPair",labelPair,650,y+94,488,42,
            choice.pair and function() a:bookTab(1) end or nil,choice.tier==1 and "gold" or nil)
    end
    local first=(choice.page-1)*choice.pageSize
    local viewed=choice.entries[first+1]
    for i=1,choice.pageSize do
        local entry=choice.entries[first+i]
        if not entry then break end
        local card=Cards[entry.id]
        local x=141+338*((i-1)%3)
        local top=y+160+51*math.floor((i-1)/3)
        if button("choice"..(first+i),a:t(card.name,card.en),x,top,322,42,
            function() a:pickGambit(entry) end) then viewed=entry end
    end
    UI.rect(142,y+469,994,2,"403964")
    if viewed then
        local card=Cards[viewed.id]
        text(a:t(card.name,card.en),640,y+493,27,c.gold,"center",932)
        local lines,line={},""
        for word in a:t(card.desc,card.descEn):gmatch("%S+") do
            local nextLine=line=="" and word or line.." "..word
            if UI.measure(nextLine,18,nil,true)>949 then
                lines[#lines+1],line=line,word
            else line=nextLine end
        end
        lines[#lines+1]=line
        for i,s in ipairs(lines) do label(s,640,y+531+(i-(#lines+1)/2)*23,c.pale,"center",954,18) end
    end
    local pages=math.ceil(#choice.entries/choice.pageSize)
    if pages>1 then
        button("bookPrev","",141,y+575,73,45,choice.page>1 and function() a:bookPage(-1) end or nil,nil,"back")
        text(choice.page.."  /  "..pages,275,y+595,29,c.white,"center")
        button("bookNext","",335,y+575,73,45,choice.page<pages and function() a:bookPage(1) end or nil,nil,"next")
    end
    label(a:t("As cartas expiram no fim deste turno.","Cards expire at the end of this turn."),642,y+596,c.muted,"center",434)
    button("back",a:t("Cancelar","Cancel"),880,y+575,259,45,function() a:back() end)
end

local function overlay(a)
    if a.screen=="pause" then pause(a)
    elseif a.screen=="resign" then
        local _,y=UI.dialog(a:t("Desistir da partida?","Resign match?"),508,254)
        label(a.run.mode=="test" and a:t("O teste será encerrado.","Practice will end.") or a:t("Você perderá uma vida.","You will lose a life."),640,y+120,c.pale,"center")
        button("back",a:t("Voltar","Back"),422,y+168,204,50,function() a:back() end)
        button("confirm",a:t("Desistir","Resign"),650,y+168,204,50,function() a:resign() end,"red")
    elseif a.screen=="engineError" then
        local _,y=UI.dialog(a:t("Motor indisponível","Engine unavailable"),648,293)
        label(a.engine.error or "Stockfish",640,y+122,c.pink,"center",584)
        label(a:t("Verifique tools/stockfish/stockfish.exe","Check tools/stockfish/stockfish.exe"),640,y+168,c.pale,"center")
        button("home","Menu",361,y+210,239,51,function() a:home() end)
        button("retry",a:t("Tentar de novo","Retry"),620,y+210,292,51,function() a:unpause() end,"gold")
    elseif a.screen=="chooseCard" then
        local choice=a.choice
        if choice.book then return book(a) end
        local id=a.run.gambits[choice.index]
        local title=Cards[id]
        local _,y=UI.dialog(a:t(title.name,title.en),820,264+#choice.options*53)
        local action=choice.slot and a:t("Receber","Receive") or id=="G30" and a:t("Repetir","Replay")
            or id=="G19" and a:t("Descartar","Discard") or a:t("Trocar","Exchange")
        local selected=choice.options[1]
        for i,option in ipairs(choice.options) do
            local card=Cards[option.id]
            local name=action.."   /   "..a:t(card.name,card.en)
            if button("choice"..i,name,292,y+40+53*i,696,42,function() a:pickGambit(option) end) then selected=option end
        end
        local card=Cards[selected.id]
        local bottom=y+53*#choice.options
        label(a:t(card.desc,card.descEn),640,bottom+124,c.pale,"center",755,18)
        button("back",a:t("Cancelar","Cancel"),490,bottom+172,300,49,function() a:back() end)
    elseif a.screen=="promote" then
        local _,y=UI.dialog(a:t("Promover peão","Promote pawn"),494,a.allowPawn and 310 or 239)
        for i,p in ipairs({"q","r","b","n"}) do
            local x=434+(i-1)*105
            local hot=UI.hit(p,x,y+105,92,95,function() a:choosePromotion(p) end)
            UI.box(x,y+105,92,95,hot and c.gold or c.edge,6)
            Art.piece(a.run.board.turn=="w" and p:upper() or p,x+46,y+151,91)
        end
        if a.allowPawn then
            button("pawn",a:t("Manter peão","Keep pawn"),434,y+224,407,48,function() a:choosePromotion("") end)
        end
    elseif a.screen=="result" then result(a) end
end

function Battle.draw(a)
    UI.sky(.8)
    if a.screen=="shop" then CardUI.shop(a)
    else
        UI.active = a.screen=="battle"
        player(a,false)
        player(a,true)
        local hint
        if a.run.board.turn==a.run.side and a.run.effects.hint then
            if a.run.effects.hint=="bad" then hint=a.engine.badHint
            else hint=a.engine.hint end
        end
        local status=board(a,hint)
        progress(a)
        history(a,hint,status)
        CardUI.battle(a)
    end
    UI.active=true
    overlay(a)
end

return Battle
