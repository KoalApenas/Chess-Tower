local socket = require("socket")
local Stages = require("src.stages")
local Wire = require("src.net_wire")

local Network = {}
Network.__index = Network
local results = {w = true, b = true, draw = true}
local reasons = {
    mate = true, stalemate = true, material = true, repetition = true, fifty = true,
    time = true, resign = true, disconnect = true,
}

function Network:close()
    if self.tcp then self.tcp:close() end
    self.tcp, self.wire, self.pending = nil, nil, nil
end

local function fail(self, message)
    self:close()
    self.state, self.error = "error", message
    return self
end

function Network.new(host, port, name, ante, game)
    local self = setmetatable({
        state = "connecting", moves = {}, clocks = {w = 0, b = 0},
        idle = 0, heartbeat = 0,
    }, Network)
    host, port = Wire.address(host), tonumber(port)
    if not host or not port or port % 1 ~= 0 or port < 1 or port > 65535 then
        return fail(self, "Confira o IPv4 e a porta do servidor.")
    end
    if not Wire.validName(name) then return fail(self, "Use um nome de 1 a 24 caracteres.") end
    if not Stages.valid(ante, game) then return fail(self, "Ante ou jogo inválido.") end
    self.clocks.w, self.clocks.b = Stages.seconds[game], Stages.seconds[game]
    self.join = string.format("JOIN 1 %d %d %s", ante, game, name)
    self.tcp = socket.tcp()
    if not self.tcp then return fail(self, "Não foi possível abrir a conexão.") end
    self.tcp:settimeout(0)
    local connected, err = self.tcp:connect(host, port)
    if not connected and err ~= "timeout" then return fail(self, "Servidor indisponível.") end
    return self
end

local function turn(self)
    return #self.moves % 2 == 0 and "w" or "b"
end

function Network:move(uci)
    if not self.wire or self.state ~= "playing" or self.pending or self.resigning
        or self.side ~= turn(self) or not Wire.validMove(uci) then
        return false, "Lance indisponível."
    end
    self.pending = uci
    self.wire:queue(string.format("MOVE %d %s", #self.moves + 1, uci))
    return true
end

function Network:resign()
    if not self.wire or self.state ~= "playing" or self.resigning then
        return false, "Partida indisponível."
    end
    self.resigning = true
    self.wire:queue("RESIGN")
    self.wire:flush()
    return true
end

local function receive(self, line)
    self.idle = 0
    if line == "PONG" then return true end
    if self.state == "connecting" and line == "WAIT" then
        self.state = "waiting"
        return true
    end
    if self.state == "waiting" then
        local side, name = line:match("^BEGIN ([wb]) (.+)$")
        if not side or not Wire.validName(name) then return false end
        self.state, self.side, self.opponent = "playing", side, name
        return true
    end
    if self.state ~= "playing" then return false end
    if line == "INVALID" then
        self.pending = nil
        return true
    end
    local event, white, black = line:match("^(.-) (%d+) (%d+)$")
    if not event or #white > 6 or #black > 6 then return false end
    self.clocks.w, self.clocks.b = tonumber(white) / 1000, tonumber(black) / 1000
    if event == "CLOCK" then return true end
    local uci = event:match("^MOVE (.+)$")
    if Wire.validMove(uci) then
        self.moves[#self.moves + 1], self.pending = uci, nil
        return true
    end
    local winner, reason = event:match("^END (%a+) (%a+)$")
    if not results[winner] or not reasons[reason] then return false end
    self.state, self.result, self.reason = "ended", winner, reason
    return true
end

function Network:update(dt)
    if not self.tcp then return end
    self.idle = self.idle + dt
    if not self.wire then
        local _, writable = socket.select({}, {self.tcp}, 0)
        if #writable == 0 and self.idle < 8 then return end
        if not self.tcp:getpeername() then return fail(self, "Servidor indisponível.") end
        self.wire = Wire.new(self.tcp)
        self.wire:queue(self.join)
    end
    if self.state == "playing" then
        local side = turn(self)
        self.clocks[side] = math.max(0, self.clocks[side] - dt)
    end
    local alive = self.wire:read(function(line) return receive(self, line) end)
    if self.state == "ended" then return self:close() end
    self.heartbeat = self.heartbeat + dt
    if self.heartbeat >= 3 then
        self.heartbeat = 0
        self.wire:queue("PING")
    end
    if not alive or self.idle > 15 or not self.wire:flush() then
        fail(self, "Conexão perdida com o servidor.")
    end
end

return Network
