-- Cada ramo termina em uma posição que o Stockfish entende como xadrez comum.
-- O motor só recebe lances já aprovados pelo árbitro Lua.
local function plan(board, rules)
    local branches = {}
    local function add(b, moves, first)
        local reverse = b.turn ~= board.turn
        local branch = {fen = b:fen(), moves = moves, first = first, reverse = reverse}
        if #moves == 0 then
            if not reverse then return end
            branch.terminal = b:inCheck() and 100000 or 0
        end
        branches[#branches + 1] = branch
    end

    local frozenReply = false
    for square, frozen in pairs(rules and rules.frozen or {}) do
        local p = board:piece(square)
        if frozen and p and (p:upper() == p) ~= (board.turn == "w") then frozenReply = true end
    end

    local function reply(b, first)
        -- A restrição na origem da jogada dupla não vale para o oponente.
        add(b, b:legal({frozen = rules and rules.frozen}), first)
    end

    local moves = board:legal(rules)
    if not frozenReply then add(board, moves) end
    if board.again then
        local passed = board:clone()
        if passed:pass() then reply(passed, "pass") end
    end
    for _, move in ipairs(moves) do
        if frozenReply or (rules and rules.again == move:sub(1, 2)) then
            local after = board:clone()
            assert(after:play(move, rules))
            if after.again then
                local second = after:legal(rules)
                if frozenReply then
                    for _, step in ipairs(second) do
                        local final = after:clone()
                        assert(final:play(step, rules))
                        reply(final, move)
                    end
                    assert(after:pass())
                else
                    -- A busca na raiz já inclui a opção de encerrar após o primeiro lance.
                    add(after, second, move)
                end
            end
            if frozenReply then reply(after, move) end
        end
    end
    return branches
end

return plan
