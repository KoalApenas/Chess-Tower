local Chess = require("src.chess")

local function perft(b, depth)
    local moves = b:legal()
    if depth == 1 then return #moves end
    local total = 0
    for _, move in ipairs(moves) do
        local nextBoard = b:clone()
        assert(nextBoard:play(move))
        total = total + perft(nextBoard, depth - 1)
    end
    return total
end

local function play(board, uci, expected, rules)
    local ok, san = board:play(uci, rules)
    assert(ok, uci .. " rejected in " .. board:fen())
    if expected then assert(san == expected, uci .. " produced " .. san .. " instead of " .. expected) end
end

local function result(board, who, why, rules)
    local actual, reason = board:result(rules)
    assert(actual == who and reason == why, "Unexpected " .. tostring(reason) .. " in " .. board:fen())
end

local function specialMoves()
    local b = Chess.new()
    assert(not b:play("e2e5") and not b:play("d7d6") and not b:pass())
    assert(b:fen() == Chess.START)
    play(b, "e2e4", "e4")
    play(b, "a7a6", "a6")
    play(b, "e4e5", "e5")
    play(b, "d7d5", "d5")
    local expired = b:clone()
    play(expired, "a2a3")
    play(expired, "a6a5")
    assert(not expired:play("e5d6"))
    play(b, "e5d6", "exd6")
    assert(not b:piece("d5") and b:piece("d6") == "P")
    local pinned = Chess.new("4k3/8/8/r4pPK/8/8/8/8 w - f6 0 1")
    assert(not pinned:play("g5f6"))

    local castle = Chess.new("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
    local capture = castle:clone()
    play(capture, "a1a8", "Rxa8+")
    assert(capture.castling == "Kk")
    assert(not castle:play("e1g1", { frozen = { h1 = true } }))
    play(castle, "e1g1", "O-O")
    play(castle, "e8c8", "O-O-O")
    assert(castle:fen() == "2kr3r/8/8/8/8/8/8/R4RK1 w - - 2 2")
    assert(not Chess.new("4kr2/8/8/8/8/8/8/4K2R w K - 0 1"):play("e1g1"))

    local promotion = Chess.new("7k/P7/8/8/8/8/8/K7 w - - 0 1")
    assert(not promotion:play("a7a8") and not promotion:play("a7a8k"))
    for suffix, san in pairs({ q = "a8=Q+", r = "a8=R+", b = "a8=B", n = "a8=N" }) do
        local clone = promotion:clone()
        play(clone, "a7a8" .. suffix, san)
        assert(clone:piece("a8") == suffix:upper())
    end
    play(Chess.new("k7/8/8/8/8/8/8/1N2KN2 w - - 0 1"), "b1d2", "Nbd2")
    play(Chess.new("7k/8/8/8/8/1N6/8/1N2K3 w - - 0 1"), "b1d2", "N1d2")
    play(Chess.new("4k3/8/8/3N4/8/3N3N/8/4K3 w - - 0 1"), "d3f4", "Nd3f4")
end

local function outcomes()
    local b = Chess.new()
    play(b, "f2f3")
    play(b, "e7e5")
    play(b, "g2g4")
    play(b, "d8h4", "Qh4#")
    result(b, "b", "mate")
    assert(b:inCheck())
    result(Chess.new("7k/5K2/6Q1/8/8/8/8/8 b - - 0 1"), "draw", "stalemate")
    result(Chess.new("7k/8/8/8/8/8/8/KB6 b - - 0 1"), "draw", "material")
    result(Chess.new("7k/8/5b2/8/8/8/8/K1B5 b - - 0 1"), "draw", "material")
    local flag = Chess.new("7k/8/8/8/8/8/8/KNN5 b - - 0 1")
    assert(not flag:canMate("b") and flag:canMate("w"))
    local fifty = Chess.new("7k/8/8/8/8/8/8/KR6 w - - 99 50")
    play(fifty, "b1b2")
    result(fifty, "draw", "fifty")

    -- After e4 there is no pawn that can capture en passant, so the first
    -- occurrence must count even when later FENs lose the target square.
    local repeated = Chess.new()
    play(repeated, "e2e4")
    local original = repeated:clone()
    for i = 1, 2 do
        for _, move in ipairs({ "g8f6", "g1f3", "f6g8", "f3g1" }) do play(repeated, move) end
        if i == 1 then result(repeated, nil, nil) end
    end
    result(repeated, "draw", "repetition")
    assert(original.repetitions == 1)
    local ep = Chess.new("7k/8/8/8/3pP3/8/8/K7 b - e3 0 1")
    for _, move in ipairs({ "h8g8", "a1b1", "g8h8", "b1a1" }) do play(ep, move) end
    assert(ep.repetitions == 1)
end

local function modifiers()
    local b = Chess.new()
    local frozen = { frozen = { g1 = true } }
    assert(#b:legal(frozen) == 18 and not b:play("g1f3", frozen))
    result(b, nil, nil, frozen)
    play(b, "g1f3", "Nf3", { again = "g1" })
    assert(b.turn == "w" and b.again == "f3" and not b:play("e2e4"))
    for _, move in ipairs(b:legal()) do assert(move:sub(1, 2) == "f3") end
    local pass = b:clone()
    assert(pass:pass() and pass.turn == "b" and not pass:pass())
    play(b, "f3e5", "Ne5", { again = "f3" })
    assert(b.turn == "b" and not b.again)
    play(b, "b8c6", "Nc6", { again = "b8" })
    assert(b.turn == "b" and b.fullmove == 1 and b:pass() and b.fullmove == 2)
    local check = Chess.new("7k/8/8/8/8/8/8/KR6 w - - 0 1")
    play(check:clone(), "b1b8", "Rb8#", { frozen = { h8 = true } })
    play(check, "b1b8", "Rb8+", { again = "b1" })
    assert(check.turn == "b" and not check:pass())
    result(check, "w", "mate", { frozen = { h8 = true } })
    local capture = Chess.new("7k/8/8/8/8/5p2/8/K5N1 w - - 0 1")
    local rules = { again = "g1", frozen = { f3 = true } }
    play(capture, "g1f3", "Nxf3", rules)
    play(capture, "f3e5", "Ne5", rules)
    local ep = Chess.new("7k/8/8/8/3p4/8/4P3/K7 w - - 0 1")
    play(ep, "e2e4", "e4", { again = "e2" })
    assert(ep:pass())
    play(ep, "d4e3", "dxe3")
    local blocked = Chess.new("7k/8/8/4p3/8/8/4P3/K7 w - - 0 1")
    play(blocked, "e2e4", "e4", { again = "e2" })
    assert(blocked.turn == "b" and not blocked.again)
end

local function knightPawns()
    for _,id in ipairs({"pawnLeap","yin"}) do
        local rules = {[id]={e2=true,e7=true}}
        local b = Chess.new("7k/8/8/8/5r2/3p4/4P3/K7 w - - 0 1")
        assert(b:attacked("f4","w",rules) and not b:attacked("d3","w",rules))
        assert(not b:play("e2e3",rules) and not b:play("e2e4",rules) and not b:play("e2d3",rules))
        assert(b:moveInfo("e2f4",rules).capture=="f4")
        play(b:clone(),"e2d4","d4",rules)
        play(b,"e2f4","exf4",rules)
        assert(b:piece("f4")=="P" and not b.ep)

        b = Chess.new("k7/4p3/3P4/5R2/8/8/8/7K b - - 0 1")
        assert(b:attacked("f5","b",rules) and not b:attacked("d6","b",rules))
        assert(not b:play("e7e6",rules) and not b:play("e7e5",rules) and not b:play("e7d6",rules))
        play(b:clone(),"e7d5","d5",rules)
        play(b,"e7f5","exf5",rules)
        assert(b:piece("f5")=="p" and not b.ep)

        b = Chess.new("7k/8/8/3pP3/8/8/8/K7 w - d6 0 1")
        assert(b:moveInfo("e5d6") and not b:play("e5d6",{[id]={e5=true}}))
        b = Chess.new("k7/8/8/8/3Pp3/8/8/7K b - d3 0 1")
        assert(b:moveInfo("e4d3") and not b:play("e4d3",{[id]={e4=true}}))

        b = Chess.new("5r1k/8/4P3/8/8/8/8/K7 w - - 0 1")
        assert(not b:play("e6f8",{[id]={e6=true}}))
        play(b,"e6f8q","exf8=Q+",{[id]={e6=true}})
        assert(b:piece("f8")=="Q")
        b = Chess.new("k7/8/8/8/8/4p3/8/5R1K b - - 0 1")
        play(b,"e3f1q","exf1=Q+",{[id]={e3=true}})
        assert(b:piece("f1")=="q")

        local pinned = Chess.new("k3r3/8/8/8/8/8/4P3/4K3 w - - 0 1")
        assert(not pinned:play("e2f4",rules))
        rules.frozen={e2=true}
        assert(not Chess.new():play("e2f4",rules))
    end
end

local function gambits()
    local yang = {yang={d5=true}}
    local b = Chess.new("7k/8/8/3Np3/8/8/8/K7 w - e6 0 1")
    assert(b:attacked("c6","w",yang) and b:moveInfo("d5e6",yang).capture=="e5")
    play(b:clone(),"d5d6","Nd6",yang)
    play(b,"d5e6","Nxe6",yang)
    assert(not b:piece("e5") and b:piece("e6")=="N")

    local mistress = {mistress={d4=true}}
    b = Chess.new("7k/8/8/5p2/3P4/8/8/K7 w - - 0 1")
    assert(not b:moveInfo("d4f6",mistress).capture)
    local seen = {}
    for _,move in ipairs(b:legal(mistress)) do
        assert(not seen[move],"Duplicate move "..move)
        seen[move]=true
    end
    play(b:clone(),"d4d8q","d8=Q+",mistress)
    play(b,"d4f6","f6",mistress)
    assert(b:piece("f5")=="p" and not b.ep)
    local backward = Chess.new("7k/8/8/8/3P4/8/8/K7 w - - 0 1")
    play(backward,"d4d1","d1",mistress)
    assert(backward:piece("d1")=="P" and not backward:orthodoxReady())

    b = Chess.new("7k/8/8/8/p7/8/P7/R6K w - - 0 1")
    local ghost = {intangible={a2=true,a4=true}}
    assert(not b:play("a1a5") and not b:play("a1a2",ghost))
    play(b:clone(),"a1a4","Rxa4",ghost)
    play(b,"a1a5","Ra5",ghost)
    assert(b:piece("a2")=="P" and b:piece("a4")=="p")
end

local function passives()
    local both = {emperor={w=true},queenKnight={w=true}}
    local b = Chess.new("2k5/8/8/8/8/8/8/Q3K2R w K - 0 1")
    assert(b:moveInfo("e1g1",both).rookFrom=="h1")
    play(b:clone(),"e1g1","O-O",both)
    play(b:clone(),"e1e5","Ke5",both)
    play(b:clone(),"a1b3","Qb3",both)
    b:setPiece("h1",nil)
    b:refresh()
    assert(b.castling=="" and b.halfmove==0 and b.repetitions==1)
    assert(not b:moveInfo("e1g1",both).rookFrom)
    play(b,"e1g1","Kg1",both)
    assert(not b:piece("f1"))

    b = Chess.new("7k/8/7q/8/4K3/8/8/8 w - - 0 1")
    assert(b:moveInfo("e4f5") and not b:moveInfo("e4f5",{queenKnight={b=true}}))
    assert(b:moveInfo("e4e5") and not b:moveInfo("e4e5",{emperor={b=true}}))
    b = Chess.new("7k/8/8/5Q2/8/8/8/K7 w - - 0 1")
    local permanent = {queenKnight={w=true}}
    local temporary = {queenKnight={w=true},cavalier="w"}
    play(b:clone(),"f5f7","Qf7#",permanent)
    play(b,"f5f7","Qf7",temporary)
    assert(b:inCheck(permanent) and not b:inCheck())

    local rookMan = {rookMan={w=true},doubleKnight={w=true}}
    b = Chess.new("7k/8/8/8/8/5r2/8/K5N1 w - - 0 1")
    play(b,"g1f3","Nxf3",rookMan)
    assert(b:piece("f3")=="Q" and not b.again)
    b = Chess.new("7k/8/8/8/8/8/r7/K7 w - - 0 1")
    play(b,"a1a2","Kxa2",rookMan)
    assert(b:piece("a2")=="K")
    b = Chess.new("7k/8/8/3pP3/8/8/8/K7 w - d6 12 15")
    b:setPiece("d5",nil)
    b:refresh()
    assert(not b.ep and not b:play("e5d6") and b.turn=="w" and b.fullmove==15)
end

local function continuations()
    local rules = {doubleKnight={w=true}, extraPawn={w=true}}
    local b = Chess.new()
    play(b,"e2e4","e4",rules)
    assert(b.turn=="b" and not b.again and b.ep)
    b=Chess.new()
    play(b,"g1f3","Nf3",rules)
    assert(b.again=="f3" and b.againSame and b.againPawn)
    assert(not b:play("b1c3",rules))
    play(b:clone(),"f3e5","Ne5",rules)
    play(b,"e2e4","e4",rules)
    assert(b.turn=="b" and b.ep and not b.again)
    local boost = {doublePawn={w=true}}
    b = Chess.new()
    play(b,"e2e4","e4",boost)
    assert(not b:play("d2d4",boost) and not b.ep and b.pendingEp)
    local pass = b:clone()
    assert(pass:pass() and pass.ep and pass.turn=="b")
    play(b,"e4e5","e5",boost)
    assert(b.turn=="b" and not b.ep and not b.again)
    boost.yin={e2=true}
    b = Chess.new("7k/8/8/3p4/8/8/4P3/K7 w - - 0 1")
    play(b,"e2d4","d4",boost)
    assert(b.again and boost.yin.e2 and not boost.yin.d4)
    play(b,"d4f5","f5",Chess.shiftRules(boost,"e2d4"))
    assert(b.turn=="b" and not b.again)
end

return function()
    assert(not pcall(Chess.new, "8/8/8/8/8/8/8/8 w - - 0 1"))
    local start = Chess.new()
    assert(perft(start, 4) == 197281)
    assert(start:fen() == Chess.START)
    local kiwipete = Chess.new("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1")
    assert(perft(kiwipete, 3) == 97862)
    local endgame = Chess.new("8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1")
    assert(perft(endgame, 4) == 43238)
    specialMoves()
    outcomes()
    modifiers()
    knightPawns()
    gambits()
    passives()
    continuations()
    print("OK chess: perft, SAN, FEN, regras, resultados e turnos especiais")
end
