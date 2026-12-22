local socket = require("socket")
local Network = require("src.network")
local Server = require("src.server")
local Host = require("src.host")
local Wire = require("src.net_wire")

local function waitUntil(ready, step)
    local timeout = love.timer.getTime() + 3
    while not ready() do
        assert(love.timer.getTime() < timeout, "Timeout em " .. debug.traceback())
        step()
        socket.sleep(0.001)
    end
end

local function testServer()
    local server = Server.new(0)
    local players, time = {}, 0
    local function player(ante, game, name)
        local p = Network.new("localhost", server.port, name, ante, game)
        players[#players + 1] = p
        return p
    end
    local function step()
        server:step(time)
        for _, p in ipairs(players) do
            p:update(0)
            assert(not p.error, p.error)
        end
    end
    local function wait(p, state)
        waitUntil(function() return p.state == state end, step)
    end
    local function move(p, uci)
        local old = #p.moves
        assert(p:move(uci))
        assert(p.pending == uci and old == #p.moves)
        waitUntil(function() return not p.pending end, step)
        assert(p.moves[old + 1] == uci)
    end
    local a = player(1, 1, "João A")
    local b = player(1, 2, "B")
    local c = player(2, 1, "C")
    wait(a, "waiting")
    wait(b, "waiting")
    wait(c, "waiting")
    local d = player(1, 1, "D")
    wait(a, "playing")
    wait(d, "playing")
    assert(a.opponent == "D" and d.opponent == "João A" and a.side == "w" and d.side == "b")
    assert(b.state == "waiting" and c.state == "waiting" and a.clocks.w == 600)
    assert(not d:move("e7e5"))
    d.wire:queue("MOVE 1 e2e4") -- spoofed turn
    a.wire:queue("MOVE 2 e2e4") -- stale or future ply
    assert(a:move("a2a5")) -- illegal move
    waitUntil(function() return not a.pending end, step)
    assert(#a.moves == 0 and #d.moves == 0)
    time = 3.25
    move(a, "f2f3")
    waitUntil(function() return #d.moves == 1 end, step)
    assert(d.clocks.w == 596.75 and d.clocks.b == 600)
    time = 4.5
    move(d, "e7e5")
    waitUntil(function() return #a.moves == 2 end, step)
    assert(a.clocks.w == 596.75 and a.clocks.b == 598.75)
    move(a, "g2g4")
    waitUntil(function() return #d.moves == 3 end, step)
    move(d, "d8h4")
    wait(a, "ended")
    wait(d, "ended")
    assert(a.result == "b" and d.result == "b" and d.reason == "mate")
    assert(table.concat(a.moves) == table.concat(d.moves))

    local e = player(1, 2, "E")
    wait(e, "playing")
    assert(e.clocks.w == 300 and e:resign())
    wait(b, "ended")
    wait(e, "ended")
    assert(b.result == "w" and e.reason == "resign")
    local f = player(2, 1, "F")
    wait(f, "playing")
    f:close()
    wait(c, "ended")
    assert(c.result == "w" and c.reason == "disconnect")

    local g = player(4, 3, "G")
    wait(g, "waiting")
    local h = player(4, 3, "H")
    wait(g, "playing")
    wait(h, "playing")
    assert(g.clocks.w == 120)
    time = time + 120
    wait(g, "ended")
    wait(h, "ended")
    assert(g.clocks.w == 0 and h.result == "b" and g.reason == "time")
    assert(#server.peers == 0)

    local i = player(2, 2, "I")
    wait(i, "waiting")
    for _ = 1, 9 do
        time = time + 3
        i:update(3)
        waitUntil(function() return i.idle == 0 end, step)
    end
    assert(i.state == "waiting")
    local j = player(2, 2, "J")
    wait(i, "playing")
    wait(j, "playing")
    for _ = 1, 2 do
        for index, uci in ipairs({"g1f3", "g8f6", "f3g1", "f6g8"}) do
            move(index % 2 == 1 and i or j, uci)
            waitUntil(function() return #i.moves == #j.moves end, step)
        end
    end
    wait(i, "ended")
    wait(j, "ended")
    assert(i.result == "draw" and j.reason == "repetition")

    local raw = assert(socket.connect("127.0.0.1", server.port))
    assert(raw:send("JOIN 1 4 2 Ma"))
    step()
    assert(#server.peers == 1 and not server.peers[1].ticket)
    assert(raw:send("ria\nPING\n"))
    waitUntil(function() return server.peers[1].ticket end, step)
    assert(server.peers[1].name == "Maria")
    assert(raw:send(string.rep("A", 193)))
    waitUntil(function() return #server.peers == 0 end, step)
    raw:close()
    server:close()
    local refused = Network.new("localhost", server.port, "K", 1, 1)
    refused:update(9)
    assert(refused.state == "error" and refused.error)
end

local function testHost()
    local host = Host.new(0)
    local function start(h)
        waitUntil(function() return h.state ~= "starting" end, function() h:update() end)
    end
    start(host)
    assert(host.state == "ready" and host.port > 0, host.error)
    local invalid = Host.new("invalid")
    assert(invalid.state == "error")
    invalid:close()
    local duplicate = Host.new(host.port)
    start(duplicate)
    assert(duplicate.state == "error" and duplicate.error)
    duplicate:close()
    local a = Network.new("127.0.0.1", host.port, "Norte", 3, 2)
    local b = Network.new("127.0.0.1", host.port, "Sul", 3, 2)
    waitUntil(function() return a.state == "playing" and b.state == "playing" end, function()
        a:update(0.001)
        b:update(0.001)
    end)
    assert(a.opponent == "Sul" and b.opponent == "Norte")
    a:close()
    b:close()
    host:close()
    assert(host.state == "closed")
    local again = Host.new(host.port)
    start(again)
    assert(again.state == "ready", again.error)
    again:close()
end

return function()
    assert(not Wire.validName("Ana\nPING") and not Wire.validName("\255"))
    assert(not Wire.validName(string.rep("á", 25)) and Wire.validName(string.rep("á", 24)))
    assert(Network.new("999.0.0.1", 32145, "X", 1, 1).state == "error")
    assert(Network.new("localhost", 32145, "Y", 5, 1).state == "error")
    testServer()
    testHost()
    print("OK  TCP, filas, lances, relógios, resultados e hospedagem")
end
