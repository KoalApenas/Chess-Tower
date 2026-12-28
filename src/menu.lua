local UI = require("src.ui")
local Art = require("src.art")
local Stages = require("src.stages")
local Options = require("src.options")
local c = UI.c
local Menu = {}
local button, text, label, icon = UI.button, UI.text, UI.label, Art.icon

local function banner(a)
    local center = 322
    local y = 95 + math.floor(math.sin(UI.time*1.6)*3)
    for _,d in ipairs({-1,1}) do
        UI.rect(center+(d==1 and 29 or -138),y-7,109,2,"cc875d")
        icon("cog",center+d*147,y-6,1,c.gold)
        icon("cog",center+d*163,y-6,.55,c.gold)
    end
    icon("crown",center,y-10,3,c.gold)
    Art.logo(center,y+9)
    if a.prefs.animation and UI.time%5<.9 then
        local f = math.sin(UI.time%5/.9*math.pi)
        icon("cog",center+178,y+23,2.8*f,"fffde4",f)
    end
end

local function campaign(a,r)
    for i=0,69 do UI.rect(580+10*i,0,10,720,c.ink,.42*math.min(i/18,1)) end
    UI.panel(705,161,462,399,c.night,"aa81a0")
    icon("tower",749,209,4,c.gold)
    text(r.mode=="online" and "Multiplayer" or "Offline",794,207,49,c.white)
    UI.lives(1056,207,r.lives)
    UI.rect(733,250,406,2,"48406b")
    text("Ante "..r.ante.." / 4",733,289,37,c.gold)
    text(a:t("Jogo ","Game ")..r.game.." / 3",1137,289,37,c.pale,"right")
    for i=1,12 do
        local n = (r.ante-1)*3+r.game
        UI.box(734+(i-1)*33+math.floor((i-1)/3)*5,323,27,14,i==n and c.gold or i<n and c.mint or "3c3962",2)
    end
    label(Stages.names[r.game].."    /    "..(Stages.seconds[r.game]/60).." min",734,378,c.white,nil,nil,21)
    UI.gold(1072,377,r.cash)
    local status = r.phase=="shop" and a:t("Loja","Shop") or r.phase=="match" and a:t("Partida em andamento","Match in progress") or a:t("Próxima partida","Next match")
    label(status,734,422,c.muted)
    if r.mode=="offline" then label("Stockfish  "..r:rating(),1136,422,c.pale,"right") end
    UI.rect(733,458,406,2,"48406b")
    icon("continue",749,503,2,c.mint)
    label(a:t("Retomar campanha","Resume run"),776,503,c.mint,nil,nil,20)
end

local function home(a)
    local r = a.storage.run
    local x,y,w,h = 151,350,342,58
    local entries={
        {"new",a:t("Novo jogo","New game"),"play",function() a:go("modes") end},
        {"continue",a:t("Continuar","Continue"),"continue",r and function() a:resume() end},
        {"options",a:t("Opções","Options"),"settings",function() a:go("options") end},
        {"quit",a:t("Sair","Quit"),"exit",function() a:go("quit") end},
    }
    local preview=false
    for i,item in ipairs(entries) do
        local by=y+(i-1)*68
        local hot=UI.hit(item[1],x-20,by,w+40,h,item[4])
        local lit=hot or (i==1 and not UI.keys and not UI.contains(x-20,y+68,w+40,204))
        local color=lit and "301933" or item[4] and c.white or "8782ac"
        if lit then
            UI.box(x,by+5,w,h,"a64840",6)
            UI.box(x,by,w,h,c.gold,6)
            UI.rect(x+6,by,w-12,4,"ffedb6")
            UI.rect(x+6,by+h-4,w-12,4,c.amber)
            if hot then icon("next",x-21+math.floor(math.sin(UI.time*6)*3),by+30,3,c.gold) end
        else
            UI.box(x,by+4,w,h,"070620",6,.84)
            UI.box(x,by,w,h,item[4] and "494577" or "2c2b54",6)
            UI.box(x+2,by+2,w-4,h-4,item[4] and "201f47" or "171637",5)
        end
        icon(item[3],x+38,by+h/2,2,lit and color or item[4] and c.gold or color)
        text(item[2],x+w/2+5,by+h/2-2,hot and 44 or 39,color,"center",w-110)
        if lit then icon("cog",x+w-32,by+h/2,1,"b26540") end
        if i==2 and hot then preview=true end
    end
    local profile=UI.hit("profile",25,17,258,52,function()
        a.customParent="home"
        a:go("custom")
    end)
    UI.box(28,19,48,48,profile and c.gold or "675584",5)
    UI.box(30,21,44,44,c.raised,4)
    Art.piece("N",52,43,43)
    local nameWidth=text(a.prefs.name,91,41,31,profile and c.gold or c.white,nil,163)
    icon("edit",105+nameWidth,43,1.3,c.muted)
    local lang=UI.hit("language",28,652,190,47,function() a:toggleLanguage() end)
    icon("globe",46,676,2,lang and c.gold or c.pale)
    label(a:t("Português","English"),69,676,lang and c.gold or c.pale)
    local sound=UI.hit("volume",215,652,46,47,function()
        local p=a.prefs
        if p.volume>0 then a.oldVolume,p.volume=p.volume,0 else p.volume=a.oldVolume or 60 end
        love.audio.setVolume(p.volume/100)
        a:save()
    end)
    UI.rect(196,666,2,21,c.edge)
    icon(a.prefs.volume==0 and "mute" or "sound",235,676,2,sound and c.gold or c.pale)
    label("v0.2.7",1245,677,"e5d6ed","right",nil,16)
    if preview and r then campaign(a,r) end
end

local function modes(a)
    local x,y=UI.dialog(a:t("Novo jogo","New game"),588,570)
    local choices={
        {"online","Multiplayer",a:t("Encontre alguém no mesmo ante e jogo","Match with someone at your stage"),"globe"},
        {"offline","Offline",a:t("4 antes de 3 partidas contra o Stockfish","4 antes of 3 games against Stockfish"),"tower"},
        {"test",a:t("Modo teste","Practice"),a:t("Escolha cartas, cor, tempo e nível","Choose cards, color, time and level"),"settings"},
    }
    for i,entry in ipairs(choices) do
        local top=y+97+(i-1)*104
        local hot=UI.hit(entry[1],x+30,top,528,90,function() a:newRun(entry[1]) end)
        UI.panel(x+30,top,528,90,hot and "373267" or "24234b",hot and c.gold or c.edge)
        icon(entry[4],x+78,top+45,3,hot and c.gold or c.pale)
        text(entry[2],x+123,top+28,37,hot and c.gold or c.white)
        label(entry[3],x+123,top+62,c.pale,nil,376,16)
        icon("next",x+526,top+45,2,hot and c.gold or c.edge)
    end
    label(a:t("Cada ante tem 3 partidas. Você começa com 3 vidas.",
        "Each ante has 3 games. You start with 3 lives."),640,y+430,c.gold,"center",530,18)
    label(a:t("Cada derrota custa 1 vida. Sem vidas, a campanha termina.",
        "Each loss costs 1 life. At zero, your run ends."),640,y+457,c.pale,"center",536,17)
    button("back",a:t("Voltar","Back"),x+165,y+493,258,48,function() a:back() end)
end

local function confirm(a,quit)
    local _,y=UI.dialog(quit and a:t("Sair do jogo?","Quit game?") or a:t("Nova campanha?","New run?"),566,262)
    local message=quit and a:t("Seu progresso fica salvo neste computador.","Your progress is saved on this computer.") or
        a:t("A primeira partida vai substituir sua campanha salva.","The first match will replace your saved run.")
    label(message,640,y+121,c.pale,"center",519,18)
    button("back",a:t("Voltar","Back"),395,y+174,232,54,function() a:back() end)
    button("confirm",quit and a:t("Sair","Quit") or a:t("Começar","Start"),652,y+174,232,54,function()
        if quit then love.event.quit() else a:startRun(a.newMode) end
    end,quit and "red" or "gold")
end

local function practice(a)
    local _,y=UI.dialog(a:t("Modo teste","Practice"),606,555)
    local p=a.practice
    label(a:t("Força do Stockfish","Stockfish strength"),640,y+113,c.pale,"center",nil,20)
    local function adjust(delta)
        local v=p.level=="max" and 3200 or p.level
        v=math.max(100,v+delta)
        p.level=v>3190 and "max" or v
    end
    button("less","-",390,y+145,67,54,function() adjust(-50) end)
    button("more","+",823,y+145,67,54,function() adjust(50) end)
    local editing=a.edit and a.edit.key=="level"
    local editingHot=UI.hit("level",474,y+141,332,60,function() if not editing then a:editField("level") end end)
    local value=editing and a.edit.value or (p.level=="max" and a:t("Máximo","Maximum") or p.level)
    if editing then UI.box(534,y+142,212,56,c.raised,4) end
    text(value,640,y+169,58,editingHot and c.white or c.gold,"center")
    icon(editing and "tick" or "edit",769,y+171,2,editing and c.mint or c.muted)
    local function setLevel()
        local value = math.floor((UI.mouseX-393)/494*62+.5)*50+100
        if UI.keys then value=100 end
        p.level=math.max(100,math.min(3200,value))
        adjust(0)
    end
    local hot=UI.hit("strength",381,y+209,518,31,setLevel)
    local width=math.floor(((p.level=="max" and 3200 or p.level)-100)/3100*494)
    UI.rect(393,y+221,494,7,c.edge)
    UI.rect(393,y+221,width,7,c.gold)
    UI.box(383+width,y+214,20,21,hot and c.white or c.gold,3)
    label(a:t("Abaixo de 1320, a força é simulada.","Strength below 1320 is simulated."),640,y+259,c.muted,"center",nil,16)
    for group=1,2 do
        local isTime=group==1
        local opts=isTime and {"Rapid  10m","Blitz  5m","Bullet  2m"} or {a:t("Brancas","White"),a:t("Pretas","Black"),a:t("Aleatória","Random")}
        local k=isTime and "game" or "side"
        for i,s in ipairs(opts) do
            button(k..i,s,376+(i-1)*180,y+293+(group-1)*64,168,48,function() p[k]=i end,p[k]==i and "gold" or nil)
        end
    end
    local build=p.build
    local count=#build.gambits+#build.jokers+#build.tokens
    button("build",a:t("Montar baralho","Build deck").."   "..count.."/18",376,y+414,306,43,function() a:go("build") end,nil,"joker")
    button("trialShop",a:t("Loja de teste","Test shop"),694,y+414,210,43,function() a:testGame(true) end,nil,"coin")
    button("back",a:t("Voltar","Back"),376,y+469,177,53,function() a:back() end)
    button("start",a:t("Jogar","Play"),571,y+469,333,53,function() a:testGame() end,"gold","play")
end

local function online(a)
    local _,y=UI.dialog("Multiplayer",660,534)
    local p,r,h=a.prefs,a.onlineRun,a.host
    label("Ante "..r.ante.." / 4     •     "..Stages.names[r.game].."     •     "..(Stages.seconds[r.game]/60).." min",640,y+112,c.gold,"center",nil,21)
    label(a:t("Seu nome","Your name"),350,y+158)
    Options.field(a,"name",350,y+178,580)
    label(a:t("Servidor  /  IPv4","Server  /  IPv4"),350,y+255)
    label(a:t("Porta","Port"),769,y+255)
    Options.field(a,"host",350,y+275,400)
    Options.field(a,"port",769,y+275,161)
    button("hostServer",h and a:t("Encerrar servidor","Stop server") or a:t("Hospedar na rede","Host on LAN"),350,y+354,235,45,function() a:toggleHost() end)
    local hint=h and (h.error or (h.state=="ready" and a:t("Servidor ativo na porta ","Hosting on port ")..h.port or a:t("Iniciando...","Starting..."))) or a:t("Use uma rede de confiança.","Use a trusted network.")
    label(hint,607,y+367,h and (h.error and c.pink or c.mint) or c.pale,nil,320,16)
    label(h and a:t("Compartilhe seu IPv4 local.","Share your local IPv4.") or a:t("Entre via IP ou hospede um servidor.","Join by IP or host a server."),607,y+392,c.muted,nil,320,16)
    UI.rect(350,y+424,580,2,"3a3961")
    button("back",a:t("Voltar","Back"),350,y+448,198,54,function() a:back() end)
    button("queue",a:t("Buscar partida","Find match"),570,y+448,360,54,function() a:queue() end,"gold","play")
end

local function queue(a)
    local n,r=a.net,a.onlineRun
    local title = n.error and a:t("Falha na conexão","Connection error") or n.state=="waiting" and a:t("Buscando oponente","Finding opponent") or a:t("Conectando","Connecting")
    local _,y=UI.dialog(title,598,329)
    if n.error then
        label(n.error,640,y+132,c.pink,"center",551,18)
    else
        for i=1,3 do
            icon("cog",640+(i-2)*42,y+132+math.floor(math.sin(UI.time*4-i)*5),2,c.gold)
        end
    end
    label("Ante "..r.ante.." / 4    •    "..Stages.names[r.game].."    •    "..a.prefs.host..":"..a.prefs.port,640,y+200,c.pale,"center",541,18)
    button("back",n.error and a:t("Voltar","Back") or a:t("Cancelar","Cancel"),510,y+246,260,50,function() a:back() end)
end

function Menu.draw(a)
    if a.screen=="build" then
        UI.sky(.8)
        return require("src.card_ui").build(a)
    end
    UI.sky()
    UI.active=a.screen=="home"
    banner(a)
    home(a)
    UI.active=true
    if a.screen=="home" then return end
    if a.screen=="modes" then modes(a)
    elseif a.screen=="replace" or a.screen=="quit" then confirm(a,a.screen=="quit")
    elseif a.screen=="test" then practice(a)
    elseif a.screen=="online" then online(a)
    elseif a.screen=="queue" then queue(a)
    else Options.draw(a) end
end

return Menu
