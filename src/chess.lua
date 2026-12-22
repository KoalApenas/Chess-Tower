-- Standard chess. Public squares are algebraic, moves are UCI, pieces use FEN letters.
-- Internally a square is 10 * rank + file. Gaps keep rays from wrapping at the edges.
local Chess = {}
Chess.__index = Chess
Chess.START = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

local name, index, squares = {}, {}, {}
for rank = 1, 8 do
    for file = 1, 8 do
        local pos = 10 * rank + file
        name[pos] = string.char(96 + file) .. rank
        index[name[pos]] = pos
        squares[#squares + 1] = pos
    end
end

local opposite = { w = "b", b = "w" }
local owner, kind = {}, {}
for letter in ("PNBRQK"):gmatch(".") do
    owner[letter], owner[letter:lower()] = "w", "b"
    kind[letter], kind[letter:lower()] = letter, letter
end
local knight = { -21, -19, -12, -8, 8, 12, 19, 21 }
local rays = { -10, -1, 1, 10, -11, -9, 9, 11 }
local promotions = { "q", "r", "b", "n" }
local castles = {
    w = { king = 15, rook = "R", short = "K", long = "Q" },
    b = { king = 85, rook = "r", short = "k", long = "q" },
}
local rights = { [11] = "Q", [15] = "[KQ]", [18] = "K", [81] = "q", [85] = "[kq]", [88] = "k" }

local function attacked(cells, pos, side)
    local pawn = side == "w" and "P" or "p"
    local start = pos + (side == "w" and -10 or 10)
    if cells[start - 1] == pawn or cells[start + 1] == pawn then return true end
    local horse = side == "w" and "N" or "n"
    for _, offset in ipairs(knight) do
        if cells[pos + offset] == horse then return true end
    end
    for i, step in ipairs(rays) do
        local target = pos + step
        while name[target] and not cells[target] do target = target + step end
        local p = cells[target]
        if owner[p] == side then
            local k = kind[p]
            if k == "Q" or (k == "K" and target == pos + step)
                or (i <= 4 and k == "R") or (i > 4 and k == "B") then
                return true
            end
        end
    end
    return false
end

function Chess:piece(square)
    return self.cells[index[square]]
end

function Chess:inCheck()
    return attacked(self.cells, self.kings[self.turn], opposite[self.turn])
end

-- The only moves that affect a third square are castling and en passant.
-- Return enough information to undo both while checking the king's safety.
local function moveCells(cells, from, to)
    local p, taken = cells[from], cells[to]
    local extra, dest, moved
    if kind[p] == "K" and math.abs(to - from) == 2 then
        extra = to > from and from + 3 or from - 4
        dest = (from + to) / 2
    elseif kind[p] == "P" and not taken and from % 10 ~= to % 10 then
        extra = to + (p == "P" and -10 or 10)
    end
    if extra then
        moved, cells[extra] = cells[extra], nil
        if dest then cells[dest] = moved end
    end
    cells[from], cells[to] = nil, p
    return taken, extra, dest, moved
end

-- Frozen pieces keep attacking their squares. They cannot move, even as a castling rook.
function Chess:legal(rules)
    local moves, cells = {}, self.cells
    local side, enemy = self.turn, opposite[self.turn]
    -- On a continuation this piece already moved. A frozen occupant it captured is gone.
    local frozen = not self.again and rules and rules.frozen or {}
    local castle = castles[side]

    local function add(from, to)
        local p = cells[from]
        local taken, extra, dest, moved = moveCells(cells, from, to)
        local king = kind[p] == "K" and to or self.kings[side]
        local safe = not attacked(cells, king, enemy)
        cells[from], cells[to] = p, taken
        if extra then cells[extra] = moved end
        if dest then cells[dest] = nil end
        if not safe then return end

        local uci = name[from] .. name[to]
        if kind[p] == "P" and (to < 20 or to > 80) then
            for _, promo in ipairs(promotions) do moves[#moves + 1] = uci .. promo end
        else
            moves[#moves + 1] = uci
        end
    end

    local function canLand(to)
        return name[to] and owner[cells[to]] ~= side and kind[cells[to]] ~= "K"
    end

    local function tryCastle(from, step, right)
        if not self.castling:find(right) then return end
        local rook = from + (step == 1 and 3 or -4)
        if cells[rook] ~= castle.rook or frozen[name[rook]] then return end
        for pos = from + step, rook - step, step do
            if cells[pos] then return end
        end
        if not attacked(cells, from + step, enemy) then add(from, from + 2 * step) end
    end

    for _, from in ipairs(squares) do
        local p = cells[from]
        if owner[p] == side and not frozen[name[from]] and (not self.again or self.again == name[from]) then
            local k = kind[p]
            if k == "P" then
                local step = side == "w" and 10 or -10
                local nextPos = from + step
                if name[nextPos] and not cells[nextPos] then
                    add(from, nextPos)
                    local home = side == "w" and 2 or 7
                    if math.floor(from / 10) == home and not cells[nextPos + step] then
                        add(from, nextPos + step)
                    end
                end
                for to = nextPos - 1, nextPos + 1, 2 do
                    local ep = to == self.ep and not cells[to] and cells[to - step] == (side == "w" and "p" or "P")
                    if canLand(to) and (cells[to] or ep) then add(from, to) end
                end
            elseif k == "N" then
                for _, step in ipairs(knight) do
                    if canLand(from + step) then add(from, from + step) end
                end
            else
                for i = k == "B" and 5 or 1, k == "R" and 4 or 8 do
                    local step = rays[i]
                    local to = from + step
                    while canLand(to) do
                        add(from, to)
                        if cells[to] or k == "K" then break end
                        to = to + step
                    end
                end
                if k == "K" and from == castle.king and self.castling ~= "" and not self:inCheck() then
                    tryCastle(from, 1, castle.short)
                    tryCastle(from, -1, castle.long)
                end
            end
        end
    end
    return moves
end

local function placement(cells)
    local rows = {}
    for rank = 8, 1, -1 do
        local row, empty = "", 0
        for file = 1, 8 do
            local p = cells[rank * 10 + file]
            if p then
                if empty > 0 then row, empty = row .. empty, 0 end
                row = row .. p
            else
                empty = empty + 1
            end
        end
        rows[#rows + 1] = empty > 0 and row .. empty or row
    end
    return table.concat(rows, "/")
end

local function position(self, ep)
    return table.concat({ placement(self.cells), self.turn,
        self.castling == "" and "-" or self.castling, name[ep] or "-" }, " ")
end

function Chess:fen()
    return position(self, self.ep) .. " " .. self.halfmove .. " " .. self.fullmove
end

local function record(self)
    -- An unreachable en passant target does not distinguish repeated positions.
    local ep
    if self.ep then
        for _, move in ipairs(self:legal()) do
            if move:sub(3, 4) == name[self.ep] and kind[self:piece(move:sub(1, 2))] == "P" then
                ep = self.ep
                break
            end
        end
    end
    local key = position(self, ep)
    self.repetitions = (self.seen[key] or 0) + 1
    self.seen[key] = self.repetitions
end

function Chess.new(fen)
    local self = setmetatable({ cells = {}, kings = {}, seen = {} }, Chess)
    local fields = {}
    for field in (fen or Chess.START):gmatch("%S+") do fields[#fields + 1] = field end
    assert(#fields == 4 or #fields == 6, "Invalid FEN field count")
    local rank = 8
    for row in (fields[1] .. "/"):gmatch("(.-)/") do
        local file = 1
        for p in row:gmatch(".") do
            if p:match("[1-8]") then
                file = file + tonumber(p)
            else
                assert(owner[p] and file <= 8, "Invalid FEN piece")
                local pos = rank * 10 + file
                self.cells[pos] = p
                if kind[p] == "K" then
                    assert(not self.kings[owner[p]], "Duplicate king")
                    self.kings[owner[p]] = pos
                end
                file = file + 1
            end
        end
        assert(file == 9, "Invalid FEN row")
        rank = rank - 1
    end
    assert(rank == 0 and self.kings.w and self.kings.b, "Invalid FEN board")
    self.turn = fields[2]
    assert(opposite[self.turn], "Invalid FEN side")
    self.castling = fields[3] == "-" and "" or fields[3]
    assert(self.castling:match("^K?Q?k?q?$"), "Invalid castling rights")
    self.ep = index[fields[4]]
    assert(fields[4] == "-" or fields[4]:match(self.turn == "w" and "^[a-h]6$" or "^[a-h]3$"), "Invalid en passant square")
    self.halfmove, self.fullmove = tonumber(fields[5] or 0), tonumber(fields[6] or 1)
    assert(self.halfmove and self.halfmove >= 0 and self.halfmove % 1 == 0
        and self.fullmove and self.fullmove >= 1 and self.fullmove % 1 == 0, "Invalid FEN counters")
    record(self)
    return self
end

function Chess:clone()
    local copy = setmetatable({}, Chess)
    for key, value in pairs(self) do
        if type(value) == "table" then
            copy[key] = {}
            for i, v in pairs(value) do copy[key][i] = v end
        else
            copy[key] = value
        end
    end
    return copy
end

local function notation(self, moves, from, to, promo)
    local k = kind[self.cells[from]]
    if k == "K" and math.abs(to - from) == 2 then return to > from and "O-O" or "O-O-O" end
    local capture = self.cells[to] or (k == "P" and from % 10 ~= to % 10)
    local origin = name[from]
    local prefix = k
    if k == "P" then
        prefix = capture and origin:sub(1, 1) or ""
    else
        local ambiguous, sameFile, sameRank = false, false, false
        for _, move in ipairs(moves) do
            local other = index[move:sub(1, 2)]
            if other ~= from and move:sub(3, 4) == name[to] and self.cells[other] == self.cells[from] then
                ambiguous = true
                if other % 10 == from % 10 then sameFile = true end
                if math.floor(other / 10) == math.floor(from / 10) then sameRank = true end
            end
        end
        if ambiguous then
            if not sameFile then prefix = prefix .. origin:sub(1, 1)
            elseif not sameRank then prefix = prefix .. origin:sub(2, 2)
            else prefix = prefix .. origin end
        end
    end
    return prefix .. (capture and "x" or "") .. name[to] .. (promo ~= "" and "=" .. promo:upper() or "")
end

local function endTurn(self)
    if self.turn == "b" then self.fullmove = self.fullmove + 1 end
    self.turn = opposite[self.turn]
    self.again, self.pendingEp = nil, nil
    record(self)
end

function Chess:pass()
    if not self.again then return false, "no_extra_move" end
    self.ep = self.pendingEp
    endTurn(self)
    return true
end

function Chess:play(uci, rules)
    local moves = self:legal(rules)
    local valid = false
    for _, move in ipairs(moves) do
        if move == uci then valid = true break end
    end
    if not valid then return false, "illegal_move" end

    local origin, target, promo = uci:sub(1, 2), uci:sub(3, 4), uci:sub(5)
    local from, to = index[origin], index[target]
    local san = notation(self, moves, from, to, promo)
    local p = self.cells[from]
    local capture = moveCells(self.cells, from, to)
    if kind[p] == "K" then self.kings[self.turn] = to end
    if promo ~= "" then self.cells[to] = self.turn == "w" and promo:upper() or promo end
    if rights[from] then self.castling = self.castling:gsub(rights[from], "") end
    if rights[to] then self.castling = self.castling:gsub(rights[to], "") end
    self.halfmove = (kind[p] == "P" or capture) and 0 or self.halfmove + 1
    self.ep = kind[p] == "P" and math.abs(from - to) == 20 and (from + to) / 2 or nil

    -- Only the first move may grant a continuation. Checks always transfer the turn.
    local check = attacked(self.cells, self.kings[opposite[self.turn]], self.turn)
    if not check and not self.again and rules and rules.again == origin then
        self.again, self.pendingEp, self.ep = target, self.ep, nil
        if #self:legal(rules) > 0 then return true, san end
        self.ep = self.pendingEp
    end
    endTurn(self)
    if check then san = san .. (#self:legal(rules) == 0 and "#" or "+") end
    return true, san
end

-- A possible mate counts on flag fall, even if it cannot be forced.
function Chess:canMate(side)
    local knights, bishops, helpers = 0, 0, false
    local light, dark, pawnOrKnight = false, false, false
    for pos, p in pairs(self.cells) do
        local k = kind[p]
        if owner[p] == side then
            if k == "Q" or k == "R" or k == "P" then return true end
            if k == "N" then knights = knights + 1 end
            if k == "B" then bishops = bishops + 1 end
        elseif k ~= "K" and k ~= "Q" then
            helpers = true
        end
        if k == "B" then
            if (math.floor(pos / 10) + pos % 10) % 2 == 0 then dark = true else light = true end
        elseif k == "P" or k == "N" then
            pawnOrKnight = true
        end
    end
    if knights > 0 then return knights + bishops >= 2 or helpers end
    return bishops > 0 and (pawnOrKnight or (light and dark))
end

function Chess:result(rules)
    if self.again then return nil end
    if #self:legal(rules) == 0 then
        if self:inCheck() then return opposite[self.turn], "mate" end
        return "draw", "stalemate"
    end
    if not self:canMate("w") and not self:canMate("b") then return "draw", "material" end
    if self.repetitions >= 3 then return "draw", "repetition" end
    if self.halfmove >= 100 then return "draw", "fifty" end
    return nil
end

return Chess
