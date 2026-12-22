local Engine = require("src.engine")
local Network = require("src.network")
local Host = require("src.host")
local Run = require("src.run")
local audio = require("src.audio")

local Game = {}

function Game:save()
    if not self.storage:save() then self:message(self:t("Falha ao salvar campanha","Could not save campaign")) end
end

function Game:disconnect()
    if self.net then self.net:close() end
    self.net = nil
end

function Game:home()
    self:disconnect()
    if self.engine then self.engine:close() self.engine=nil end
    self:resetBoard()
    self.run, self.result, self.onlineRun = nil, nil, nil
    self:save()
    self:go("home")
end

function Game:resetBoard()
    self.selected, self.targets, self.drag, self.promotion, self.motion = nil, {}, nil, nil, nil
    self.scroll = 0
end

function Game:newRun(mode)
    if mode == "test" then return self:go("test") end
    self.newMode = mode
    if self.storage.run then return self:go("replace") end
    self:startRun(mode)
end

function Game:startRun(mode)
    local r = Run.new(mode)
    if mode == "online" then
        self.onlineRun = r
        self:go("online")
    else
        self.storage.run = r
        self:begin(r)
    end
end

function Game:resume()
    local r = self.storage.run
    if not r then return end
    if r.phase == "shop" then
        self.run = r
        self:go("shop")
    elseif r.mode == "online" then
        self.onlineRun = r
        self:go("online")
    else
        self:begin(r)
    end
end

function Game:testGame()
    local p = self.practice
    local side = p.side == 3 and (love.math.random(2) == 1 and "w" or "b") or (p.side == 1 and "w" or "b")
    self:begin(Run.new("test",p.game,p.level,side))
end

function Game:queue()
    local r, p = self.onlineRun, self.prefs
    self:disconnect()
    self.net = Network.new(p.host,p.port,p.name,r.ante,r.game)
    self:save()
    self:go("queue")
end

function Game:resumeGame()
    if self.run.mode=="online" then
        self.onlineRun = self.run
        self:go("online")
    else
        self:begin(self.run)
    end
end

function Game:toggleHost()
    if self.host then
        self.host:close()
        self.host = nil
        return
    end
    self.host = Host.new(self.prefs.port,"0.0.0.0")
    self.prefs.host = "127.0.0.1"
end

function Game:begin(r)
    self.run = r
    self.opponent = self.net and self.net.opponent
    if r.phase ~= "match" then r:begin(self.net and self.net.side) end
    if r.mode ~= "test" then self.storage.run = r end
    self:resetBoard()
    self:go("battle")
    self:save()
    self:analyze()
    self.lastTick = love.timer.getTime()
    audio.play("start")
end

function Game:analyze()
    local r = self.run
    if not self.engine or self.engine.error then
        if self.engine then self.engine:close() end
        self.engine = Engine.new()
    end
    local bot = r.mode ~= "online" and r.board.turn ~= r.side
    self.engine:position(r.board,bot and r:rating() or nil)
end

-- LÖVE dispatches input before love.update. Charge the moving side up to the
-- event, including time spent choosing a promotion or resizing the window.
function Game:chargeClock()
    if self.run.mode=="online" then return true end
    local now=love.timer.getTime()
    local winner, reason = self.run:tick(now-self.lastTick)
    self.lastTick = now
    if not winner then return true end
    self:finish(winner,reason)
    return false
end

function Game:pause()
    if not self:chargeClock() then return end
    if self.run.mode ~= "online" then self.engine:stop() self:save() end
    self:resetBoard()
    self:go("pause")
end

function Game:unpause()
    self:go("battle")
    if self.run.mode ~= "online" then self:analyze() end
    self.lastTick = love.timer.getTime()
end

function Game:finish(winner,reason)
    local r = self.run
    if r.phase ~= "match" then return end
    self.engine:stop()
    self:disconnect()
    self:resetBoard()
    local ante,game = r.ante,r.game
    local outcome, reward = r:finish(winner)
    self.result = {outcome=outcome, reward=reward, reason=reason, ante=ante, game=game}
    if r.mode ~= "test" then
        local p = self.prefs
        p[outcome] = p[outcome]+1
        p.best = math.max(p.best,(ante-1)*3+game)
        if r.phase=="lost" or r.phase=="won" then self.storage.run = nil end
        if r.phase=="won" then p.towers=p.towers+1 end
        self:save()
    end
    self:go("result")
    audio.play(outcome)
end

function Game:resign()
    if self.net then
        self.net:resign()
        self:go("battle")
    else
        self:finish(self.run.side=="w" and "b" or "w","resign")
    end
end

function Game:applyMove(uci)
    local r = self.run
    if not r:play(uci) then return false end
    self:resetBoard()
    if self.prefs.animation then
        self.motion = {from=uci:sub(1,2), to=uci:sub(3,4), started=self.elapsed}
    end
    if not self.net then
        local winner, reason = r.board:result()
        if winner then self:finish(winner,reason) return true end
        if r.mode == "offline" then self:save() end
    end
    local san = r.san[#r.san]
    audio.play(r.board:inCheck() and "check" or san:find("x") and "capture" or "move")
    self:analyze()
    return true
end

function Game:submit(move)
    if not self:chargeClock() then return end
    self.selected,self.targets,self.drag,self.promotion = nil,{},nil,nil
    if self.screen=="promote" then self:go("battle") end
    if self.net then self.net:move(move) else self:applyMove(move) end
end

function Game:target(square)
    local uci = self.targets[square]
    if not uci then return false end
    if #uci==5 then
        self.promotion = uci:sub(1,4)
        self:go("promote")
    else
        self:submit(uci)
    end
    return true
end

function Game:select(square)
    local r = self.run
    if self.screen~="battle" or r.side~=r.board.turn or (self.net and (self.net.pending or self.net.resigning)) then return end
    if self:target(square) then return end
    local old = self.selected
    self.selected, self.targets = nil, {}
    if old==square then return end
    for _,move in ipairs(r.board:legal()) do
        if move:sub(1,2)==square then
            self.selected = square
            self.targets[move:sub(3,4)] = move
        end
    end
end

function Game:networkStep(dt)
    local n = self.net
    n:update(dt)
    if self.screen == "queue" and (n.state == "playing" or n.state == "ended") then
        self:begin(self.onlineRun)
    end
    local r = self.run
    if not r or r.phase ~= "match" then return end
    r.clocks = n.clocks
    while #r.moves < #n.moves do
        if not self:applyMove(n.moves[#r.moves+1]) then
            return self:finish(r.side=="w" and "b" or "w","disconnect")
        end
    end
    if n.state=="ended" then
        self:finish(n.result,n.reason)
    elseif n.state=="error" then
        self:finish(r.side=="w" and "b" or "w","disconnect")
    end
end

function Game:update(dt)
    self.elapsed = self.elapsed + dt
    if self.host then self.host:update() end
    if self.net then self:networkStep(dt) end
    local r = self.run
    local active = self.screen=="battle" or self.screen=="promote"
    local move
    if self.engine then move=self.engine:update(dt) end
    if r and active and r.mode~="online" then
        if self.engine.error then
            self:go("engineError")
            return
        end
        if not self:chargeClock() then return end
        if move and r.board.turn~=r.side then
            if not self:applyMove(move) then self:go("engineError") end
        end
    end
    if self.motion and self.elapsed-self.motion.started>=.16 then self.motion=nil end
end

function Game:quit()
    if self.net then
        if self.net.state == "playing" then self.net:resign() end
        self:disconnect()
    end
    if self.host then self.host:close() end
    if self.engine then self.engine:close() end
    self:save()
end

return Game
