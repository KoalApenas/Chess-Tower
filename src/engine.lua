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
    self.planning, self.hint, self.badHint = nil, nil, nil
    self.commands:push("quit")
    self.worker:wait()
    if not self.error then self.status = "ready" end
end

function Engine:_fail(reason)
    self.status, self.error = "error", reason
    self.commands:push("quit")
    self.job, self.running, self.answer = nil, nil, nil
    self.planning, self.hint, self.badHint = nil, nil, nil
end

function Engine:stop()
    if self.closed or self.error then return end
    self.job, self.answer, self.depth, self.score = nil, nil, nil, nil
    self.planning, self.hint, self.badHint = nil, nil, nil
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
    -- Split large plans across frames. Cancelling the search also drops its
    -- coroutine, so it cannot overwrite the next position's suggestions.
    if self.initialized then self.status = "thinking" end
    local snapshot = board:clone()
    if not rating and not snapshot.again then
        local legal = snapshot:legal(rules)
        if #legal == 1 then
            self.hint = legal[1]
            if rules and rules.needBadHint then self.badHint = legal[1] end
        end
    end
    self.planning = coroutine.wrap(function()
        local start = love.timer.getTime()
        local branches = planTurn(snapshot, rules, function()
            if love.timer.getTime()-start > .002 then
                coroutine.yield()
                start = love.timer.getTime()
            end
        end,not rating)
        self.planning = nil
        if #branches == 0 then
            if self.initialized then self.status = "ready" end
            return
        end
        self.job = {branches=branches, rating=rating, index=1, round=1, scores={},
            needBadHint=not rating and rules and rules.needBadHint}
    end)
    self.planning()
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

-- Special powers can split a root move across several branches. Simulate
-- low-level lapses once on the bot's choices, never on the rival's replies.
local function limitRoot(self,job)
    if not tonumber(job.rating) or tonumber(job.rating)>=self.minElo then return end
    local moves,seen={},{}
    local function include(move)
        if not seen[move] then moves[#moves+1],seen[move]=move,true end
    end
    for _,branch in ipairs(job.branches) do
        if branch.first then include(branch.first)
        else for _,move in ipairs(branch.moves) do include(move) end end
    end
    local allowed=candidates(self,job.rating,moves)
    if allowed==moves then return end
    local chosen,branches={},{}
    for _,move in ipairs(allowed) do chosen[move]=true end
    -- Even a weak bot considers one concrete escape from a visible impact.
    -- It can still miss other lines or prefer a tactical move.
    local best,escape=0
    for _,branch in ipairs(job.branches) do
        if branch.rescue and branch.rescue>best then
            best,escape=branch.rescue,branch.first
        end
    end
    if escape then chosen[escape]=true end
    for _,branch in ipairs(job.branches) do
        if not branch.first then
            local subset={}
            for _,move in ipairs(branch.moves) do
                if chosen[move] then subset[#subset+1]=move end
            end
            branch.moves=subset
        end
        if chosen[branch.first] or not branch.first and #branch.moves>0 then
            branches[#branches+1]=branch
        end
    end
    job.branches=branches
end

local function timeLimit(job)
    if not job.rating and #job.branches == 1 then return "infinite" end
    local budget = 300 * math.min(job.round, 10)
    if job.rating == "max" then
        budget = 1400
    elseif job.rating then
        budget = 260 + math.floor(job.rating / 5)
    end
    return "movetime " .. math.max(8, math.floor(budget / #job.branches))
end

local function record(job, move, score)
    local branch = job.branches[job.index]
    if branch.paired then
        job.paired = score
    else
        if branch.guard then score = math.min(score,job.paired) end
        -- Keep the reported evaluation in Stockfish centipawns. The public
        -- danger influences only bot selection, never mate scores or hints.
        local rank=score
        if branch.rescue and math.abs(score)<90000 and branch.terminal~=0 then
            rank=rank+branch.rescue
        end
        if not job.rank or rank>job.rank then job.rank,job.best,job.move=rank,score,move end
        if not job.scores[move] or score > job.scores[move] then job.scores[move] = score end
    end
    job.index = job.index + 1
end

local function worst(scores, best)
    local candidate, value
    for move,score in pairs(scores) do
        if move~=best and move~="pass" and (not value or score<value) then
            candidate,value=move,score
        end
    end
    return candidate or best
end

function Engine:_search()
    local job = self.job
    if job.index==1 and job.round==1 then limitRoot(self,job) end
    local branch = job.branches[job.index]
    while branch and branch.terminal do
        record(job, branch.first, branch.terminal)
        branch = job.branches[job.index]
    end
    if not branch then
        self.score,self.hint = job.best,job.move
        if job.needBadHint then self.badHint=worst(job.scores,self.hint) end
        if job.rating or not job.searched then
            if job.rating then self.answer = job.move end
            self.job, self.status = nil, "ready"
            return
        end
        -- Com várias continuações, repita a rodada com mais tempo por posição.
        job.index, job.round, job.best, job.rank = 1, job.round + 1, nil, nil
        job.scores = {}
        return
    end
    if not job.searched then self.commands:push(strength(self, job.rating)) end
    job.searched = true
    self.running, self.currentScore, self.status = branch, nil, "thinking"
    if job.rating then self.deadline = love.timer.getTime() + 10 end
    local allowed = branch.moves
    local count = job.needBadHint and not branch.first and #allowed or 1
    if count~=self.multiPV then
        self.commands:push("setoption name MultiPV value "..count)
        self.multiPV=count
    end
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
            local rank = tonumber(line:match(" multipv (%d+)")) or 1
            local pv = line:match(" pv (%S+)")
            local job = self.job
            if rank == 1 then
                self.currentScore = branch.reverse and -score or score
                if job.needBadHint and not branch.first then
                    job.lines, job.top = {}, pv
                elseif #job.branches == 1 then
                    self.score, self.hint = self.currentScore, branch.first or pv
                    if job.needBadHint then self.badHint = self.hint end
                end
            end
            if job.lines and pv and not branch.first then
                job.lines[pv] = score
                -- Publish a complete MultiPV depth together. A partial update
                -- could otherwise show the old worst line as the new best.
                if rank == self.multiPV then
                    job.scores, job.lines = job.lines, nil
                    if #job.branches == 1 then
                        self.score, self.hint = self.currentScore, job.top
                        self.badHint = worst(job.scores, self.hint)
                    end
                end
            end
        end
    end
end

function Engine:update()
    if self.closed or self.error then return end
    if self.planning then self.planning() end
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
