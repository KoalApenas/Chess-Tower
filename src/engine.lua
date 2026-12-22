local planTurn = require("src.engine_turn")
local Engine = {}
Engine.__index = Engine

function Engine.new(path)
    local root = love.filesystem.getSource()
    if love.filesystem.isFused() or root:lower():match("%.love$") then
        root = love.filesystem.getSourceBaseDirectory()
    end
    local self = setmetatable({
        status = "starting", commands = love.thread.newChannel(), output = love.thread.newChannel(),
        worker = love.thread.newThread("src/engine_worker.lua"), partial = "",
        deadline = love.timer.getTime() + 20,
    }, Engine)
    self.worker:start(self.commands, self.output, root, path or os.getenv("STOCKFISH_PATH"))
    return self
end

function Engine:close()
    if self.closed then return end
    self.closed = true
    self.job, self.running, self.answer = nil, nil, nil
    self.commands:push("quit")
    self.worker:wait()
    if not self.error then self.status = "ready" end
end

function Engine:_fail(reason)
    self.status, self.error = "error", reason
    self.commands:push("quit")
    self.job, self.running, self.answer = nil, nil, nil
end

function Engine:stop()
    if self.closed or self.error then return end
    self.job, self.answer, self.depth, self.score = nil, nil, nil, nil
    if self.running and not self.stopping then
        -- Após stop, UCI ainda envia bestmove. Só então outra busca pode começar.
        self.commands:push("stop")
        self.stopping = true
        self.deadline = love.timer.getTime() + 5
    end
    if self.initialized then self.status = "ready" end
end

function Engine:position(board, rating, rules)
    if self.closed or self.error then return end
    self:stop()
    local branches = planTurn(board, rules)
    if #branches == 0 then return end
    self.job = {branches = branches, rating = rating, index = 1, round = 1}
    if self.initialized then self.status = "thinking" end
end

local function strength(self, rating)
    local target = tonumber(rating)
    if target and target >= self.minElo then
        return "setoption name UCI_LimitStrength value true\nsetoption name UCI_Elo value "
            .. math.min(math.floor(target), self.maxElo)
    end
    return "setoption name UCI_LimitStrength value false\nsetoption name Skill Level value "
        .. (target and 0 or 20)
end

local function candidates(self, rating, moves)
    local target = tonumber(rating)
    if target and target < self.minElo and #moves > 2 then
        -- Abaixo do mínimo UCI, simule lapsos de atenção restringindo as opções.
        local chance = (1 - target / self.minElo) ^ 1.35
        if love.math.random() < chance then
            local a, b = love.math.random(#moves), love.math.random(#moves - 1)
            return {moves[a], moves[b >= a and b + 1 or b]}
        end
    end
    return moves
end

local function timeLimit(job)
    if not job.rating and #job.branches == 1 then return "infinite" end
    local budget = 300 * math.min(job.round, 10)
    if job.rating == "max" then
        budget = 1400
    elseif job.rating then
        budget = 260 + math.floor(job.rating / 5)
    end
    return "movetime " .. math.max(25, math.floor(budget / #job.branches))
end

local function record(job, move, score)
    if not job.best or score > job.best then job.best, job.move = score, move end
    job.index = job.index + 1
end

function Engine:_search()
    local job = self.job
    local branch = job.branches[job.index]
    while branch and branch.terminal do
        record(job, branch.first, branch.terminal)
        branch = job.branches[job.index]
    end
    if not branch then
        self.score = job.best
        if job.rating or not job.searched then
            if job.rating then self.answer = job.move end
            self.job, self.status = nil, "ready"
            return
        end
        -- Com várias continuações, repita a rodada com mais tempo por posição.
        job.index, job.round, job.best = 1, job.round + 1, nil
        return
    end
    if not job.searched then self.commands:push(strength(self, job.rating)) end
    job.searched = true
    self.running, self.currentScore, self.status = branch, nil, "thinking"
    if job.rating then self.deadline = love.timer.getTime() + 10 end
    local allowed = candidates(self, job.rating, branch.moves)
    self.commands:push("position fen " .. branch.fen .. "\ngo " .. timeLimit(job)
        .. " searchmoves " .. table.concat(allowed, " "))
end

local function parseScore(line)
    local cp = line:match(" score cp (%-?%d+)")
    if cp then return tonumber(cp) end
    local mate = tonumber(line:match(" score mate (%-?%d+)"))
    if mate then return mate > 0 and 100000 - mate or -100000 - mate end
end

function Engine:_line(line)
    if not self.initialized then
        local low, high = line:match("^option name UCI_Elo .* min (%d+) max (%d+)")
        if low then self.minElo, self.maxElo = tonumber(low), tonumber(high) end
        if line == "uciok" then
            if not self.minElo then return self:_fail("Stockfish sem suporte a UCI_Elo.") end
            self.deadline = love.timer.getTime() + 20
            self.commands:push("ucinewgame\nisready")
        elseif line == "readyok" then
            self.initialized, self.deadline, self.status = true, nil, "ready"
        end
        return
    end
    local branch = self.running
    if not branch then return end
    local best = line:match("^bestmove (%S+)")
    if best then
        self.running, self.deadline = nil, nil
        if self.stopping then self.stopping = false return end
        for _, move in ipairs(branch.moves) do
            if best == move then
                record(self.job, branch.first or best, self.currentScore or 0)
                return
            end
        end
        self:_fail("Lance inválido do Stockfish (" .. best .. ").")
    elseif not self.stopping and line:match("^info depth ") then
        self.depth = math.max(self.depth or 0, tonumber(line:match("^info depth (%d+)")) or 0)
        local score = parseScore(line)
        if score then
            self.currentScore = branch.reverse and -score or score
            if #self.job.branches == 1 then self.score = self.currentScore end
        end
    end
end

function Engine:update()
    if self.closed or self.error then return end
    while true do
        local data = self.output:pop()
        if not data then break end
        if type(data) == "table" then return self:_fail(data.error) end
        local buffer = self.partial .. data
        for line in buffer:gmatch("([^\n]*)\n") do
            self:_line(line:gsub("\r$", ""))
            if self.error then return end
        end
        self.partial = buffer:match("([^\n]*)$")
    end
    if self.deadline and love.timer.getTime() > self.deadline then
        return self:_fail("Stockfish não respondeu a tempo.")
    end
    if self.initialized and self.job and not self.running then self:_search() end
    local answer = self.answer
    self.answer = nil
    return answer
end

return Engine
