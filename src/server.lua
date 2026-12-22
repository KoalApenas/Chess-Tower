local socket = require("socket")
local Chess = require("src.chess")
local Stages = require("src.stages")
local Wire = require("src.net_wire")

local Server = {}
Server.__index = Server
local other = {w = "b", b = "w"}
local now = love.timer.getTime

function Server.new(port, bind)
    bind = assert(Wire.address(bind or "127.0.0.1"), "Endereço IPv4 inválido.")
    port = port == nil and 32145 or tonumber(port)
    assert(port and port % 1 == 0 and port >= 0 and port <= 65535, "Porta inválida.")
    local listener = assert(socket.tcp())
    local ok, message = listener:bind(bind, port)
    if ok then ok, message = listener:listen(32) end
    if not ok then
        listener:close()
        error("Não foi possível abrir a porta " .. port .. " (" .. message .. ").")
    end
    listener:settimeout(0)
    local _, actualPort = listener:getsockname()
    return setmetatable({listener = listener, peers = {}, port = tonumber(actualPort)}, Server)
end

local function broadcast(match, event)
    local line = string.format("%s %d %d", event,
        math.ceil(match.clocks.w * 1000), math.ceil(match.clocks.b * 1000))
    match.w.wire:queue(line)
    match.b.wire:queue(line)
end

local function finish(match, winner, reason, time)
    broadcast(match, "END " .. winner .. " " .. reason)
    match.w.match, match.b.match = nil, nil
    match.w.finished, match.b.finished = time, time
end

local function drop(peer, time)
    if peer.match then finish(peer.match, other[peer.side], "disconnect", time) end
    peer.wire.tcp:close()
    peer.closed = true
end

local function pair(white, black, time)
    local seconds = Stages.seconds[white.game]
    local match = {
        w = white, b = black, clocks = {w = seconds, b = seconds},
        board = Chess.new(), ply = 0, last = time, sync = time,
    }
    white.ticket, black.ticket = nil, nil
    white.match, black.match = match, match
    white.side, black.side = "w", "b"
    white.wire:queue("BEGIN w " .. black.name)
    black.wire:queue("BEGIN b " .. white.name)
end

-- Both peers share this timestamp. Charge the elapsed interval once, before
-- accepting input, even if a move and a flag fall arrive on the same tick.
local function advance(match, time)
    if time <= match.last then return end
    local side, clocks = match.board.turn, match.clocks
    clocks[side] = math.max(0, clocks[side] - (time - match.last))
    match.last = time
    if clocks[side] <= 0 then
        local winner = other[side]
        finish(match, match.board:canMate(winner) and winner or "draw", "time", time)
    elseif time - match.sync >= 1 then
        broadcast(match, "CLOCK")
        match.sync = time
    end
end

local function handle(peer, line, time)
    if peer.finished then return true end
    if peer.credit < 1 then return false end
    peer.credit = peer.credit - 1
    peer.last = time
    if not peer.name then
        local ante, game, name = line:match("^JOIN 1 (%d) (%d) (.+)$")
        ante, game = tonumber(ante), tonumber(game)
        if not Stages.valid(ante, game) or not Wire.validName(name) then return false end
        peer.ticket, peer.game, peer.name = ante .. "/" .. game, game, name
        peer.wire:queue("WAIT")
        return true
    end
    if line == "PING" then
        peer.wire:queue("PONG")
        return true
    end
    local match = peer.match
    if not match then return false end
    if line == "RESIGN" then
        finish(match, other[peer.side], "resign", time)
        return true
    end
    local ply, uci = line:match("^MOVE (%d+) (.+)$")
    if not Wire.validMove(uci) then return false end
    if peer.side ~= match.board.turn or tonumber(ply) ~= match.ply + 1 or not match.board:play(uci) then
        peer.wire:queue("INVALID")
        return true
    end
    match.ply = match.ply + 1
    broadcast(match, "MOVE " .. uci)
    local result, reason = match.board:result()
    if result then finish(match, result, reason, time) end
    return true
end

function Server:step(time)
    time = time or now()
    for _ = 1, 8 do
        if #self.peers >= 64 then break end
        local tcp = self.listener:accept()
        if not tcp then break end
        self.peers[#self.peers + 1] = {wire = Wire.new(tcp), last = time, credit = 32}
    end
    local waiting = {}
    for _, peer in ipairs(self.peers) do
        if peer.match then advance(peer.match, time) end
        if not peer.finished then
            peer.credit = math.min(32, peer.credit + 8 * (time - (peer.tick or time)))
            peer.tick = time
            local alive = peer.wire:read(function(line) return handle(peer, line, time) end)
            if not alive or time - peer.last > (peer.name and 18 or 8) then
                drop(peer, time)
            elseif peer.ticket then
                local first = waiting[peer.ticket]
                if first then
                    waiting[peer.ticket] = nil
                    pair(first, peer, time)
                else
                    waiting[peer.ticket] = peer
                end
            end
        end
    end
    for i = #self.peers, 1, -1 do
        local peer = self.peers[i]
        if not peer.closed then
            local sent = peer.wire:flush()
            if not sent or (peer.finished and (peer.wire.output == "" or time - peer.finished > 2)) then
                drop(peer, time)
            end
        end
        if peer.closed then table.remove(self.peers, i) end
    end
end

function Server:close()
    for _, peer in ipairs(self.peers) do peer.wire.tcp:close() end
    self.peers = {}
    self.listener:close()
end

function Server.run(port, bind)
    local server = Server.new(port, bind)
    print(string.format("Chess Tower  %s:%d   Ctrl+C para encerrar", bind or "127.0.0.1", server.port))
    io.stdout:flush()
    while true do
        server:step()
        socket.sleep(0.005)
    end
end

return Server
