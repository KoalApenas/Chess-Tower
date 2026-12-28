local utf8 = require("utf8")
local UI = require("src.ui")
local Menu = require("src.menu")
local Battle = require("src.battle")
local CardUI = require("src.card_ui")
local Run = require("src.run")
local Storage = require("src.storage")
local Wire = require("src.net_wire")
local audio = require("src.audio")

local App = require("src.game")
App.__index = App
App.burnCard = CardUI.burn
App.resolutions = {{960,540},{1280,720},{1600,900},{1920,1080},{2560,1440},{3840,2160}}

function App:t(pt,en)
    if self.prefs.language=="en" then return en end
    return pt
end

function App:message(text)
    self.notice, self.untilTime = text,self.elapsed+2.5
end

function App:go(screen)
    self.notice=nil
    self.screen,self.focus,self.buttons = screen,1,{}
    self.edit = nil
    love.keyboard.setTextInput(false)
end

function App:toggleLanguage()
    self.prefs.language = self.prefs.language=="pt" and "en" or "pt"
    self:save()
end

function App:video()
    local p = self.prefs
    local display = math.min(p.display,love.window.getDisplayCount())
    local sw,sh=love.window.getDesktopDimensions(display)
    local size = self.resolutions[p.resolution] or self.resolutions[2]
    local w,h = size[1],size[2]
    local windowed, desktop = p.window==1,p.window==2
    if windowed and (w>sw or h>sh-50) then
        local s=math.min(sw/w,(sh-70)/h)
        w,h=math.floor(w*s),math.floor(h*s)
    end
    if desktop then w,h=sw,sh end
    local ok,success = pcall(love.window.setMode,w,h,{
        fullscreen=not windowed,fullscreentype=desktop and "desktop" or "exclusive",
        vsync=p.vsync and 1 or 0,display=display,centered=true,resizable=true,
        minwidth=880,minheight=495,highdpi=true,usedpiscale=false,
    })
    if not ok or not success then
        p.window,p.resolution,p.display=1,1,1
        love.window.setMode(960,540,{resizable=true,minwidth=880,minheight=495,highdpi=true,usedpiscale=false})
        self:message(self:t("Modo de vídeo indisponível","Display mode unavailable"))
    end
    self:save()
end

function App:editField(field)
    local value=field=="level" and self.practice.level or self.prefs[field]
    self.edit = {key=field,value=tostring(value),replace=true}
    love.keyboard.setTextInput(true)
end

function App:applyField()
    local field=self.edit
    if not field then return true end
    local v=field.value:match("^%s*(.-)%s*$")
    if field.key=="name" and not Wire.validName(v) then
        self:message(self:t("Use de 1 a 24 caracteres","Use 1 to 24 characters"))
        return false
    elseif field.key=="level" then
        if v~="max" then
            v=tonumber(v)
            if not v or v<100 or v>3190 or v%1~=0 then
                self:message(self:t("Digite um nível de 100 a 3190.","Enter a level between 100 and 3190."))
                return false
            end
        end
    elseif field.key=="port" then
        v=tonumber(v)
        if not v or v<1 or v>65535 or v%1~=0 then
            self:message(self:t("Porta inválida","Invalid port"))
            return false
        end
    elseif field.key=="host" and not Wire.address(v) then
        self:message(self:t("Use um IPv4 ou localhost","Enter IPv4 or localhost"))
        return false
    end
    if field.key=="level" then self.practice.level=v else self.prefs[field.key]=v end
    self.edit = nil
    love.keyboard.setTextInput(false)
    self:save()
    return true
end

function App:textInput(text)
    local e = self.edit
    if not e or not utf8.len(text) or text:find("%c") then return end
    if (e.key=="port" or e.key=="level") and text:find("%D") then return end
    if e.key=="host" and text:find("[^%d%.localhost]") then return end
    local value = (e.replace and "" or e.value)..text
    if utf8.len(value) <= (e.key=="name" and 24 or e.key=="host" and 15 or 5) then
        e.value,e.replace=value,false
    end
end

function App:back()
    if self.edit then self.edit=nil love.keyboard.setTextInput(false) return end
    if CardUI.dismiss(self) then return end
    audio.play("back")
    local s=self.screen
    if s=="battle" and self.aim then return self:resetBoard() end
    if s=="battle" then return self:pause() end
    if s=="pause" then return self:unpause() end
    if s=="resign" then return self:go("pause") end
    if s=="promote" or s=="chooseCard" then self:resetBoard() return self:go("battle") end
    if s=="queue" then self:disconnect() return self:go("online") end
    if s=="home" then return self:go("quit") end
    if s=="shop" and self.run.mode=="test" then
        self.run=nil
        return self:go("test")
    end
    if s=="result" or s=="engineError" or s=="shop" then return self:home() end
    if s=="online" then
        if self.onlineRun==self.storage.run then return self:home() end
        return self:go("modes")
    end
    if s=="settings" then self:save() end
    local parents={replace="modes",test="modes",build="test",settings="options",stats="options",credits="options",custom="options"}
    if s=="custom" and self.customParent=="home" then return self:go("home") end
    self:go(parents[s] or "home")
end

function App:invoke(button)
    if not button or not self:applyField() then return end
    if button.id~="back" then audio.play("select") end
    button.fn()
end

function App:key(key)
    if key=="escape" then return self:back() end
    if self.edit then
        local e=self.edit
        if key=="backspace" then
            local i=utf8.offset(e.value,-1)
            e.value=e.replace and "" or i and e.value:sub(1,i-1) or ""
            e.replace=false
        elseif key=="return" or key=="kpenter" or key=="tab" then
            self:applyField()
        elseif love.keyboard.isDown("lctrl","rctrl") then
            if key=="v" then self:textInput(love.system.getClipboardText()) end
            if key=="a" then e.replace=true end
        end
        return
    end
    if key=="f11" then
        self.prefs.window=self.prefs.window==1 and 2 or 1
        self:video()
        return
    end
    if self.screen=="battle" and key=="p" then return self:pause() end
    if key=="pageup" or key=="pagedown" then return self:bookPage(key=="pageup" and -1 or 1) end
    if self.screen=="promote" and key:match("^[qrbn]$") then return self:choosePromotion(key) end
    if #self.buttons==0 then return end
    if key=="down" or key=="up" or key=="tab" or key=="right" or key=="left" then
        local d = (key=="up" or key=="left") and -1 or 1
        self.focus = (self.focus-1+d)%#self.buttons+1
        self.keys=true
    elseif key=="return" or key=="space" or key=="kpenter" then
        self.keys=true
        self:invoke(self.buttons[self.focus])
    end
end

function App:press(x,y,button)
    local px,py=UI.point(x,y)
    UI.mouseX,UI.mouseY=px,py
    self.keys=false
    if CardUI.press(self,px,py,button) then return end
    if button==2 and self.screen=="chooseCard" then return self:back() end
    if button==2 and self.screen=="battle" then self:resetBoard() return end
    if button~=1 then return end
    for i=#self.buttons,1,-1 do
        local b=self.buttons[i]
        if UI.contains(b.x,b.y,b.w,b.h,px,py) then
            return self:invoke(b)
        end
    end
    if self.edit then return self:applyField() end
    if self.screen=="battle" then
        local square=Battle.square(self.run,px,py)
        self:select(square)
        if square and self.selected==square then self.drag={x=px,y=py} end
    end
end

function App:release(x,y,button)
    local px,py=UI.point(x,y)
    UI.mouseX,UI.mouseY=px,py
    if CardUI.release(self,px,py,button) then return end
    if button~=1 or not self.drag then return end
    self.drag=nil
    if self.screen=="battle" then self:target(Battle.square(self.run,px,py)) end
end

function App:draw()
    UI.begin(self)
    if self.run and self.screen~="online" and self.screen~="queue" then Battle.draw(self) else Menu.draw(self) end
    CardUI.drawEffects(self)
    if self.notice and self.elapsed<self.untilTime then
        local x,y=self.screen=="battle" and 969 or 640,self.screen=="battle" and 261 or 668
        local w=self.screen=="battle" and 488 or 670
        UI.panel(x-w/2,y-26,w,52)
        UI.label(self.notice,x,y,UI.c.white,"center",w-22)
    end
    UI.finish(self)
end

function App.start(args)
    local smoke = args[1]=="--smoke" and love.filesystem.getInfo("tests/smoke.lua")
    local profile = args[1]=="--profile" and args[2] and args[2]:match("^%w+$")
    local storage = Storage.open(smoke and "smoke"..os.time().."_" or profile and "player_"..profile.."_" or "tower")
    local self = setmetatable({
        elapsed=0, keys=false, storage=storage, prefs=storage.prefs, tab=1,
        practice={level=1000,side=1,game=1,build=Run.new("test")},
    },App)
    self:go("home")
    if storage.interrupted then self:message(self:t("Partida online encerrada por desconexão. Você perdeu uma vida.","Disconnected from your match. You lost one life.")) end
    if not smoke then self:video() end
    UI.init()
    audio.init()
    love.audio.setVolume(self.prefs.volume/100)
    love.keyboard.setKeyRepeat(true)
    function love.update(dt)
        self:update(dt)
        CardUI.update(self,dt)
        if not self.prefs.vsync and self.prefs.fps>0 then
            local wait=1/self.prefs.fps-(love.timer.getTime()-(self.lastFrame or 0))
            if wait>0 then love.timer.sleep(wait) end
            self.lastFrame=love.timer.getTime()
        end
    end
    function love.draw() self:draw() end
    function love.keypressed(key,_,repeatKey)
        if not repeatKey or key=="backspace" or key=="up" or key=="down" then self:key(key) end
    end
    function love.textinput(text) self:textInput(text) end
    function love.mousemoved() self.keys=false end
    function love.mousepressed(...) self:press(...) end
    function love.mousereleased(...) self:release(...) end
    function love.wheelmoved(_,dy)
        if self.screen=="battle" then
            self.scroll=math.max(0,math.min(math.ceil(#self.run.san/2)-3,self.scroll+dy))
        elseif self.screen=="chooseCard" and dy~=0 then
            self:bookPage(dy>0 and -1 or 1)
        end
    end
    function love.quit() self:quit() end
    if smoke then require("tests.smoke")(self) end
end

return App
