local utf8 = require("utf8")
local Cards = require("src.cards")

-- Peers replay the same moves locally. Pawn captures differ from protocol 2.
local Wire = {version=3}

-- A fixed, bounded alphabet keeps a full build and UTF-8 name in one frame.
local letters="abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
local codes={}
for _,group in ipairs({"gambits","jokers"}) do
    for i,id in ipairs(Cards[group]) do codes[id]=letters:sub(i,i) end
end

function Wire.build(data)
    data=data or {}
    local parts={}
    for i,group in ipairs({"gambits","jokers"}) do
        local list={}
        for _,id in ipairs(data[group] or {}) do list[#list+1]=assert(codes[id]) end
        parts[i]=table.concat(list)
    end
    local flags={}
    for i=0,15 do
        local sq=string.char(97+i%8)..(1+math.floor(i/8))
        local m=(data.permanent or {})[sq] or {}
        flags[#flags+1]=(m.vaccine and 1 or 0)+(m.immunity and 2 or 0)
    end
    parts[3]=table.concat(flags)
    return table.concat(parts,".")
end

function Wire.readBuild(encoded)
    if not encoded then return end
    local g,j,flags=encoded:match("^(%a*)%.(%a*)%.([0-3]+)$")
    if not g or #g>5 or #j>5 or #flags~=16 then return end
    local data={gambits={},jokers={},permanent={}}
    local seen={}
    for group,items in pairs({gambits=g,jokers=j}) do
        for letter in items:gmatch(".") do
            local i=letters:find(letter,1,true)
            local id=Cards[group][i]
            if not id or (group=="jokers" and seen[id]) then return end
            seen[id]=true
            table.insert(data[group],id)
        end
    end
    for i=0,15 do
        local v=tonumber(flags:sub(i+1,i+1))
        if v>0 then
            local sq=string.char(97+i%8)..(1+math.floor(i/8))
            data.permanent[sq]={vaccine=v%2==1,immunity=v>=2}
        end
    end
    return data
end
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
