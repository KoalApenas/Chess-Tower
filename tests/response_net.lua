-- Mirror five playtest positions. Compare the actual authority and both
-- clients after every accepted card and move, including a bonus knight turn.
local Run,Game=require("src.run"),require("src.game")
local Server,Network=require("src.server"),require("src.network")
local Danger=require("src.danger")
local E=require("src.effects")
local function player(port,name,deck)
    local r=Run.new("online")
    for id in deck:gmatch("%w+") do assert(r:add(id)) end
    return setmetatable({
        screen="queue",onlineRun=r,elapsed=0,
        prefs={name=name,win=0,draw=0,loss=0,best=0,towers=0},
        storage={save=function() return true end},
        go=function(self,screen) self.screen=screen end,
        t=function(_,s) return s end,message=function(_,s) assert(s~="Ação inválida.",s) end,
        engine={position=function() end,stop=function() end},
        net=Network.new("127.0.0.1",port,name,1,1,r)
    },{__index=Game})
end
local function trial(kind,flip)
    local server=Server.new(0)
    local t,ply=0,0
    local deck,other="press quake",""
    if kind=="promote" then deck="mistress"
    elseif kind=="virus" then deck,other="strongVirus zombie quake hammer virus","doubleKnight promote"
    elseif kind=="area" then deck,other="strongVirus zombie pandemic",""
    elseif kind=="cure" then deck,other="strongVirus zombie quake virus","dose" end
    local a=player(server.port,"A",flip and other or deck)
    local b
    local function wait(done)
        local stop=love.timer.getTime()+4
        while not done() do
            assert(love.timer.getTime()<stop,kind.." timeout at "..ply)
            server:step(t)
            if a.net then a:networkStep(0) end
            if b and b.net then b:networkStep(0) end
            love.timer.sleep(.0002)
        end
    end
    wait(function() return a.net.state=="waiting" end)
    b=player(server.port,"B",flip and deck or other)
    wait(function() return a.screen=="battle" and b.screen=="battle" end)
    local ref=assert(server.peers[1].match)
    local function square(s)
        return flip and s:gsub("%d",function(y) return tostring(9-y) end) or s
    end
    local function act(value,target,choice)
        local p=ref.board.turn=="w" and a or b
        t,ply=t+.25,ply+1
        if target then assert(p:useGambit(value,square(target),choice))
        else p:submit(square(value)) end
        assert(p.net.pending,kind.." submit "..ply)
        wait(function() return a.received==ply and b.received==ply end)
        local risk=Danger.scan(ref)
        for _,client in ipairs({a,b}) do
            local r=client.run
            assert(ref.board:fen()==r.board:fen() and ref.effects.turn==r.effects.turn)
            assert(ref.clocks.w==r.clocks.w and ref.clocks.b==r.clocks.b)
            local winner,why=E.result(r)
            local expected,reason=E.result(ref)
            assert(winner==expected and why==reason)
            local visible=Danger.scan(r)
            for sq,m in pairs(ref.effects.marks) do
                local mark=r.effects.marks[sq]
                assert(mark.hp==m.hp and visible[sq]==risk[sq])
                assert(mark.pending==m.pending and mark.virus==m.virus and mark.zombie==m.zombie)
            end
        end
    end
    if kind=="virus" then
        if not flip then act("h2h3") end
        act(1,"c7","q")
        act("g8f6") act("f6d5")
        act(1,"c7")
        -- In 0.2.5 the hammer removed the queen and the next capture mated.
        for _,r in ipairs({a.run,b.run,ref}) do
            assert(not E.use(r,1,square("d8")))
            assert(r.effects.marks[square("d8")].hp==1)
        end
        act(2,"c7")
        assert(ref.effects.marks[square("c7")].pending)
        assert(not ref.board:moveInfo(square("c7c8"),E.rules(ref)))
        act("a2a3") act("b7b6") act("g1f3")
        assert(ref.board:piece(square("c7"))==(flip and "q" or "Q"))
        assert(not E.result(ref) and ref.board:piece(square("d8")))
    else
        if flip then act("h7h6") end
        if kind=="area" then
            act(1,"d8") act("d2d4") act("d7d5")
            assert(ref.effects.marks[square("d8")].pending)
            act("b1d2") act("g8f6") act("e2e3")
            assert(ref.effects.marks[square("c8")].zombie)
            assert(not E.result(ref) and #ref.board:legal(E.rules(ref))>0)
        elseif kind=="cure" then
            act(1,"c7") act(1,"d8")
            assert(ref.effects.marks[square("d8")].pending)
            act("d2d4") act(1,"d8") act("g8f6") act("b1d2")
            assert(not ref.effects.marks[square("d8")].virus and not ref.effects.marks[square("d8")].pending)
            assert(not ref.effects.marks[square("d8")].zombie)
        elseif kind=="promote" then
            act(1,"a2") act("a2a7") act("c7c6") act("a7b8q")
            assert(ref.board:piece(square("b8"))==(flip and "q" or "Q"))
        else
            act(1,"c7")
            assert(Danger.scan(ref)[square("d8")])
            act("e2e4") act("c7c5") act("g1f3") act("d8a5")
            assert(not Danger.scan(ref)[square("a5")])
            for _,r in ipairs({a.run,b.run,ref}) do
                assert(not E.use(r,1,square("c7")))
                assert(E.canTarget(r,"quake",square("c7")))
            end
            act("f1e2") act("e7e6")
            act(1,"c7")
            assert(ref.board:piece(square("a5")) and not ref.board:piece(square("b8")))
        end
    end
    if a.net then a.net:close() end
    if b.net then b.net:close() end
    server:close()
end
return function()
    for _,kind in ipairs({"quake","virus","promote","area","cure"}) do
        for _,flip in ipairs({false,true}) do trial(kind,flip) end
    end
    print("OK  Terremoto, conversão, cura, Pandemia e promoção nas duas cores com dois clientes TCP e árbitro")
end
