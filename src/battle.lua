local UI = require("src.ui")
local Art = require("src.art")
local Stages = require("src.stages")
local themes = require("src.themes")
local audio = require("src.audio")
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

local function board(a)
    local r = a.run
    local palette = themes[a.prefs.theme]
    local last = r.moves[#r.moves] or ""
    local check = r.board:inCheck()
    local over=Battle.square(r,UI.mouseX,UI.mouseY)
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
            local piece = r.board:piece(square)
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
            if square==over and UI.active and r.board.turn==r.side then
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
    local active = side==r.board.turn
    local tint = active and c.gold or c.pale
    if not mine then
        button("pause","",62,9,44,41,function() a:pause() end,nil,"pause")
    end
    local x = mine and 76 or 130
    UI.box(x-11,y-11,22,22,c.edge,3)
    UI.box(x-9,y-9,18,18,side=="w" and "fff0c2" or "17102f",3)
    text(name or "Multiplayer",x+24,y-1,32,tint,nil,314)
    local secs=r.clocks[side]
    local fill = active and (secs<=20 and "ff7580" or c.gold) or c.panel
    UI.box(501,y-21,156,42,active and c.white or c.edge,5)
    UI.box(503,y-19,152,38,fill,4)
    icon("time",527,y,2,active and c.ink or c.muted)
    text(clock(secs),592,y-1,38,active and c.ink or c.pale,"center")
end

local function progress(a)
    local r=a.run
    UI.panel(704,22,530,104)
    icon("tower",742,61,4,c.gold)
    if r.mode=="test" then
        text(a:t("Modo teste","Practice"),782,58,41,c.white)
        text(Stages.names[r.game],1204,58,38,c.gold,"right")
        label(a:t("Partida livre","Free play"),782,96,c.muted)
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

local function history(a)
    local r=a.run
    local mine=r.board.turn==r.side
    local check=r.board:inCheck()
    local turn=mine and a:t("Sua vez","Your turn") or a:t("Vez do oponente","Opponent's turn")
    if check then turn=turn.."  /  "..a:t("Xeque","Check") end
    UI.panel(704,145,530,173)
    local col=check and c.pink or mine and c.mint or c.pale
    icon("cog",737,181,1.5,col)
    text(turn,759,178,35,col,nil,255)
    local state = a.engine.error and a:t("Motor offline","Engine offline") or "Stockfish  "..(a.engine.depth and "d"..a.engine.depth or "…")
    label(state,1205,180,a.engine.error and c.pink or c.muted,"right",161,16)
    UI.rect(728,208,482,2,"403964")
    if #r.san==0 then
        label(a:t("O histórico aparece após o primeiro lance.","Moves will appear here after the first turn."),969,260,c.muted,"center",470)
        return
    end
    local start=math.max(1,math.ceil(#r.san/2)-2-a.scroll)
    for j=0,2 do
        local pair=start+j
        local yy=232+j*30
        if r.san[pair*2-1] then
            label(pair..".",747,yy,c.muted)
            for i=0,1 do
                local index=pair*2-1+i
                if r.san[index] then
                    text(r.san[index],835+173*i,yy,28,index==#r.san and c.gold or c.pale)
                end
            end
        end
    end
    if #r.san>6 then
        local steps = math.ceil(#r.san/2)-3
        UI.rect(1202,227,4,68,c.edge)
        UI.rect(1201,227+math.floor((1-a.scroll/steps)*44),6,24,c.pale)
    end
end

local function emptySlots(a,y,gambits)
    UI.panel(704,y,530,169)
    local tint=gambits and c.gold or "f997a8"
    icon(gambits and "bolt" or "joker",738,y+30,2,tint)
    text(gambits and a:t("Gambitos","Gambits") or a:t("Coringas","Jokers"),762,y+28,33,c.white)
    label("0 / 5",1205,y+30,c.muted,"right")
    for i=0,4 do
        local x=733+i*97
        UI.box(x,y+56,83,94,"3f3b65",6)
        UI.box(x+2,y+58,79,90,"11112c",5)
        icon("cog",x+41,y+103,1,"4b466b")
        UI.rect(x+14,y+102,13,2,"383359")
        UI.rect(x+55,y+102,13,2,"383359")
    end
end

local function shop(a)
    local r=a.run
    UI.panel(53,49,605,620)
    icon("tower",109,110,5,c.gold)
    text(a:t("Loja da torre","Tower shop"),158,107,56,c.white)
    UI.gold(550,110,r.cash)
    UI.rect(84,166,542,2,"50446b")
    for i=0,1 do
        local x=146+i*222
        UI.box(x,200,196,198,"4b4063",10)
        UI.box(x+3,203,190,192,"110f2b",8)
        icon("cog",x+98,284,4,"49365a")
        label(a:t("Sem estoque","Out of stock"),x+98,355,c.muted,"center")
    end
    label(a:t("Ainda não há cartas ou pacotes disponíveis.","There are no cards or packs available yet."),355,440,c.pale,"center",535,18)
    UI.rect(84,478,542,2,"50446b")
    label(a:t("Próxima partida","Next match"),85,520,c.muted)
    text("Ante "..r.ante.."   /   "..Stages.names[r.game].."   /   "..(Stages.seconds[r.game]/60).." min",625,518,34,c.gold,"right")
    button("reroll","Reroll   $"..r:price(),85,561,186,56,nil,nil,"continue")
    button("next",a:t("Próximo jogo","Next game"),287,561,338,56,function() a:resumeGame() end,"gold","play")
    local hot=UI.hit("save",188,623,334,45,function() a:home() end)
    label(a:t("Salvar e voltar ao menu","Save and return to menu"),355,645,hot and c.gold or c.pale,"center")
    progress(a)
    UI.panel(704,145,530,173)
    text(a:t("Sua jornada","Your journey"),735,181,35,c.white)
    for i,s in ipairs(Stages.names) do
        local x=789+(i-1)*178
        local color=i==r.game and c.gold or i<r.game and c.mint or c.muted
        text(s,x,233,32,color,"center")
        label((Stages.seconds[i]/60).." min",x,271,color,"center")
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
    local _,y=UI.dialog(titles[r.phase] or titles[d.outcome],560,384)
    label("Ante "..d.ante.."   /   "..Stages.names[d.game].."   /   "..messages[d.reason],640,y+119,c.pale,"center",500,20)
    if r.mode~="test" then
        UI.lives(610,y+173,r.lives)
        local summary
        if done then summary=r.phase=="won" and a:t("12 vitórias na torre","12 victories in the tower") or a:t("Você ficou sem vidas.","You have no lives left.")
        elseif d.reward>0 then summary=a:t("Recompensa   +$","Reward   +$")..d.reward
        elseif d.outcome=="draw" then summary=a:t("Jogue de novo sem perder vida.","Replay without losing a life.")
        else summary=a:t("Tente de novo nesta etapa.","Try this stage again.") end
        text(summary,640,y+230,32,c.gold,"center",495)
    else
        text(a:t("Modo teste","Practice"),640,y+192,39,c.gold,"center")
        label(a:t("A campanha continua intacta.","Your run is unchanged."),640,y+236,c.muted,"center")
    end
    button("home",a:t("Menu","Menu"),401,y+286,157,56,function() a:home() end)
    local action=done and a:t("Novo jogo","New game") or r.phase=="shop" and a:t("Ir à loja","Visit shop") or a:t("Jogar de novo","Play again")
    button("next",action,578,y+286,302,56,function()
        if done then a:home() a:go("modes")
        elseif r.mode=="test" then a:testGame()
        elseif r.phase=="shop" then a:go("shop") audio.play("shop")
        else a:resumeGame() end
    end,"gold","play")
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
    elseif a.screen=="promote" then
        local _,y=UI.dialog(a:t("Promover peão","Promote pawn"),494,239)
        for i,p in ipairs({"q","r","b","n"}) do
            local x=434+(i-1)*105
            local hot=UI.hit(p,x,y+105,92,95,function() a:submit(a.promotion..p) end)
            UI.box(x,y+105,92,95,hot and c.gold or c.edge,6)
            Art.piece(a.run.side=="w" and p:upper() or p,x+46,y+151,91)
        end
    elseif a.screen=="result" then result(a) end
end

function Battle.draw(a)
    UI.sky(.8)
    if a.screen=="shop" then shop(a)
    else
        UI.active = a.screen=="battle"
        player(a,false)
        player(a,true)
        board(a)
        progress(a)
        history(a)
    end
    emptySlots(a,339,true)
    emptySlots(a,529,false)
    UI.active=true
    overlay(a)
end

return Battle
