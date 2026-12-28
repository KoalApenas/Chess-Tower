local Stages = require("src.stages")
local Chess = require("src.chess")
local Shop = require("src.shop")
local Codec = require("src.codec")
local Cards = require("src.cards")
local Effects = require("src.effects")

local Run = setmetatable({}, {__index=Shop})
Run.__index = Run

function Run.new(mode, game, rating, side)
    assert(mode == "online" or mode == "offline" or mode == "test")
    return setmetatable({
        ante = 1, game = game or 1, lives = 3, cash = 4, rerolls = 0, dryPacks = 0,
        mode = mode, phase = "ready", level = rating, side = side or "w",
        moves = {}, san = {}, gambits = {}, jokers = {}, tokens = {},
        offers = {}, packs = {}, mail = {}, paid = {gambits={},jokers={}}, permanent = {},
        perks = {}, stamps = 0, pocket = 0,
    }, Run)
end

function Run:rating()
    return self.level or Stages.ratings[self.ante][self.game]
end

function Run:begin(side)
    if self.pack or (self.phase~="ready" and self.phase~="shop") then return false end
    self.side = side or self.side
    self.phase, self.board, self.moves, self.san = "match", Chess.new(), {}, {}
    self.effects,self.mail,self.resale=nil,{},nil
    self.thinking=nil
    local seconds = Stages.seconds[self.game]
    self.clocks = {w = seconds, b = seconds}
    return true
end

function Run:play(uci)
    if self.phase ~= "match" then return false end
    local ok, san = self.board:play(uci)
    if ok then
        self.moves[#self.moves + 1] = uci
        self.san[#self.san + 1] = san
    end
    return ok
end

function Run:tick(seconds)
    if self.phase ~= "match" or self.mode == "online" then return end
    local side = self.effects and Effects.controller(self) or self.board.turn
    if self.effects and self.effects.infinite and self.effects.infinite[side] then return end
    -- Measure time actually spent on the local clock, before card refunds.
    -- Use full turns so a double move cannot move the game into a later band.
    if self.effects and side==self.side and seconds>0 then
        local e=self.effects
        local band=e.turn<=20 and 1 or e.turn<=60 and 2 or 3
        self.thinking=self.thinking or {0,0,0}
        self.thinking[band]=self.thinking[band]+math.min(self.clocks[side],seconds)
    end
    self.clocks[side] = math.max(0, self.clocks[side] - seconds)
    if self.effects then require("src.passives").clock(self,side) end
    if self.clocks[side] == 0 then
        local other = side == "w" and "b" or "w"
        local rules = self.effects and Effects.rules(self)
        return self.board:canMate(other,rules) and other or "draw", "time"
    end
end

function Run:finish(result,reason)
    assert(self.phase == "match")
    if self.effects then require("src.gambits").expire(self,self.side,true) end
    local outcome = result == "draw" and "draw" or result == self.side and "win" or "loss"
    if self.mode=="test" then
        self.phase = "done"
        return outcome,0,{base=0,bonus=0,interest=0,sadist=0}
    end
    local bonus = outcome=="draw" and 1 or 0
    if outcome=="win" then
        bonus = reason=="time" and 2 or reason=="mate" and 3 or 0
    end
    local sadist = outcome=="loss" and self:has("sadist") and 7 or 0
    local interest = math.min(5,math.floor(self.cash/4))
    local breakdown = {base=self.game,bonus=bonus,interest=interest,sadist=sadist}
    local reward = self.game+bonus+interest+sadist
    self.cash = self.cash+reward
    if outcome=="loss" then self.lives = self.lives-1 end

    -- Each stage is played only once. Surviving the last stage clears the tower.
    if self.lives<=0 then
        self.phase="lost"
    elseif self.ante==#Stages.ratings and self.game==#Stages.names then
        self.phase="won"
    else
        self.game=self.game+1
        if self.game>#Stages.names then self.ante,self.game=self.ante+1,1 end
        self.phase="shop"
        local e=self.effects
        local me=e and e.players[self.side]
        self.pocket=self:has("C27") and reason~="disconnect" and not (e and e.infinite and e.infinite[self.side])
            and math.min(30,math.floor(self.clocks[self.side])) or 0
        if self:has("C16") and #self.gambits<=2 then self.lightPack=true end
        self:visit(me)
    end
    return outcome,reward,breakdown
end

local inventory = {"gambits","jokers","tokens","paid","permanent","tokenAnte","token","reserved","dryPacks",
    "pocket","stamps","lightPack","lastForgeAnte"}
local boardState = {"seen","repetitions","again","againPawn","againSame","pendingEp"}

function Run:snapshot()
    if self.mode == "test" or self.phase == "won" or self.phase == "lost" then return {} end
    local data = {mode = self.mode, ante = self.ante, game = self.game, phase = self.phase,
        cash = self.cash, lives = self.lives, rerolls = self.rerolls, side = self.side}
    local state = {mail=self.mail}
    for _,key in ipairs(inventory) do state[key]=self[key] end
    if self.phase=="shop" then
        state.offers,state.packs,state.pack=self.offers,self.packs,self.pack
        state.perks,state.resale=self.perks,self.resale
    elseif self.phase=="match" and self.mode=="offline" then
        data.w, data.b = self.clocks.w, self.clocks.b
        data.moves = table.concat(self.moves, " ")
        -- Card effects can change the position without a move. FEN records
        -- those changes, while the remaining fields restore a pending turn.
        if self.effects or self.board.again then
            state.fen,state.san,state.effects=self.board:fen(),self.san,self.effects
            state.thinking=self.thinking
            for _,key in ipairs(boardState) do state[key]=self.board[key] end
        end
    end
    if self.phase=="match" and self.mode=="online" and self.effects then
        state.temporary=self.effects.players[self.side].expiry
    end
    data.state = Codec.encode(state)
    return data
end

local function validList(list,group,limit)
    if type(list)~="table" or #list>limit then return false end
    local seen={}
    for _,id in ipairs(list) do
        if not Cards[id] or Cards[id].group~=group or (group~="gambits" and seen[id]) then return false end
        seen[id]=true
    end
    return true
end

-- A zero balance still identifies a paid card. Keep it until the shop
-- closes, including when the first pick was sold before saving.
local function validResale(r)
    local sales,p=r.resale,r.pack
    if not sales then return not (p and p.cap) end
    if type(sales.left)~="table" then return false end
    for i=1,#sales.left do
        local left=sales.left[i]
        if type(left)~="number" or left%1~=0 or left<0 or left>Cards.jokers3.price then return false end
    end
    local function validCap(cap)
        return type(cap)=="number" and cap%1==0 and cap>=1 and cap<=#sales.left
    end
    for _,group in ipairs({"gambits","jokers"}) do
        for slot,cap in pairs(sales[group]) do
            if not r[group][slot] or not validCap(cap) or r.paid[group][slot]<=0 then return false end
        end
    end
    return not p or not p.cap or (not p.reward and validCap(p.cap) and sales.left[p.cap]<=p.paid)
end

local function restore(data)
    if data.mode ~= "offline" and data.mode ~= "online" then return end
    if not Stages.valid(data.ante, data.game) or (data.side ~= "w" and data.side ~= "b") then return end
    if not data.lives or data.lives < 1 or data.lives > 3 or not data.cash or not data.rerolls then return end
    if data.cash<0 or data.rerolls<0 then return end
    local r = Run.new(data.mode, data.game, nil, data.side)
    r.ante, r.cash, r.lives, r.rerolls = data.ante, data.cash, data.lives, data.rerolls
    local s={}
    if data.state then
        s=Codec.decode(data.state)
        if not s or not validList(s.gambits,"gambits",data.phase=="match" and 6 or 5) or not validList(s.jokers,"jokers",5)
            or not validList(s.tokens,"tokens",4) then return end
        local families={}
        for _,id in ipairs(s.tokens) do
            local base=Cards[id].base
            if families[base] then return end
            families[base]=true
        end
        if s.mail~=nil then
            if type(s.mail)~="table" or #s.mail>2 then return end
            for i,id in pairs(s.mail) do
                if (i~=1 and i~=2) or (id~=false and (not Cards[id] or Cards[id].kind~="gambit")) then return end
            end
        end
        if #s.gambits>5 then
            local player=s.effects and s.effects.players[data.side]
            local expiry=data.mode=="online" and s.temporary or player and player.expiry
            local bonus=0
            for i=1,#s.gambits do
                if expiry and expiry[i]=="turn" and s.paid.gambits[i]==0 then bonus=bonus+1 end
            end
            if bonus<2 then return end
        end
        for _,key in ipairs(inventory) do r[key]=s[key] end
        r.dryPacks=r.dryPacks or 0
        r.stamps,r.pocket=s.stamps or 0,s.pocket or 0
        if r.stamps%1~=0 or r.stamps<0 or r.stamps>2
            or r.pocket%1~=0 or r.pocket<0 or r.pocket>30 then return end
        if r.dryPacks%1~=0 or r.dryPacks<0 or r.dryPacks>=r.legendaryInterval then return end
        local hold=r.reserved
        if hold then
            local card=Cards[hold.id]
            if not card or (card.kind~="gambit" and card.kind~="joker")
                or hold.slot%1~=0 or hold.slot<1 or hold.slot>2+r:tokenLevel("space")
                or (hold.discount and (hold.discount<0 or hold.discount%1~=0))
                or (data.phase=="shop" and s.offers[hold.slot]~=hold.id) then return end
        end
    end
    if data.phase == "match" then
        r:begin()
        r.mail=s.mail or {}
        if data.mode == "online" then
            -- A terminated connection cannot be resumed against a live opponent.
            if s.temporary then
                for i=#r.gambits,1,-1 do
                    if s.temporary[i] then
                        table.remove(r.gambits,i)
                        r:removeCost("gambits",i)
                    end
                end
            end
            r:finish(r.side == "w" and "b" or "w","disconnect")
            return r, "disconnect"
        end
        if not data.w or not data.b or not data.moves then return end
        if math.min(data.w,data.b)<=0 or math.max(data.w,data.b)==math.huge then return end
        if s.fen then
            r.board=Chess.new(s.fen)
            for _,key in ipairs(boardState) do r.board[key]=s[key] end
            r.san,r.effects=s.san,s.effects
            r.thinking=s.thinking
            for uci in data.moves:gmatch("%S+") do table.insert(r.moves,uci) end
            local me=r.effects and r.effects.players and r.effects.players[r.side]
            if me then
                me.gambits,me.jokers,me.cash,me.permanent=r.gambits,r.jokers,r.cash,r.permanent
            end
        else
            -- v0.1.1 saves and plain chess can be reconstructed from UCI.
            for uci in data.moves:gmatch("%S+") do
                if not r:play(uci) then return end
            end
            if r.board:result() then return end
        end
        r.clocks.w, r.clocks.b = data.w, data.b
    elseif data.phase == "ready" or data.phase == "shop" then
        r.phase = data.phase
        r.mail=s.mail or {}
        if r.phase=="shop" then
            if s.offers then
                r.offers,r.packs,r.pack=s.offers,s.packs,s.pack
                r.resale=s.resale
                if not validResale(r) then return end
                r.perks=s.perks or {}
                if type(r.perks)~="table" then return end
                local used=r.perks.counters or 0
                if used%1~=0 or used<0 or used>r:tokenLevel("counteroffer") then return end
                r:repairJokers()
            else
                r:visit()
            end
        end
    else
        return
    end
    return r
end

function Run.restore(data)
    local ok,r,reason=pcall(restore,data)
    if ok then return r,reason end
end

return Run
