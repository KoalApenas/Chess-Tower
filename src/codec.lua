-- Small data-only format for tables, strings, finite numbers and booleans.
-- Length-prefixing keeps UTF-8 and embedded delimiters intact. Base64 makes
-- the result safe for the line-oriented save format.
local Codec = {}

function Codec.encode(data)
    local parts={}
    local function put(v,depth)
        assert(depth<32,"Nesting too deep")
        local kind=type(v)
        if kind=="table" then
            parts[#parts+1]="{"
            for key,value in pairs(v) do
                assert(type(key)=="string" or type(key)=="number")
                put(key,depth+1)
                put(value,depth+1)
            end
            parts[#parts+1]="}"
        elseif kind=="boolean" then
            parts[#parts+1]=v and "t" or "f"
        elseif kind=="number" then
            assert(math.abs(v)<math.huge)
            parts[#parts+1]=string.format("n%.17g;",v)
        else
            assert(kind=="string")
            parts[#parts+1]=#v..":"..v
        end
    end
    put(data,0)
    return love.data.encode("string","base64",table.concat(parts))
end

local function parse(encoded)
    assert(type(encoded)=="string" and #encoded<=8*1024*1024)
    local data=love.data.decode("string","base64",encoded)
    local pos=1
    local function read(depth)
        assert(depth<32 and pos<=#data)
        local tag=data:sub(pos,pos)
        pos=pos+1
        if tag=="{" then
            local t={}
            while data:sub(pos,pos)~="}" do
                local key=read(depth+1)
                assert((type(key)=="string" or type(key)=="number") and t[key]==nil)
                t[key]=read(depth+1)
            end
            pos=pos+1
            return t
        elseif tag=="t" or tag=="f" then
            return tag=="t"
        elseif tag=="n" then
            local stop=assert(data:find(";",pos,true))
            local n=assert(tonumber(data:sub(pos,stop-1)))
            assert(math.abs(n)<math.huge)
            pos=stop+1
            return n
        end
        local stop=assert(data:find(":",pos-1,true))
        local length=data:sub(pos-1,stop-1)
        assert(length:match("^%d+$"))
        local last=stop+tonumber(length)
        assert(last<=#data)
        pos=last+1
        return data:sub(stop+1,last)
    end
    local result=read(0)
    assert(pos==#data+1)
    return result
end

function Codec.decode(encoded)
    local ok,result=pcall(parse,encoded)
    if ok then return result end
    return nil
end

return Codec
