local utf8 = require("utf8")

local Wire = {}
Wire.__index = Wire

-- Numeric addresses keep DNS resolution out of the game's frame loop.
function Wire.address(host)
    if host == "localhost" then return "127.0.0.1" end
    if type(host) ~= "string" then return end
    local a, b, c, d = host:match("^(%d%d?%d?)%.(%d%d?%d?)%.(%d%d?%d?)%.(%d%d?%d?)$")
    if a and math.max(tonumber(a), tonumber(b), tonumber(c), tonumber(d)) <= 255 then
        return string.format("%d.%d.%d.%d", a, b, c, d)
    end
end

function Wire.validName(name)
    if type(name) ~= "string" or #name > 96 or not name:find("%S") then return false end
    local length = utf8.len(name)
    if not length or length > 24 then return false end
    for _, cp in utf8.codes(name) do
        if cp < 32 or (cp >= 127 and cp <= 159) or (cp >= 0x2028 and cp <= 0x202E)
            or (cp >= 0x2066 and cp <= 0x2069) or (cp >= 0xD800 and cp <= 0xDFFF)
            or cp > 0x10FFFF then return false end
    end
    return true
end

function Wire.validMove(move)
    return type(move) == "string" and move:match("^[a-h][1-8][a-h][1-8][qrbn]?$") ~= nil
end

function Wire.new(tcp)
    tcp:settimeout(0)
    tcp:setoption("tcp-nodelay", true)
    return setmetatable({tcp = tcp, input = "", output = ""}, Wire)
end

function Wire:queue(line)
    if #self.output > 4096 then
        self.overflow = true
        return
    end
    self.output = self.output .. line .. "\n"
end

function Wire:flush()
    if self.overflow then return false end
    if self.output == "" then return true end
    local sent, err, partial = self.tcp:send(self.output)
    self.output = self.output:sub((sent or partial or 0) + 1)
    return sent ~= nil or err == "timeout"
end

-- TCP can split a line across reads or deliver several lines with the final FIN.
function Wire:read(onLine)
    local data, err, partial = self.tcp:receive(1024)
    self.input = self.input .. (data or partial or "")
    while true do
        local i = self.input:find("\n", 1, true)
        if not i then break end
        if i > 192 or onLine(self.input:sub(1, i - 1)) == false then return false end
        self.input = self.input:sub(i + 1)
    end
    return #self.input < 192 and (err == nil or err == "timeout")
end

return Wire
