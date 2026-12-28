-- After infection and d4, defend, then attempt a second infection on d8.
-- Complete the resulting games. A failed forced line says nothing about
-- other candidate moves, and each side uses only the specified cards.
local Run,E,Engine=require("src.run"),require("src.effects"),require("src.engine")
local function engineMove(bot,r)
    bot:position(r.board,1800,E.rules(r))
    local limit=love.timer.getTime()+18
    repeat
        local move=bot:update()
        assert(not bot.error and love.timer.getTime()<limit,bot.error or "timeout")
        if move then return move end
        if bot.running then love.timer.sleep(.0004) end
    until false
end
local function setup(attack,clock,card)
    local r=Run.new("test",2,1800,attack)
    for _,id in ipairs({"strongVirus","zombie","virus","virus"}) do assert(r:add(id)) end
    if attack=="b" then assert(r:add("quake")) end
    assert(r:begin(attack))
    E.init(r,{jokers={},gambits=card=="controlNone" and {} or {card}},26081)
    if attack=="w" then
        if clock then clock:advance(2.5) assert(not r:tick(2.5)) end
        assert(E.use(r,1,"d8"))
        assert(E.play(r,"d2d4"))
    end
    return r
end
local function game(bot,clock,side,opening,n,card)
    love.math.setRandomSeed(367000+n)
    local r=setup(side,clock,card)
    local used=card~="controlNone" and E.use(r,1,"d8") or false
    clock:advance(2) assert(not r:tick(2))
    assert(E.play(r,opening))
    local target="d8c8"
    if side=="b" then
        clock:advance(1) assert(not r:tick(1))
        assert(E.use(r,2,"c2") and E.use(r,1,"d1"))
        target="d1c1"
    end
    local reapplied=E.use(r,1,"d8")
    local converted=r.board:piece("d8")=="Q"
    local fen=r.board:fen()
    local w,why=E.result(r)
    local played,first,mate,escapes
    while not w do
        clock:advance(2)
        w,why=r:tick(2)
        if not w then
            local uci
            if not first and r.board:moveInfo(target,E.rules(r)) then uci=target end
            uci=uci or engineMove(bot,r)
            assert(E.play(r,uci))
            w,why=E.result(r)
            if not first then
                first=uci
                played=uci==target
                mate=played and w==side and why=="mate"
                escapes=table.concat(r.board:legal(E.rules(r)),",")
                require("observer").save(r,"defesa_"..side.."_"..opening)
            end
        end
    end
    local outcome=r:finish(w,why)
    print("LINE",card,used and 1 or 0,reapplied and 1 or 0,converted and 1 or 0,opening,first,played and 1 or 0,mate and 1 or 0,
        escapes~="" and escapes or "-",outcome,why,#r.moves,fen,table.concat(r.san," "))
end
return function()
    local bot=Engine.new()
    local ch=bot.commands
    bot.commands={push=function(_,cmd)
        if cmd:find("go movetime ") then cmd=cmd:gsub("go movetime %d+","go nodes "..math.max(90,math.floor(600/#bot.job.branches))) end
        ch:push(cmd)
    end}
    local clock=require("pace").new()
    print("fields","defender_card","used","reapplied","converted","defense","choice","candidate","mate","escapes","outcome","reason","plies","fen","SAN")
    local ok,err=xpcall(function()
        for _,card in ipairs({"dose","vaccine","G09"}) do
            for i,m in ipairs({"d7d5","e7e5"}) do game(bot,clock,"w",m,i,card) end
        end
    end,debug.traceback)
    bot:close()
    clock:report()
    assert(ok,err)
end
