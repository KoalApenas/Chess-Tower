-- Public squares are algebraic, moves are UCI, pieces use FEN letters.
-- Internally a square is 10 * rank + file. Gaps keep rays from wrapping at the edges.
local Chess = {}
local Mov = require("src.movements")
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
Mov.setup(name,owner,kind,squares)

local empty = {}
local function at(map, pos)
    return map and map[name[pos]]
end

-- Change movement only. Promotion, rewards and extra moves still see a pawn.
local function movement(piece, pos, rules)
    if kind[piece] == "P" and (at(rules.pawnLeap, pos) or at(rules.yin, pos)) then return "N" end
    return kind[piece]
end

-- Turn-only movement privileges expire before the opponent replies. In
-- particular, a temporary knight jump does not keep giving check afterwards.
local function persistent(rules)
    if not rules then return empty end
    local queenKnight = rules.queenKnight
    if rules.cavalier then
        local side = opposite[rules.cavalier]
        queenKnight = {[side] = queenKnight and queenKnight[side]}
    end
    local result = {queenKnight = queenKnight, emperor = rules.emperor, frozen = rules.frozen,
        rookMan = rules.rookMan, extraPawn = rules.extraPawn, doublePawn = rules.doublePawn,
        doubleKnight = rules.doubleKnight, battery = rules.battery, phalanx = rules.phalanx}
    -- This snapshot describes the opponent's reply. shiftRules, used for
    -- continuations inside the current turn, keeps the original duration.
    local gate = rules.wormhole
    if gate and gate.left > 1 then
        result.wormhole = {a=gate.a, b=gate.b, left=gate.left-1}
    end
    if Mov.active(rules) then Mov.keep(result,rules) end
    return result
end
Chess.persistent = persistent

-- For looking ahead during a bonus move. The live match updates its own
-- piece marks after play() has accepted the first move.
function Chess.shiftRules(rules, move, info, side)
    local from, to = move:sub(1,2), move:sub(3,4)
    local updated
    for _,key in ipairs({"pawnLeap","yin","yang","mistress","intangible","frozen"}) do
        local map = rules[key]
        if map and (map[from] or map[to]) then
            if not updated then
                updated = {}
                for k,v in pairs(rules) do updated[k]=v end
            end
            updated[key]={}
            for square,on in pairs(map) do
                if square~=to then updated[key][square==from and to or square]=on end
            end
        end
    end
    if Mov.active(rules) then
        if not updated then
            updated={}
            for k,v in pairs(rules) do updated[k]=v end
        end
        Mov.shift(updated,rules,from,to,info,side)
    end
    -- An Ultimatum mark disappears when its piece moves, rather than
    -- following it. Castling, swaps and Twins can rescue two pieces.
    if rules.ultimatum then
        if not updated then
            updated={}
            for k,v in pairs(rules) do updated[k]=v end
        end
        local remaining
        for sq in pairs(rules.ultimatum) do
            if sq~=from and not (info and (sq==info.rookFrom or sq==info.twin or sq==info.capture
                or info.swap and sq==to)) then
                remaining=remaining or {}
                remaining[sq]=true
            end
        end
        updated.ultimatum=remaining
    end
    return updated or rules
end

local function attacked(cells, pos, side, rules, collect)
    rules = rules or empty
    local start = pos + (side == "w" and -10 or 10)
    if rules.phalanx and rules.phalanx[side] and Mov.phalanx(cells,start,side)
        and movement(cells[start],start,rules)=="P" then
        if collect then collect[start]=true else return true end
    end
    for from = start - 1, start + 1, 2 do
        local p = cells[from]
        if owner[p] == side and (movement(p, from, rules) == "P"
            or kind[p] == "N" and at(rules.yang, from)) then
            if collect then collect[from]=true else return true end
        end
    end
    for _, offset in ipairs(knight) do
        local from = pos + offset
        local p = cells[from]
        if owner[p] == side then
            local k = movement(p, from, rules)
            if k == "N" or k == "Q" and rules.queenKnight and rules.queenKnight[side] then
                if collect then collect[from]=true else return true end
            end
        end
    end
    for i, step in ipairs(rays) do
        local target = pos + step
        local battery = i<=4 and rules.battery and rules.battery[side]
        while name[target] do
            local p = cells[target]
            if owner[p] == side then
                local k = movement(p, target, rules)
                if k == "Q" or (k == "K" and (target == pos + step or rules.emperor and rules.emperor[side]))
                    or (k == "P" and at(rules.mistress, target))
                    or (i <= 4 and k == "R") or (i > 4 and k == "B") then
                    if collect then collect[target]=true else return true end
                end
            end
            if p then
                if not at(rules.intangible, target) then
                    if battery then
                        local gun=Mov.beyondScreen(cells,target,step)
                        if gun and owner[cells[gun]]==side and kind[cells[gun]]=="R" then
                            if collect then collect[gun]=true else return true end
                        end
                    end
                    break
                end
                battery=false
            end
            target = target + step
        end
    end
    if rules~=empty and Mov.attackCards(rules,side) then return Mov.attacked(cells,pos,side,rules,collect) end
    return false
end

function Chess:piece(square)
    return self.cells[index[square]]
end

function Chess:attacked(square, bySide, rules)
    return attacked(self.cells, assert(index[square]), bySide, rules)
end

function Chess:attackers(square, bySide, rules)
    local found,result={},{}
    attacked(self.cells, assert(index[square]), bySide, rules, found)
    for _,p in ipairs(squares) do
        if found[p] then result[#result+1]=name[p] end
    end
    return result
end

function Chess:inCheck(rules)
    return attacked(self.cells, self.kings[self.turn], opposite[self.turn], rules)
end

-- Some card effects can temporarily produce positions which ordinary UCI
-- chess cannot represent (for example promotion before the player's move).
function Chess:orthodoxReady()
    if self.halfmove > 32767 or self.fullmove > 50000 then return false end
    if attacked(self.cells, self.kings[opposite[self.turn]], self.turn) then return false end
    -- Stockfish 19 rejects surplus pieces unless each could be accounted
    -- for by a missing pawn. RookMan and the zombie effect can exceed this.
    local count = {}
    for square,p in pairs(self.cells) do
        count[p] = (count[p] or 0) + 1
        if kind[p]=="P" and (square < 20 or square > 80) then return false end
    end
    for _,piece in ipairs({"PNBRQ","pnbrq"}) do
        local budget = 8 - (count[piece:sub(1,1)] or 0)
        for i = 2, 5 do
            local n = count[piece:sub(i,i)] or 0
            budget = budget - math.max(0, n - (i==5 and 1 or 2))
        end
        if budget < 0 then return false end
    end
    return true
end

-- Use explicit side effects. A two-file king move need not be castling and a
-- pawn moving diagonally onto an empty square need not be en passant.
local function moveCells(cells, from, to, extra, dest, special)
    local p, taken, moved = cells[from], cells[to]
    if extra then
        moved, cells[extra] = cells[extra], nil
        if dest then cells[dest] = moved end
    end
    cells[from], cells[to] = nil, p
    if special then
        if Mov.swap(special) then cells[from]=taken end
        if special=="G34" then cells[to]=owner[p]=="w" and "Q" or "q" end
    end
    return taken, moved
end

-- Frozen pieces keep attacking their squares. They cannot move, even as a castling rook.
function Chess:legal(rules, describe)
    rules = rules or empty
    local moves, cells = {}, self.cells
    local side, enemy = self.turn, opposite[self.turn]
    local frozen = rules.frozen or empty
    local castle = castles[side]
    local info
    local seen = rules ~= empty and {} or nil
    -- Turn-only movement privileges never belong to the defending side.
    local defense = rules ~= empty and persistent(rules) or empty
    local extended = rules ~= empty and Mov.active(rules)
    local casualties=rules.ultimatum and {}

    -- A crossing uses the UCI destination of the exit. First enumerate
    -- ordinary legal entries and keep direct routes if both are available.
    local gate, entries = rules.wormhole
    if gate and gate.left>0 and not cells[index[gate.a]] and not cells[index[gate.b]] then
        entries={}
    end

    local function push(uci, to, extra, dest, special, via)
        if seen then
            if seen[uci] then return end
            seen[uci] = true
        end
        moves[#moves + 1] = uci
        if entries and not via and (name[to]==gate.a or name[to]==gate.b) then
            local origin=index[uci:sub(1,2)]
            local k=kind[cells[origin]]
            if k~="K" and k~="P" and not extra then
                local exit=name[to]==gate.a and gate.b or gate.a
                entries[#entries+1]={from=origin,to=index[exit],via=name[to],special=special}
            end
        end
        if describe == uci then
            info = {special=special}
            if via then info.portal,info.entry=true,via end
            if not self.again and rules.C21 and rules.C21[side] then
                info.outposts=Mov.outposts(cells,rules,side)
            end
            if rules.C31 and rules.C31[side] and kind[cells[index[uci:sub(1,2)]]]=="P"
                and math.floor(to/10)==(side=="w" and 6 or 3) then info.succession=true end
            if special and Mov.swap(special) then info.swap=true
            elseif special=="G32" then info.twin,info.twinTo=name[extra],name[dest]
            elseif special=="G34" then info.sacrifice=uci:sub(1,2)
            elseif dest then info.rookFrom,info.rookTo=name[extra],name[dest]
            else info.capture=cells[to] and name[to] or name[extra] end
        end
        return true
    end

    local function add(from, to, extra, dest, special, via)
        local p = cells[from]
        if extended and not via then
            if special~="G34" and (at(rules.G11,from) or special=="G24" and at(rules.G11,to)) then
                -- A wrapped diagonal travels one file for each rank.
                if math.abs(math.floor(from/10)-math.floor(to/10))>3
                    or special~="C32" and math.abs(from%10-to%10)>3 then return end
            end
            if kind[p]=="P" and from%10==to%10 then
                local dir=side=="w" and 1 or -1
                if (to-from)*dir>0 and Mov.curfew(rules,from) then return end
                if at(rules.G10,from) and math.floor(from/10)==(side=="w" and 2 or 7) and to==from+20*dir then return end
            end
            if not self.again and not special then
                if at(rules.G33,from) and (kind[p]=="B" or kind[p]=="R") then special="G33"
                elseif at(rules.G25,from) and kind[p]=="R" and not cells[to]
                    and math.abs(from%10-to%10)==7 and math.floor(from/10)==math.floor(to/10) then special="G25"
                elseif at(rules.G35,from) and (kind[p]=="B" or kind[p]=="N") and not cells[to]
                    and math.floor(to/10)==(side=="w" and 1 or 8) then special="G35" end
            end
            if special=="G32" then
                -- Each advance must be independently legal. A first check
                -- would hand over the turn before the twin can advance.
                cells[from],cells[to]=nil,p
                local illegal=attacked(cells,self.kings[side],enemy,defense)
                    or attacked(cells,self.kings[enemy],side,defense)
                cells[from],cells[to]=p,nil
                if illegal then return end
            end
        end
        local taken, moved = moveCells(cells, from, to, extra, dest, special)
        local king = kind[p] == "K" and to or self.kings[side]
        local safe = not attacked(cells, king, enemy, defense)
        local noCheck = special=="G34" or via
        local post=defense
        if safe and noCheck then
            -- Check at the final square, including discovered attacks and
            -- the moving bishop's permanent Widow mark.
            if at(rules.C23,from) then
                post=persistent(Chess.shiftRules(rules,name[from]..name[to],{special=special},side))
            end
            safe=not attacked(cells,self.kings[enemy],side,post)
        end
        if safe and casualties then
            -- Every move must be safe to hand off, even if the player
            -- declines a bonus move. An unmoved shielded piece expected
            -- to survive is deliberately omitted from rules.ultimatum.
            for sq in pairs(rules.ultimatum) do
                local pos=index[sq]
                if pos~=from and pos~=extra and (pos~=to or special=="G34") and cells[pos] then
                    casualties[pos],cells[pos]=cells[pos],nil
                end
            end
            safe=not attacked(cells,king,enemy,defense)
                and not (noCheck and attacked(cells,self.kings[enemy],side,post))
            for pos,letter in pairs(casualties) do cells[pos],casualties[pos]=letter,nil end
        end
        -- Capturing the first original bishop immediately arms its partner.
        -- A king may not end the capture on that new orthogonal attack.
        local bishops=rules.bishops
        if safe and bishops and bishops[name[to]]==enemy then
            for _,offset in ipairs({1,-1,10,-10}) do
                if bishops[name[king+offset]]==enemy and kind[cells[king+offset]]=="B"
                    and owner[cells[king+offset]]==enemy then safe=false break end
            end
        end
        cells[from], cells[to] = p, taken
        if extra then cells[extra] = moved end
        if dest then cells[dest] = nil end
        if not safe then return end

        local uci = name[from] .. name[to]
        if kind[p] == "P" and ((side == "w" and to > 80) or (side == "b" and to < 20)) then
            for _, promo in ipairs(promotions) do push(uci .. promo, to, extra, dest, special) end
        else
            local added=push(uci, to, extra, dest, special, via)
            if added and kind[p]=="P" and rules.C31 and rules.C31[side] and math.floor(to/10)==(side=="w" and 6 or 3)
                and special~="G32" and special~="G26" and special~="G03" and special~="C17" and special~="C33"
                and special~="phalanx" then
                for _,promo in ipairs(promotions) do push(uci..promo,to,extra,dest,"C31") end
            end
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
        if not attacked(cells, from + step, enemy, defense) then
            add(from, from + 2 * step, rook, from + step)
        end
    end

    for _, from in ipairs(squares) do
        local p = cells[from]
        local same = self.again == name[from]
        local allowed = not self.again or same and self.againSame or self.againPawn and kind[p] == "P"
        if owner[p] == side and allowed and (same or not frozen[name[from]]) then
            local k = movement(p, from, rules)
            if extended and (rules.G26 or rules.G32) then Mov.priority(self,rules,from,add) end
            if k == "P" or kind[p] == "N" and at(rules.yang, from) then
                local step = side == "w" and 10 or -10
                local nextPos = from + step
                local formation=rules.phalanx and rules.phalanx[side] and Mov.phalanx(cells,from,side)
                if formation and cells[nextPos] and canLand(nextPos) then
                    add(from,nextPos,nil,nil,"phalanx")
                end
                if name[nextPos] and (not cells[nextPos] or at(rules.intangible, nextPos)) then
                    if not cells[nextPos] then add(from, nextPos) end
                    local home = side == "w" and 2 or 7
                    if math.floor(from / 10) == home and not cells[nextPos + step] then
                        add(from, nextPos + step)
                    end
                end
                for to = nextPos - 1, nextPos + 1, 2 do
                    local ep = to == self.ep and not cells[to] and cells[to - step] == (side == "w" and "p" or "P")
                    if canLand(to) then
                        if cells[to] or ep then add(from, to, ep and to - step or nil)
                        elseif formation then add(from,to,nil,nil,"phalanx") end
                    end
                end
            end
            if k == "N" or k == "Q" and rules.queenKnight and rules.queenKnight[side] then
                for _, step in ipairs(knight) do
                    local to = from + step
                    if canLand(to) then add(from, to) end
                end
            end
            if k == "K" and from == castle.king and self.castling ~= "" and not self:inCheck(defense) then
                tryCastle(from, 1, castle.short)
                tryCastle(from, -1, castle.long)
            end
            if k ~= "N" and (k ~= "P" or at(rules.mistress, from)) then
                local single = k == "K" and not (rules.emperor and rules.emperor[side])
                for i = k == "B" and 5 or 1, k == "R" and 4 or 8 do
                    local step = rays[i]
                    local to = from + step
                    local battery = k=="R" and rules.battery and rules.battery[side]
                    while name[to] do
                        if canLand(to) then add(from, to) end
                        if single then break end
                        if cells[to] then
                            if not at(rules.intangible, to) then
                                if battery then
                                    local target=Mov.beyondScreen(cells,to,step)
                                    if target and canLand(target) then add(from,target,nil,nil,"battery") end
                                end
                                break
                            end
                            battery=false
                        end
                        to = to + step
                    end
                end
            end
            if extended then Mov.moves(self,rules,from,add,attacked) end
        end
    end
    if entries then
        for _,entry in ipairs(entries) do
            if not seen[name[entry.from]..name[entry.to]] then
                add(entry.from,entry.to,nil,nil,entry.special or "wormhole",entry.via)
            end
        end
    end
    return moves, info
end

function Chess:moveInfo(uci, rules)
    local _,info = self:legal(rules,uci)
    return info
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

-- Apply card transformations without advancing the turn. A Fischer shuffle may
-- temporarily leave the board without a king until all placements are done.
function Chess:setPiece(square, piece)
    local pos = assert(index[square], "Invalid square")
    assert(not piece or owner[piece], "Invalid piece")
    local old = self.cells[pos]
    if old == piece then return end
    if kind[old] == "K" and self.kings[owner[old]] == pos then self.kings[owner[old]] = nil end
    self.cells[pos] = piece
    if kind[piece] == "K" then self.kings[owner[piece]] = pos end
    if rights[pos] then self.castling = self.castling:gsub(rights[pos], "") end
    if self.ep and (pos == self.ep or pos == self.ep + (self.turn == "w" and -10 or 10)) then self.ep = nil end
    if self.pendingEp and (pos == self.pendingEp or pos == self.pendingEp + (self.turn == "w" and 10 or -10)) then
        self.pendingEp = nil
    end
    self.halfmove = 0
end

function Chess:refresh()
    assert(self.kings.w and self.kings.b, "Missing king")
    self.seen, self.repetitions = {}, 0
    if not self.again then record(self) end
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

local function notation(self, moves, from, to, promo, info)
    local k = kind[self.cells[from]]
    if info.portal then return k..info.entry..">"..name[to] end
    if info.rookFrom then return to > from and "O-O" or "O-O-O" end
    if info.swap then return k..name[from].."<>"..name[to] end
    if info.twin then return name[to].."/"..info.twinTo end
    if info.sacrifice then return name[to].."=Q" end
    local capture = info.capture
    local origin = name[from]
    local prefix = k
    if k == "P" then
        if info.special=="phalanx" and not capture then
            prefix = origin.."→"
        else
            prefix = capture and origin:sub(1, 1) or ""
        end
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
    self.again, self.pendingEp, self.againSame, self.againPawn = nil, nil, nil, nil
    record(self)
end

function Chess:pass()
    if not self.again then return false, "no_extra_move" end
    self.ep = self.pendingEp
    endTurn(self)
    return true
end

-- A whole-turn gambit consumes the en passant opportunity, without
-- pretending to be a second chess move or a castle.
function Chess:finishGambit()
    assert(not self.again)
    self.ep=nil
    endTurn(self)
end

function Chess:play(uci, rules)
    local moves, info = self:legal(rules, uci)
    if not info then return false, "illegal_move" end

    local origin, target, promo = uci:sub(1, 2), uci:sub(3, 4), uci:sub(5)
    local from, to = index[origin], index[target]
    local san = notation(self, moves, from, to, promo, info)
    local p = self.cells[from]
    local rookMan = info.capture and kind[p] ~= "K" and kind[self.cells[to]] == "R"
        and rules and rules.rookMan and rules.rookMan[self.turn]
    local extra = info.rookFrom or info.twin or info.capture ~= target and info.capture
    moveCells(self.cells, from, to, index[extra], index[info.rookTo or info.twinTo],info.special)
    if kind[p] == "K" then self.kings[self.turn] = to end
    if promo ~= "" then self.cells[to] = self.turn == "w" and promo:upper() or promo end
    if rookMan then self.cells[to] = self.turn == "w" and "Q" or "q" end
    if rights[from] then self.castling = self.castling:gsub(rights[from], "") end
    if rights[to] then self.castling = self.castling:gsub(rights[to], "") end
    if info.special=="G31" then self.castling=self.castling:gsub(self.turn=="w" and "[KQ]" or "[kq]","") end
    self.halfmove = (kind[p] == "P" or info.capture or info.sacrifice or info.special=="C22") and 0 or self.halfmove + 1
    local step = self.turn == "w" and 10 or -10
    local home = self.turn == "w" and 2 or 7
    self.ep = kind[p] == "P" and not info.special and math.floor(from/10) == home and to == from+2*step
        and not self.cells[from+step] and not info.capture and from+step or nil

    -- Only the first move may grant a continuation. Checks always transfer the turn.
    local shifted=rules and (Mov.active(rules) or rules.ultimatum) and Chess.shiftRules(rules,uci,info,self.turn)
    local nextTurn = persistent(shifted or rules)
    local check = attacked(self.cells, self.kings[opposite[self.turn]], self.turn, nextTurn)
    if not check and not self.again and rules and not info.portal and not Mov.ends(info.special) then
        self.againSame = not rookMan and (rules.again == origin
            or kind[p] == "P" and promo == "" and rules.doublePawn and rules.doublePawn[self.turn]
            or kind[p] == "N" and rules.doubleKnight and rules.doubleKnight[self.turn])
        self.againPawn = kind[p] ~= "P" and rules.extraPawn and rules.extraPawn[self.turn]
        if self.againSame or self.againPawn then
            self.again, self.pendingEp, self.ep = target, self.ep, nil
            if #self:legal(shifted or Chess.shiftRules(rules,uci)) > 0 then return true, san, info end
            self.ep = self.pendingEp
        end
    end
    endTurn(self)
    if check then san = san .. (#self:legal(nextTurn) == 0 and "#" or "+") end
    return true, san, info
end

-- A possible mate counts on flag fall, even if it cannot be forced.
function Chess:canMate(side, rules)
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
    if rules and rules.emperor and rules.emperor[side] and (knights + bishops > 0 or helpers) then return true end
    if knights > 0 then return knights + bishops >= 2 or helpers end
    return bishops > 0 and (pawnOrKnight or (light and dark))
end

function Chess:result(rules)
    if self.again then return nil end
    if #self:legal(rules) == 0 then
        if self:inCheck(rules) then return opposite[self.turn], "mate" end
        return "draw", "stalemate"
    end
    if not self:canMate("w",rules) and not self:canMate("b",rules) then return "draw", "material" end
    if self.repetitions >= 3 then return "draw", "repetition" end
    if self.halfmove >= 100 then return "draw", "fifty" end
    return nil
end

return Chess
