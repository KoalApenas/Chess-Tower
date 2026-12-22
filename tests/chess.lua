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
    print("OK chess: perft, SAN, FEN, regras, resultados e turnos especiais")
end
