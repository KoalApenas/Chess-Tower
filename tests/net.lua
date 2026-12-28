local socket = require("socket")
local Network = require("src.network")
local Server = require("src.server")
local Host = require("src.host")
local Wire = require("src.net_wire")
local Game = require("src.game")
local Run = require("src.run")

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

    local legacy=assert(socket.connect("127.0.0.1", server.port))
    assert(legacy:send("JOIN 7 4 2 "..Wire.build().." Legacy\n"))
    step()
    waitUntil(function() return #server.peers==0 end,step)
    legacy:close()
    local raw = assert(socket.connect("127.0.0.1", server.port))
    assert(raw:send("JOIN "..Wire.version.." 4 2 "..Wire.build().." Ma"))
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

-- Exercise both actual client reducers against the server. Advance a virtual
-- clock so the ten minute inactivity limit can be tested without sleeping.
local function cardMatch(expansion)
    local server=Server.new(0)
    local time=0
    local function client(name,ids)
        local r=Run.new("online")
        for _,id in ipairs(ids) do assert(r:add(id)) end
        if expansion and name=="Ana" then r.pocket=30 end
        local a=setmetatable({
            screen="queue",onlineRun=r,elapsed=0,
            prefs={name=name,win=0,draw=0,loss=0,best=0},
            storage={save=function() return true end},
            go=function(self,screen) self.screen=screen end,
            t=function(_,s) return s end,message=function() end,
            engine={position=function() end,stop=function() end},
            net=Network.new("localhost", server.port, name, 1, 1,r)
        },{__index=Game})
        return a
    end
    local legends=expansion=="legends"
    local a=client("Ana",legends and {"battery","phalanx","press","phoenix","tripleCrown",
        "grimoire","wormhole","ultimatum","council","compass"} or expansion and {"C27","C19","C35","G03","G30","G20","G35","G10"}
        or {"doublePawn","timeBoost","freeze","time4","time4","control","infinity"})
    local b
    local function step()
        server:step(time)
        if a.net then a:networkStep(0) end
        if b and b.net then b:networkStep(0) end
    end
    waitUntil(function() return a.net.state=="waiting" end,step)
    b=client("Bia",legends and {"time"} or expansion and {"G19","G35","G13"} or {"pawnLeap","fischer"})
    waitUntil(function() return a.screen=="battle" and b.screen=="battle" end,step)
    local function sync(n)
        waitUntil(function() return a.received==n and b.received==n end,step)
        assert(a.run.board:fen()==b.run.board:fen())
        assert(a.run.clocks.w==b.run.clocks.w and a.run.clocks.b==b.run.clocks.b)
    end
    sync(0)
    if legends then
        local book=require("src.grimoire")
        local function key(id,k)
            for _,o in ipairs(book.options(a.run,k)) do if o.id==id then return o.key end end
            error(id)
        end
        local function same(n)
            sync(n)
            local x,y=a.run.effects,b.run.effects
            assert(x.turn==y.turn and a.net.turn==a.run.board.turn)
            assert(table.concat(a.run.gambits)==table.concat(y.players.w.gambits))
            assert(x.players.w.cash==y.players.w.cash)
        end
        assert(b.net.loadout.jokers[5]=="tripleCrown" and b.net.loadout.gambits[1]=="grimoire")
        assert(a.net:card(1,nil,"9999"))
        waitUntil(function() return not a.net.pending end,step)
        assert(a.received==0 and #a.run.gambits==5)
        assert(a:useGambit(1,nil,key("time2",key("time")))) same(1)
        assert(#a.run.gambits==6 and a:useGambit(6)) same(2)
        assert(a.run.clocks.w==720 and not a.run.effects.players.w.printNext)
        assert(a:useGambit(1,"c3","f5")) same(3)
        a:submit("b1f5") same(4)
        assert(#a.run.gambits==3 and b.run.board:piece("f5")=="N")
        b:submit("a7a6") same(5)
        assert(a:useGambit(1,"b7","c7")) same(6)
        assert(b:canAct() and b.run.effects.marks.b7.ultimatum)
        b:submit("b7b6") same(7)
        assert(not a.run.board:piece("c7"))
        a:submit("d2d4") same(8)
        b:submit("h7h6") same(9)
        a:submit("e2e4") same(10)
        b:submit("g7g6") same(11)
        assert(a:useGambit(1,"d1","d2e2")) same(12)
        assert(b.run.board:piece("d2")=="B" and b.run.board:piece("e2")=="N")
        b:submit("a6a5") same(13)
        assert(a:useGambit(1,"b3","r")) same(14)
        assert(b:canAct() and not a.run.effects.wormhole)
        a.net:close() b.net:close() server:close()
        return
    end
    if expansion then
        assert(a.run.clocks.w==630 and b.net.loadout.gambits[4]=="G35")
        for _=1,62 do
            time=time+10
            a.net.wire:queue("PING")
            b.net.wire:queue("PING")
            for _=1,3 do step() end
        end
        waitUntil(function() return a.net.cold.w and b.net.cold.w end,step)
        assert(a.run.clocks.w==50 and b.run.effects.players.w.triggered.C19==1)
        assert(a.net:card(3,nil,"41"))
        waitUntil(function() return not a.net.pending end,step)
        assert(#a.run.gambits==5 and a.received==0)
        assert(a:useGambit(3,nil,"51")) sync(1)
        assert(a:useGambit(1,"e2")) sync(2)
        a:submit("e2d3") sync(3)
        assert(b:useGambit(1,nil,"2")) sync(4)
        assert(b:useGambit(1)) sync(5)
        b:submit("e7e5")
        assert(not b.net.pending and #b.run.moves==1)
        b:submit("e7e5") sync(6)
        assert(a:useGambit(1,"c2","G03")) sync(7)
        a:submit("c2b3") sync(8)
        for _,side in ipairs({"w","b"}) do
            local function deck(app) return table.concat(app.run.effects.players[side].gambits," ") end
            assert(deck(a)==deck(b) and a.run.effects.drawSeed==b.run.effects.drawSeed)
        end
        assert(a.run.effects.players.w.special.G03==2 and b.run.effects.players.w.special.G03==2)
        a.net:close() b.net:close() server:close()
        return
    end
    assert(a.run.clocks.w==660 and a.net.seed==b.net.seed and not b:canGambit())
    assert(a.net:card(1,"e2"))
    waitUntil(function() return not a.net.pending end,step)
    assert(#a.run.gambits==5 and a.received==0)
    assert(a:useGambit(1,"e7")) sync(1)
    assert(b.run.effects.marks.e7.frozen)
    assert(a:useGambit(1)) sync(2)
    assert(a:useGambit(1)) sync(3)
    assert(a.run.clocks.w==1140)
    assert(a:useGambit(1)) sync(4)
    a:submit("e2e3") sync(5)
    assert(a:canAct() and not a:canGambit() and a.run.board.again)
    a:submit("pass") sync(6)
    assert(a:canAct() and not a:canGambit() and a.net.turn=="b" and not b:canAct())
    time=time+2
    a:submit("e7e5")
    waitUntil(function() return not a.net.pending end,step)
    assert(a.received==6)
    a:submit("d7d5") sync(7)
    assert(a.run.clocks.w==1138 and b.run.clocks.b==600)
    assert(a:canGambit() and not b.run.effects.marks.e7.frozen)
    a:submit("a2a3") sync(8)
    a:submit("pass") sync(9)
    assert(b:useGambit(1,"d5")) sync(10)
    b:submit("d5d4")
    waitUntil(function() return not b.net.pending end,step)
    assert(b.received==10 and b.run.board:piece("d5")=="p")
    b:submit("d5e3") sync(11)
    assert(a.run.board:piece("e3")=="p" and not a.run.effects.marks.e3.pawnLeap)
    assert(a:useGambit(1)) sync(12)
    for _=1,59 do
        time=time+10
        a.net.wire:queue("PING")
        b.net.wire:queue("PING")
        for _=1,3 do step() end
    end
    assert(a.run.phase=="match" and a.run.clocks.w==1138 and b.run.effects.infinite.w)
    time=time+10
    waitUntil(function() return a.screen=="result" and b.screen=="result" end,step)
    assert(a.result.outcome=="loss" and b.result.reason=="time" and b.result.pay.bonus==2)
    server:close()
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
    cardMatch()
    cardMatch(true)
    cardMatch("legends")
    testHost()
    print("OK  TCP, filas, lances, relógios, resultados e hospedagem")
end
