local Run,Cards=require("src.run"),require("src.cards")

local function shop(mode,tier)
    local r=Run.new(mode)
    r.phase,r.cash="shop",100
    r:visit()
    r.odds=function()
        local weights={0,0,0,0}
        weights[tier]=10000
        return weights
    end
    return r
end

local function open(r)
    r.packs[1]="gambits3"
    assert(r:buy("packs",1))
    return r.pack.choices
end

local function variety()
    for _,mode in ipairs({"offline","online"}) do
        for tier=1,4 do
            for dry=0,9,9 do
                local r=shop(mode,tier)
                assert(r:add("falseBottom") and r:add("falseBottom2"))
                r.dryPacks=dry
                local seen,choices={},open(r)
                assert(#choices==6)
                for i,id in ipairs(choices) do
                    assert(not seen[id] and r:inMode(id))
                    assert(mode~="offline" or id~="G09")
                    local guarantee=i==6 and dry==9
                    assert(Cards[id].rarity==(guarantee and 4 or tier))
                    seen[id]=true
                end
                assert(r.dryPacks==((tier==4 or dry==9) and 0 or 1))
            end
        end
    end
end

local function limitedCatalog()
    local r=shop("offline",4)
    Cards.gambits={"freeze","pandemic","promote"}
    local choices=open(r)
    assert(choices[1]~=choices[2])
    for _,id in ipairs(choices) do assert(Cards[id].rarity==4) end
    assert(r:take(1) and r:take(2))
    open(r)
    assert(r:take(1) and r:take(2))
    assert(#r.gambits==4 and r.gambits[1]~=r.gambits[2] and r.gambits[3]~=r.gambits[4])

    Cards.gambits={"time","freeze","hammer","G01","G02"}
    r=shop("offline",1)
    r.lightPack=true
    choices=open(r)
    local used={}
    for _,id in ipairs(choices) do used[id]=true end
    assert(r:take(1) and r:sell("gambits",1))
    r=assert(Run.restore(r:snapshot()))
    assert(r:replaceChoice(2) and not used[r.pack.choices[2]])
end

return function()
    local state,catalog=love.math.getRandomState(),Cards.gambits
    love.math.setRandomSeed(27074)
    local ok,err=xpcall(function()
        variety()
        limitedCatalog()
    end,debug.traceback)
    Cards.gambits=catalog
    love.math.setRandomState(state)
    assert(ok,err)
    print("OK  Pacotes sem repetição, raridade esgotada, garantia, cópias e troca após salvar")
end
