-- Mirrored opening probes. For the comparison model the first fatality
-- converts immediately, with at most one per owner per two completed turns.
local E,Run,Chess=require("src.effects"),require("src.run"),require("src.chess")
local Infection=require("src.infection")
local warn=Infection.warn
-- Model the old immediate conversion only inside the private laboratory.
local function instant() return false end
local function limited(r,sq)
    local e=r.effects
    local letter=r.board:piece(sq)
    local attacker=letter:upper()==letter and "b" or "w"
    local p=e.players[attacker]
    if not p.flags.zombie then return false end
    if not p.lastConversion or e.turn>=p.lastConversion+2 then
        p.lastConversion=e.turn
        return false
    end
    e.marks[sq].hp=1
    return true
end

local function mirror(side,s)
    if side=="w" then return s end
    return (s:gsub("%d",function(n) return tostring(9-tonumber(n)) end))
end
local function trial(mode,line,attack,reply,bot,clock)
    local function flip(s) return mirror(attack,s) end
    local defend=attack=="w" and "b" or "w"
    local r=Run.new("offline",1,nil,attack)
    for _,id in ipairs({"strongVirus","zombie"}) do assert(r:add(id)) end
    if line=="quake" then assert(r:add("quake")) end
    assert(r:add(line=="area" and "pandemic" or "virus"))
    assert(r:begin(attack))
    local first=(line=="quake" and reply~="-") and defend or attack
    if first=="b" then r.board=Chess.new((Chess.START:gsub(" w "," b "))) end
    E.init(r,nil,713)
    local function play(move)
        clock:advance(.25)
        assert(not r:tick(.25))
        assert(E.play(r,move),move.." "..r.board:fen())
    end
    if line=="quake" then
        if reply~="-" then play(flip(reply)) end
        assert(E.use(r,1,flip("c7")))
    end
    assert(E.use(r,1,flip("d8")))
    if line~="quake" then play(flip("d2d4")) play(flip(reply)) end
    local invalid=r.board:clone()
    invalid.turn=defend
    local exposed=invalid:inCheck(E.rules(r))
    local snapshot=r:snapshot()
    local mates,promotions={},0
    local legal=r.board:legal(E.rules(r))
    table.sort(legal)
    for _,uci in ipairs(legal) do
        local child=assert(Run.restore(snapshot))
        assert(E.play(child,uci))
        local w,why=E.result(child)
        if w==attack and why=="mate" then
            mates[#mates+1]=uci
            if #uci==5 then promotions=promotions+1 end
        end
    end
    local function think()
        bot:position(r.board,1800,E.rules(r))
        local endTime=love.timer.getTime()+20
        repeat
            local move=bot:update()
            if move then return move end
            assert(not bot.error and love.timer.getTime()<endTime,bot.error or "timeout")
            if bot.running then love.timer.sleep(.0004) end
        until false
    end
    local responses,converted,pending="-",0,0
    if mode=="release" then
        assert(not exposed and #mates==0)
        local function check()
            local data=r:snapshot()
            local copy=assert(Run.restore(data))
            assert(copy.board:fen()==r.board:fen() and copy.effects.turn==r.effects.turn)
            assert(copy.clocks.w==r.clocks.w and copy.clocks.b==r.clocks.b)
            for sq,m in pairs(r.effects.marks) do
                local c=copy.effects.marks[sq]
                assert(m.pending==c.pending and m.zombie==c.zombie and m.virus==c.virus and m.hp==c.hp)
            end
            r=copy
        end
        check()
        -- Reach the first resolution, including a complete defensive turn.
        for i=1,3 do
            local move=i==1 and flip(line=="quake" and "d2d4" or "b1d2") or think()
            play(move)
            check()
            assert(not E.result(r),line.." "..table.concat(r.san," "))
        end
        assert(r.board.turn==defend)
        responses=#r.board:legal(E.rules(r))
        assert(responses>0)
        for _,m in pairs(r.effects.marks) do
            if m.zombie then converted=converted+1 end
            if m.pending then pending=pending+1 end
        end
        play(think())
        check()
    else
        if #mates==0 then
            local choice=flip(line=="quake" and "d2d4" or "b1d2")
            play(choice)
            responses=#r.board:legal(E.rules(r))
        else responses=0 end
        for _,m in pairs(r.effects.marks) do if m.zombie then converted=converted+1 end end
    end
    print("LINE",mode,line,attack,flip(reply),exposed and 1 or 0,#legal,#mates,
        #mates>0 and table.concat(mates,",") or "-",promotions,responses,converted,pending,
        #r.san>0 and table.concat(r.san," ") or "-")
end
return function()
    local bot=require("src.engine").new()
    local commands=bot.commands
    bot.commands={push=function(_,cmd)
        if cmd:find("go movetime ") then cmd=cmd:gsub("go movetime %d+","go nodes "..math.max(100,math.floor(600/#bot.job.branches))) end
        commands:push(cmd)
    end}
    local clock=require("pace").new()
    local ok,err=xpcall(function()
        print("fields","mode","line","attack","opening","kingExposed","legal","mateCount","mates","promotionMates","responses","zombies","pending","SAN")
        local openings=Chess.new():legal()
        table.sort(openings)
        assert(#openings==20)
        for _,mode in ipairs({"instant","limited","release"}) do
            Infection.warn=mode=="instant" and instant or mode=="limited" and limited or warn
            for _,side in ipairs({"w","b"}) do
                for _,line in ipairs({"quake","virus","area"}) do
                    if line=="quake" then trial(mode,line,side,"-",bot,clock) end
                    for _,uci in ipairs(openings) do
                        trial(mode,line,side,mirror("b",uci),bot,clock)
                    end
                end
            end
        end
    end,debug.traceback)
    Infection.warn=warn
    bot:close()
    clock:report()
    assert(ok,err)
end
