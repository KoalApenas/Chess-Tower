local Engine = require("src.engine")
local Network = require("src.network")
local Host = require("src.host")
local Run = require("src.run")
local Effects = require("src.effects")
local Cards = require("src.cards")
local G = require("src.gambits")
local Book = require("src.grimoire")
local T = require("src.tactics")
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
    self.aim,self.forced,self.aimChoice,self.choice=nil,nil,nil,nil
    self.aimFirst,self.aimSecond=nil,nil
    self.allowPawn,self.optional,self.unsafe,self.tactical=nil,{},nil,nil
    self.aimCache=nil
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

function Game:testGame(visitShop)
    local p = self.practice
    local side = p.side == 3 and (love.math.random(2) == 1 and "w" or "b") or (p.side == 1 and "w" or "b")
    local r=Run.new("test",p.game,p.level,side)
    if p.build then
        for _,group in ipairs({"gambits","jokers","tokens"}) do
            for _,id in ipairs(p.build[group]) do r:add(id) end
        end
    end
    if visitShop then
        -- Keep trial purchases separate from both the run and the loadout.
        r.cash,r.phase=50,"shop"
        r:visit()
        self.run=r
        self:go("shop")
    else
        self:begin(r)
    end
end

function Game:queue()
    local r, p = self.onlineRun, self.prefs
    self:disconnect()
    self.net = Network.new(p.host,p.port,p.name,r.ante,r.game,r)
    self:save()
    self:go("queue")
end

function Game:resumeGame()
    if self.run.pack then return end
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
    if r.phase ~= "match" and not r:begin(self.net and self.net.side) then return end
    self.received=0
    if not r.effects then
        Effects.init(r,self.net and self.net.loadout,self.net and self.net.seed or love.math.random(1,10000000))
    end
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
    local bot = r.mode ~= "online" and Effects.controller(r) ~= r.side
    self.engine:position(r.board,bot and r:rating() or nil,Effects.rules(r))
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
    local outcome, reward, pay = r:finish(winner,reason)
    self.result = {outcome=outcome, reward=reward, pay=pay, reason=reason, ante=ante, game=game}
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

function Game:afterAction()
    local r = self.run
    if not self.net then
        local winner, reason = Effects.result(r)
        if winner then self:finish(winner,reason) return true end
    end
    if r.mode~="test" then self:save() end
    self:analyze()
    return true
end

function Game:applyMove(uci)
    local r = self.run
    if not Effects.play(r,uci) then return false end
    self:resetBoard()
    if uci~="pass" then
        if self.prefs.animation and r.board:piece(uci:sub(3,4)) then
            self.motion = {from=uci:sub(1,2), to=uci:sub(3,4), started=self.elapsed}
        end
        local san = r.san[#r.san]
        audio.play(r.board:inCheck(Effects.rules(r)) and "check" or san:find("x") and "capture" or "move")
    end
    return self:afterAction()
end

function Game:canAct()
    local r,n=self.run,self.net
    return self.screen=="battle" and r and r.phase=="match" and Effects.controller(r)==r.side
        and not (n and (n.pending or n.resigning))
end

function Game:canGambit()
    return self:canAct() and not self.run.board.again and not self.run.effects.controller
end

function Game:applyGambit(i,square,promo,coin)
    local r=self.run
    local mine=r.board.turn==r.side
    local ok,id=Effects.use(r,i,square,promo,coin)
    if not ok then return false end
    self:resetBoard()
    if mine then
        self.notice=nil
        if self.burnCard then self:burnCard(id,i) end
    else
        local card=Cards[id]
        local target=Effects.targets[id] and square and "  /  "..square or ""
        self:message(self:t("Oponente usou ","Opponent used ")..self:t(card.name,card.en)..target)
    end
    audio.play("select")
    return self:afterAction()
end

function Game:pickGambit(option)
    local c=self.choice
    if not c or self.screen~="chooseCard" then return end
    if c.book and not c.first and Cards[option.id].rarity==1 then
        c.first=option
        c.options=Book.options(self.run,option.key)
        return self:bookTab(2)
    elseif self.run.gambits[c.index]=="G20" and not c.slot then
        c.slot=tonumber(option.key)
        c.options=G.options(self.run,c.index,c.slot)
        return self:go("chooseCard")
    end
    self.choice=nil
    self:go("battle")
    return self:useGambit(c.index,c.square,option.key)
end

-- Keep the referee's option keys intact while paging through the book.
function Game:bookTab(tier)
    local c=self.choice
    if tier~=2 and c.first then
        c.first=nil
        c.options=Book.options(self.run)
    end
    c.tier,c.page,c.entries=tier,1,{}
    for _,option in ipairs(c.options) do
        if Cards[option.id].rarity==1 then c.pair=true end
        if Cards[option.id].rarity==tier then table.insert(c.entries,option) end
    end
    self:go("chooseCard")
end

function Game:bookPage(delta)
    local c=self.choice
    if self.screen~="chooseCard" or not c or not c.book then return end
    c.page=math.max(1,math.min(math.ceil(#c.entries/c.pageSize),c.page+delta))
    self:go("chooseCard")
end

-- Compose the same partial selection for the board preview and the referee.
function Game:aimParams(id,square)
    if self.aim and id==self.run.gambits[self.aim] and self.aimFirst and id~="compass" then
        return self.aimFirst,(self.aimSecond or "")..square
    end
    return square,id=="G30" and self.aimChoice or nil
end

local multi={compass=true,council=true,ultimatum=true,wormhole=true}

function Game:useGambit(i,square,promo)
    if not self:canGambit() then return false end
    local r=self.run
    local id=r.gambits[i]
    if not id then return false end
    if not promo and id=="grimoire" then
        self:resetBoard()
        self.choice={index=i,book=true,options=Book.options(r),pageSize=18}
        self:bookTab(3)
        return true
    end
    if not promo and (id=="G19" or id=="G20" or id=="G30") then
        local options=G.options(r,i)
        if #options==0 then
            self:message(self:t("Nenhum gambito disponível para essa ação.","No eligible gambit for this action."))
            return false
        end
        self:resetBoard()
        self.choice={index=i,options=options,square=id=="G30" and square or nil}
        self:go("chooseCard")
        return true
    end
    if Effects.targets[id] and not square then
        local prev=self.aim
        self:resetBoard()
        if prev~=i then self.aim,self.aimChoice=i,promo end
        return true
    end
    if multi[id] and not promo then
        if self.aim~=i then
            self:resetBoard()
            self.aim=i
        end
        square,promo=self:aimParams(id,square)
    end
    if not Effects.canTarget(r,id,square,promo,i) then
        if id=="hammer" and Effects.hammerBlocked(r,square) then
            self:message(self:t("Após Terremoto, espere sua próxima vez.","After Earthquake, wait until your next turn."))
        elseif id=="quake" and Effects.printedQuake(r,i) and Effects.canTarget(r,id,square,promo) then
            self:message(self:t("A cópia exige 3 rodadas para repetir o dano.","The copy needs 3 rounds to repeat damage."))
        else
            self:message(self:t("Escolha um alvo válido.","Select a valid target."))
        end
        return false
    end
    if multi[id] and (not promo or id=="council" and #promo==2) then
        self.aimFirst,self.aimSecond=square,promo
        self.aimCache,self.notice=nil,nil
        return true
    end
    if id=="promote" and not promo then
        self.forced={index=i,square=square}
        self:go("promote")
        return true
    end
    if not self:chargeClock() then return false end
    if self.net then
        self:resetBoard()
        return self.net:card(i,square,promo)
    end
    if self:applyGambit(i,square,promo,love.math.random(0,1)) then return true end
    self:message(self:t("O gambito não teria efeito.","This gambit would have no effect."))
    return false
end

function Game:choosePromotion(p)
    local forced=self.forced
    if forced then
        self:go("battle")
        self.forced=nil
        return self:useGambit(forced.index,forced.square,p)
    end
    self:submit(self.promotion..p)
end

function Game:submit(move)
    if self.screen~="promote" and not self:canAct() then return end
    if not self:chargeClock() then return end
    self:resetBoard()
    if self.screen=="promote" then self:go("battle") end
    local e=self.run.effects
    local me=e.players[self.run.side]
    if me.preview==e.turn and not (me.forecast and me.forecast.turn==e.turn) then
        local result=T.preview(self.run,move)
        if result then
            result.turn=e.turn
            me.forecast=result
            if self.run.mode=="offline" then self:save() end
        end
        return
    end
    if self.net then self.net:move(move) else self:applyMove(move) end
end

function Game:target(square)
    local uci = self.targets[square]
    if not uci then return false end
    if #uci==5 then
        self.promotion = uci:sub(1,4)
        self.allowPawn=self.optional[square]
        self.drag=nil
        self:go("promote")
    else
        self:submit(uci)
    end
    return true
end

function Game:select(square)
    local r = self.run
    if not self:canAct() then return end
    if self.aim then
        if square then self:useGambit(self.aim,square,self.aimChoice) else self:resetBoard() end
        return
    end
    if self:target(square) then return end
    local old = self.selected
    self.selected,self.targets,self.optional,self.unsafe=nil,{},{},nil
    if old==square then return end
    for _,move in ipairs(r.board:legal(Effects.rules(r))) do
        if move:sub(1,2)==square then
            self.selected = square
            local to=move:sub(3,4)
            local prev=self.targets[to]
            if prev and #prev~=#move then self.optional[to]=true end
            if not prev or #move==5 then self.targets[to]=move end
        end
    end
    if self.selected then self.unsafe=T.danger(r,self.targets) end
end

function Game:networkStep(dt)
    local n = self.net
    n:update(dt)
    if self.screen == "queue" and (n.state == "playing" or n.state == "ended") then
        self:begin(self.onlineRun)
    end
    local r = self.run
    if not r or r.phase ~= "match" then return end
    if n.rejected then
        n.rejected=nil
        self:message(self:t("Ação inválida.","Invalid action."))
    end
    while self.received < #n.actions do
        self.received=self.received+1
        local action=n.actions[self.received]
        local ok
        if action.move then ok=self:applyMove(action.move)
        else ok=self:applyGambit(action.index,action.square,action.promo,action.coin) end
        if not ok then
            return self:finish(r.side=="w" and "b" or "w","disconnect")
        end
    end
    r.clocks.w,r.clocks.b=n.clocks.w,n.clocks.b
    for side,used in pairs(n.cold or {}) do
        if used then
            local p=r.effects.players[side]
            p.triggered=p.triggered or {}
            p.triggered.C19=1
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
    local active = self.screen=="battle" or self.screen=="promote" or self.screen=="chooseCard"
    local move
    if self.engine then move=self.engine:update(dt) end
    if r and active and r.mode~="online" then
        if self.engine.error then
            self:go("engineError")
            return
        end
        if not self:chargeClock() then return end
        if move and Effects.controller(r)~=r.side then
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
