-- Isolate the opening from TCP series 1, stage 3. No edits to card effects.
local Run,E,Engine=require("src.run"),require("src.effects"),require("src.engine")
local Observe=require("observer")
local layout={
    {"quatro"}, {"sem_terremoto","quake"}, {"sem_virus","virus"},
    {"sem_zombie","zombie"}, {"sem_poderoso","strongVirus"},
    {"vacina"}, {"fenix"}, {"duas_marteladas","quake"},
    {"dano_sem_virus","virus"}, {"ordem_inversa"}, {"conversao_sem_lance"},
}
local function think(e,r)
    e:position(r.board,1800,E.rules(r))
    local t=love.timer.getTime()+18
    repeat
        local m=e:update()
        if m then return m end
        assert(not e.error and love.timer.getTime()<t,e.error or r.board:fen())
        if e.running then love.timer.sleep(.0004) end
    until false
end
local function trial(e,pace,side,row,opening,n)
    local id,skip=row[1],row[2]
    love.math.setRandomSeed(81000+n)
    local r=Run.new("test",2,1800,side)
    local enemy=side=="w" and "b" or "w"
    for _,card in ipairs({"strongVirus","zombie","quake","virus"}) do
        if card~=skip then assert(r:add(card)) end
    end
    if id=="duas_marteladas" then assert(r:add("hammer")) assert(r:add("hammer")) end
    if id=="dano_sem_virus" then assert(r:add("hammer")) end
    local opponent={jokers={},gambits={}}
    if id=="vacina" then opponent.permanent={d1={vaccine=true}} end
    if id=="fenix" then opponent.jokers={"phoenix"} end
    if opening=="remendo" then opponent.gambits={"G09"} end
    assert(r:begin(side))
    E.init(r,opponent,81000+n)
    local function tick(dt)
        pace:advance(dt)
        return r:tick(dt)
    end
    local center,queen,target="c7","d8","d8c8"
    if side=="b" then
        center,queen,target="c2","d1","d1c1"
        if opening=="remendo" then
            assert(not tick(.5))
            assert(E.use(r,1,"d1"))
        end
        assert(not tick(2))
        assert(E.play(r,opening=="remendo" and "a2a3" or opening))
    end
    local history={}
    local function cast(key,square)
        for i,c in ipairs(r.gambits) do
            if c==key then
                assert(not tick(.5))
                local ok=E.use(r,i,square,nil,0)
                history[#history+1]=key..(ok and "+" or "-")
                return
            end
        end
    end
    if id=="ordem_inversa" then cast("virus",queen) end
    cast("quake",center)
    if id=="duas_marteladas" then cast("hammer",queen) cast("hammer",queen) end
    if id=="dano_sem_virus" then cast("hammer",queen) end
    if id~="ordem_inversa" then cast("virus",queen) end
    local converted=r.board:piece(queen)==(side=="w" and "Q" or "q")
    local startFen=r.board:fen()
    local winner,why=E.result(r)
    local first,instant
    while not winner do
        assert(#r.moves<650)
        winner,why=tick(2)
        if not winner then
            local pick
            if not first then
                if id=="conversao_sem_lance" then
                    -- Courtesy turn: the attacker voluntarily develops a knight.
                    pick=side=="w" and "g1f3" or "g8f6"
                elseif converted and r.board:moveInfo(target,E.rules(r)) then
                    pick=target
                end
            end
            pick=pick or think(e,r)
            assert(E.play(r,pick),pick)
            winner,why=E.result(r)
            if not first then
                first=pick
                instant=winner==side and why=="mate"
                Observe.save(r,("v%03d"):format(n))
            end
        end
    end
    local result=r:finish(winner,why)
    print("TEST",n,id,side,opening,table.concat(history,","),converted and 1 or 0,
        first,instant and 1 or 0,result,why,#r.moves,startFen,table.concat(r.san," "))
end
return function()
    local e=Engine.new()
    local ch=e.commands
    e.commands={push=function(_,cmd)
        if cmd:find("go movetime ") then cmd=cmd:gsub("go movetime %d+","go nodes "..math.max(90,math.floor(600/#e.job.branches))) end
        ch:push(cmd)
    end}
    local clock=require("pace").new()
    print("fields","n","variant","side","opening","cards","converted","first","mate1","outcome","reason","plies","fen","san")
    local n=0
    local ok,err=xpcall(function()
        for _,case in ipairs(layout) do
            for _,opening in ipairs({"none","a2a3","e2e4","d2d4","g1f3","remendo"}) do
                n=n+1
                trial(e,clock,opening=="none" and "w" or "b",case,opening,n)
            end
        end
    end,debug.traceback)
    e:close()
    clock:report()
    assert(ok,err)
    print("TOTAL",n)
end
