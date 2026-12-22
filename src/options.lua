local UI = require("src.ui")
local Art = require("src.art")
local audio = require("src.audio")
local themes = require("src.themes")
local c = UI.c
local Options = {}

function Options.field(app,key,x,y,w)
    local editing = app.edit and app.edit.key == key
    local value = editing and app.edit.value or tostring(app.prefs[key])
    local hot = UI.hit(key,x,y,w,46,function()
        if not editing then app:editField(key) end
    end)
    UI.box(x,y,w,46,(editing or hot) and c.gold or c.edge,5)
    UI.box(x+2,y+2,w-4,42,c.ink,4)
    local width = UI.measure(value,20,w-58,true)
    if editing then
        if app.edit.replace then
            UI.rect(x+11,y+8,width+6,30,"534e89")
        elseif math.floor(UI.time*2)%2 == 0 then
            UI.rect(x+16+width,y+11,2,24,c.gold)
        end
    end
    UI.label(value,x+14,y+23,c.white,"left",w-58,20)
    Art.icon(editing and "tick" or "edit",x+w-24,y+23,2,editing and c.mint or c.muted)
end

local function back(app,x,y,w)
    UI.button("back",app:t("Voltar","Back"),x,y,w,48,function() app:back() end,nil,"back")
end

local function options(app)
    local x,y = UI.dialog(app:t("Opções","Options"),436,478)
    local items = {
        {"settings",app:t("Configurações","Settings"),"settings"},
        {"stats",app:t("Estatísticas","Statistics"),"crown"},
        {"custom",app:t("Personalizar","Customize"),"edit"},
        {"credits",app:t("Créditos","Credits"),"tower"},
    }
    for i,item in ipairs(items) do
        UI.button(item[1],item[2],x+36,y+100+(i-1)*68,364,52,function()
            if item[1]=="custom" then app.customParent="options" end
            if item[1]=="settings" then app.tab,app.videoDraft=1,nil end
            app:go(item[1])
        end,nil,item[3])
    end
    UI.rect(x+36,y+379,364,2,c.raised)
    back(app,x+36,y+402,364)
end

local function setting(id,text,value,y,fn)
    UI.label(text,482,y+22,fn and c.pale or c.muted,"left",267,20)
    UI.button(id,value,776,y,258,44,fn)
    if fn then Art.icon("next",1012,y+22,2,c.muted) end
end

local function general(app)
    local p = app.prefs
    setting("language",app:t("Idioma","Language"),app:t("Português","English"),205,function()
        app:toggleLanguage()
    end)
    setting("hints",app:t("Mostrar lances legais","Show legal moves"),p.hints and app:t("Sim","Yes") or app:t("Não","No"),267,function()
        p.hints = not p.hints
        app:save()
    end)
    setting("animation",app:t("Animações","Animations"),p.animation and app:t("Ligadas","On") or app:t("Desligadas","Off"),329,function()
        p.animation = not p.animation
        app:save()
    end)
    UI.rect(482,405,552,2,c.raised)
    UI.text(app:t("Atalhos","Shortcuts"),482,441,31,c.gold)
    local shortcuts = {{"Esc",app:t("Pausar ou voltar","Pause or go back")},
        {"F11",app:t("Alternar tela cheia","Toggle fullscreen")}}
    for i,item in ipairs(shortcuts) do
        local y = 489+(i-1)*50
        UI.box(482,y-17,68,34,c.raised,4)
        UI.text(item[1],516,y,26,c.white,"center")
        UI.label(item[2],566,y,c.pale)
    end
end

local function video(app)
    local p, count = app.prefs,love.window.getDisplayCount()
    -- F11 pode mudar o modo de tela enquanto o diálogo está aberto.
    if not app.videoDraft or app.videoDraft.originalWindow~=p.window then
        app.videoDraft = {originalWindow=p.window,display=math.min(p.display,count),window=p.window,
            resolution=p.resolution,vsync=p.vsync,fps=p.fps}
    end
    local v = app.videoDraft
    local modes = {app:t("Janela","Windowed"),app:t("Sem bordas","Borderless"),app:t("Tela cheia","Fullscreen")}
    local sizes = app.resolutions
    v.display = math.min(v.display,count)
    local size = v.window==2 and {love.window.getDesktopDimensions(v.display)} or sizes[v.resolution]
    local rates = {30,60,90,120,144,165,240,0}
    setting("display",app:t("Monitor de exibição","Display"),tostring(v.display),205,count>1 and function()
        v.display = v.display%count+1
    end)
    setting("window",app:t("Modo de tela","Screen mode"),modes[v.window],267,function()
        v.window = v.window%#modes+1
    end)
    setting("resolution",app:t("Resolução","Resolution"),size[1].." x "..size[2],329,v.window~=2 and function()
        v.resolution = v.resolution%#sizes+1
    end)
    local sync = v.vsync and app:t("Ligada","On") or app:t("Desligada","Off")
    setting("vsync",app:t("Sincronização vertical","Vertical sync"),sync,391,function()
        v.vsync = not v.vsync
    end)
    local fps = v.fps==0 and app:t("Sem limite","Unlimited") or v.fps.." FPS"
    setting("fps",app:t("Limite de FPS","FPS limit"),v.vsync and app:t("Automático","Automatic") or fps,453,
        not v.vsync and function()
            for i,value in ipairs(rates) do
                if value==v.fps then v.fps=rates[i%#rates+1] break end
            end
        end)
    UI.button("apply",app:t("Aplicar","Apply"),776,539,258,48,function()
        p.display,p.window,p.resolution,p.vsync,p.fps = v.display,v.window,v.resolution,v.vsync,v.fps
        app.videoDraft=nil
        app:video()
    end,"gold","tick")
end

local function sound(app)
    local volume = app.prefs.volume
    local function setVolume(value)
        if value==0 and volume>0 then app.oldVolume=volume end
        app.prefs.volume = math.max(0,math.min(100,value))
        love.audio.setVolume(app.prefs.volume/100)
        app:save()
    end
    Art.icon(volume>0 and "sound" or "mute",758,260,6,c.gold)
    UI.text(app:t("Volume geral","Master volume"),758,326,38,c.white,"center")
    UI.text(volume.."%",758,372,45,c.gold,"center")
    UI.button("quieter","-",482,408,48,46,volume>0 and function() setVolume(volume-10) end)
    local hot = UI.hit("volume",546,408,424,46,function()
        local step = app.keys and (volume+10)%110 or math.ceil((UI.mouseX-546)/42.4)*10
        setVolume(step)
    end)
    UI.box(546,408,424,46,hot and c.gold or c.edge,5)
    UI.box(548,410,420,42,c.ink,4)
    for i=1,10 do UI.rect(554+(i-1)*41,416,38,30,i*10<=volume and c.gold or c.raised) end
    UI.button("louder","+",986,408,48,46,volume<100 and function() setVolume(volume+10) end)
    UI.button("mute",volume>0 and app:t("Silenciar","Mute") or app:t("Ativar som","Unmute"),
        482,508,262,48,function() setVolume(volume>0 and 0 or app.oldVolume or 60) end,nil,volume>0 and "mute" or "sound")
    UI.button("preview",app:t("Testar som","Test sound"),772,508,262,48,
        volume>0 and function() audio.play("win") end,nil,"play")
end

local function settings(app)
    UI.dialog(app:t("Configurações","Settings"),858,518)
    UI.rect(448,201,2,388,c.raised)
    local titles = {app:t("Geral","General"),app:t("Vídeo","Video"),app:t("Áudio","Audio")}
    for i,title in ipairs(titles) do
        UI.button("tab"..i,title,241,205+(i-1)*66,180,50,function() app.tab=i end,app.tab==i and "gold")
    end
    local pages = {general,video,sound}
    pages[app.tab](app)
    back(app,241,539,180)
end

local function custom(app)
    local x,y = UI.dialog(app:t("Personalizar","Customize"),760,518)
    UI.label(app:t("Nome do jogador","Player name"),x+35,y+128,c.pale,"left",190,20)
    Options.field(app,"name",x+238,y+105,487)
    UI.text(app:t("Tema do tabuleiro","Board theme"),x+35,y+197,32,c.white)
    for i,theme in ipairs(themes) do
        local left,top = x+35+(i-1)*235,y+226
        local selected = app.prefs.theme==i
        local hot = UI.hit("theme"..i,left,top,220,184,function()
            app.prefs.theme=i
            app:save()
        end)
        UI.panel(left,top,220,184,hot and c.raised or c.panel,selected and c.gold or hot and c.pale or c.edge)
        for row=0,2 do
            for col=0,4 do
                UI.rect(left+15+col*38,top+15+row*38,38,38,theme[(row+col)%2+1])
            end
        end
        Art.piece("r",left+148,top+34,38)
        Art.piece("N",left+72,top+110,38)
        if selected then Art.icon("tick",left+24,top+155,2,c.gold) end
        UI.text(app:t(theme[3],theme[4]),left+110,top+155,30,selected and c.gold or c.white,"center",145)
    end
    back(app,530,y+439,220)
end

local function stats(app)
    local x,y = UI.dialog(app:t("Estatísticas","Statistics"),644,508)
    local p = app.prefs
    local total = p.win+p.draw+p.loss
    UI.text(app:t("Partidas de campanha","Campaign games"),x+36,y+121,32,c.white)
    UI.text(total,x+608,y+121,38,c.gold,"right")
    local items = {{p.win,app:t("Vitórias","Wins"),c.mint},{p.draw,app:t("Empates","Draws"),c.pale},
        {p.loss,app:t("Derrotas","Losses"),c.pink}}
    local left = x+36
    UI.rect(left,y+158,572,12,c.raised)
    for i,item in ipairs(items) do
        local w = 572*item[1]/math.max(1,total)
        UI.rect(left,y+158,w,12,item[3])
        left = left+w
        local cx = x+130+(i-1)*192
        UI.text(item[1],cx,y+211,46,item[3],"center")
        UI.label(item[2],cx,y+247,c.pale,"center")
    end
    UI.rect(x+36,y+286,572,2,c.raised)
    Art.icon("tower",x+51,y+324,2,c.muted)
    UI.label(app:t("Etapa mais alta","Highest stage"),x+79,y+324,c.pale,"left",370,20)
    UI.text(p.best.." / 12",x+608,y+324,32,c.white,"right")
    Art.icon("crown",x+51,y+372,2,c.gold)
    UI.label(app:t("Torres conquistadas","Towers cleared"),x+79,y+372,c.pale,"left",370,20)
    UI.text(p.towers,x+608,y+372,32,c.gold,"right")
    back(app,530,y+429,220)
end

local function credits(app)
    local x,y = UI.dialog(app:t("Créditos","Credits"),620,472)
    Art.piece("R",640,y+125,76)
    UI.text("Chess Tower",640,y+185,48,c.white,"center")
    UI.label(app:t("Criado em Lua com LÖVE 11.5","Built in Lua with LÖVE 11.5"),640,y+223,c.pale,"center")
    UI.rect(x+36,y+253,548,2,c.raised)
    UI.label(app:t("Xadrez e análise","Chess engine"),x+36,y+292,c.muted)
    UI.text("Stockfish 19  /  GPL v3",x+584,y+292,28,c.white,"right")
    UI.label(app:t("Fontes","Fonts"),x+36,y+342,c.muted)
    UI.text("Jersey 10  /  Chakra Petch",x+584,y+342,28,c.white,"right")
    back(app,530,y+393,220)
end

local pages = {options=options,settings=settings,custom=custom,stats=stats,credits=credits}
function Options.draw(app)
    UI.active=true
    pages[app.screen](app)
end

return Options
