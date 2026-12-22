local Stages = require("src.stages")
local Chess = require("src.chess")

local Run = {}
Run.__index = Run

function Run.new(mode, game, rating, side)
    assert(mode == "online" or mode == "offline" or mode == "test")
    return setmetatable({
        ante = 1, game = game or 1, lives = 3, cash = 0, rerolls = 0,
        mode = mode, phase = "ready", level = rating, side = side or "w",
        moves = {}, san = {},
    }, Run)
end

function Run:rating()
    return self.level or Stages.ratings[self.ante][self.game]
end

function Run:begin(side)
    assert(self.phase == "ready" or self.phase == "shop")
    self.side = side or self.side
    self.phase, self.board, self.moves, self.san = "match", Chess.new(), {}, {}
    local seconds = Stages.seconds[self.game]
    self.clocks = {w = seconds, b = seconds}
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
    local side = self.board.turn
    self.clocks[side] = math.max(0, self.clocks[side] - seconds)
    if self.clocks[side] == 0 then
        local other = side == "w" and "b" or "w"
        return self.board:canMate(other) and other or "draw", "time"
    end
end

function Run:finish(result)
    assert(self.phase == "match")
    local outcome = result == "draw" and "draw" or result == self.side and "win" or "loss"
    self.phase = "ready"
    local reward = 0
    if self.mode == "test" then
        self.phase = "done"
    elseif outcome == "win" then
        reward = 5
        self.cash, self.rerolls = self.cash + reward, 0
        if self.game < #Stages.names then
            self.game, self.phase = self.game + 1, "shop"
        elseif self.ante < #Stages.ratings then
            self.ante, self.game, self.phase = self.ante + 1, 1, "shop"
        else
            self.phase = "won"
        end
    elseif outcome == "loss" then
        self.lives = self.lives - 1
        if self.lives == 0 then self.phase = "lost" end
    end
    return outcome, reward
end

function Run:price()
    return 5 + self.rerolls
end

-- Charge only after the store has actually supplied a new selection.
function Run:reroll(refresh)
    if self.phase ~= "shop" or self.cash < self:price() or not refresh or not refresh() then
        return false
    end
    self.cash, self.rerolls = self.cash - self:price(), self.rerolls + 1
    return true
end

function Run:snapshot()
    if self.mode == "test" or self.phase == "won" or self.phase == "lost" then return {} end
    local data = {mode = self.mode, ante = self.ante, game = self.game, phase = self.phase,
        cash = self.cash, lives = self.lives, rerolls = self.rerolls, side = self.side}
    if self.phase == "match" and self.mode == "offline" then
        data.w, data.b = self.clocks.w, self.clocks.b
        data.moves = table.concat(self.moves, " ")
    end
    return data
end

function Run.restore(data)
    if data.mode ~= "offline" and data.mode ~= "online" then return end
    if not Stages.valid(data.ante, data.game) or (data.side ~= "w" and data.side ~= "b") then return end
    if not data.lives or data.lives < 1 or data.lives > 3 or not data.cash or not data.rerolls then return end
    local r = Run.new(data.mode, data.game, nil, data.side)
    r.ante, r.cash, r.lives, r.rerolls = data.ante, data.cash, data.lives, data.rerolls
    if data.phase == "match" then
        r:begin()
        if data.mode == "online" then
            -- A terminated connection cannot be resumed against a live opponent.
            r:finish(r.side == "w" and "b" or "w")
            return r, "disconnect"
        end
        if not data.w or not data.b or not data.moves then return end
        local limit = Stages.seconds[r.game]
        if math.min(data.w, data.b) <= 0 or math.max(data.w, data.b) > limit then return end
        r.clocks.w, r.clocks.b = data.w, data.b
        for uci in data.moves:gmatch("%S+") do
            if not r:play(uci) then return end
        end
        if r.board:result() then return end
    elseif data.phase == "ready" or data.phase == "shop" then
        r.phase = data.phase
    else
        return
    end
    return r
end

return Run
