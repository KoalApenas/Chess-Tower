local utf8 = require("utf8")
local Run = require("src.run")
local Storage = {}
Storage.__index = Storage

local defaults = {
    name = "Viajante", language = "pt", theme = 1, volume = 60,
    window = 1, display = 1, resolution = 2, vsync = true, fps = 120,
    hints = true, animation = true, host = "127.0.0.1", port = 32145,
    win = 0, loss = 0, draw = 0, towers = 0, best = 0,
}

local function encode(fields)
    local lines = {}
    for key, value in pairs(fields) do
        local s = type(value)=="number" and string.format("%.17g",value) or tostring(value)
        assert(not s:find("[%c]"))
        lines[#lines + 1] = key .. "=" .. s .. "\n"
    end
    return table.concat(lines)
end

local function checksum(s)
    return love.data.encode("string", "hex", love.data.hash("sha256", s))
end

local numeric = {sequence=true, w=true, b=true, cash=true, lives=true, rerolls=true, ante=true, game=true}

local function read(path)
    local raw = love.filesystem.read(path)
    if not raw then return end
    local digest, body = raw:match("^(%x+)\n(.*)$")
    if not body or checksum(body) ~= digest then return end
    local data = {}
    for key, text in body:gmatch("(%a+)=([^\n]*)\n") do
        local t = type(defaults[key])
        if t == "boolean" then
            data[key] = text == "true"
        elseif t == "number" or numeric[key] then
            data[key] = tonumber(text)
        else
            data[key] = text
        end
    end
    if type(data.sequence) ~= "number" then return end
    return data
end

-- Alternate files. A truncated write leaves the last complete snapshot intact.
function Storage.open(prefix)
    local self = setmetatable({prefix = prefix or "tower", sequence = 0, prefs = {}}, Storage)
    local data, candidates = {}, {}
    for i = 0, 1 do
        local candidate = read(self.prefix .. i .. ".sav")
        if candidate then table.insert(candidates,candidate) end
    end
    table.sort(candidates,function(a,b) return a.sequence>b.sequence end)
    for _,candidate in ipairs(candidates) do
        local run,interrupted=Run.restore(candidate)
        if not candidate.mode or run then
            data,self.sequence=candidate,candidate.sequence
            self.run,self.interrupted=run,interrupted
            break
        end
    end
    for k, v in pairs(defaults) do
        self.prefs[k] = v
        if type(data[k]) == type(v) then self.prefs[k] = data[k] end
    end
    local p = self.prefs
    if not utf8.len(p.name) or p.name:match("^%s*$") then p.name = defaults.name end
    if p.theme < 1 or p.theme > 3 then p.theme = 1 end
    if self.interrupted then
        p.loss = p.loss + 1
        p.best = math.max(p.best,(data.ante-1)*3+data.game)
        if self.run.phase=="won" then p.towers=p.towers+1 end
        if self.run.phase=="lost" or self.run.phase=="won" then self.run=nil end
        self:save()
    elseif self.run and not data.state then
        -- Persist the first offers generated for a shop from an older save.
        self:save()
    end
    return self
end

function Storage:save()
    local data = self.run and self.run:snapshot() or {}
    for k in pairs(defaults) do data[k] = self.prefs[k] end
    data.sequence = self.sequence + 1
    local body = encode(data)
    local ok, why = love.filesystem.write(self.prefix .. (data.sequence % 2) .. ".sav", checksum(body) .. "\n" .. body)
    if ok then self.sequence = data.sequence end
    self.error = why
    return ok, why
end

return Storage
