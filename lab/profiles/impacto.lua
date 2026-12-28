-- A paired, full-match experiment. Only the lab varies the rules of the probe.
-- All positions are mirrored by rank and piece color for the second game.
local Run,Chess,E,Engine=require("src.run"),require("src.chess"),require("src.effects"),require("src.engine")
local Pace=require("pace")
local values={P=1,N=3,B=3,R=5,Q=9,K=0}
local variants={control=true,warning=true,copy=true,hammer=true,release=true}
local variant=os.getenv("CT_IMPACT") or "release"
assert(variants[variant])
-- Restore one pre-release rule at a time inside this isolated process.
local printed,blocked=E.printedQuake,E.hammerBlocked
local function material(r,side)
    local v=0
    for _,p in pairs(r.board.cells) do
        if (p==p:upper())==(side=="w") then v=v+values[p:upper()] end
    end
    return v
end
local function mirror(sq)
    return sq:sub(1,1)..(9-tonumber(sq:sub(2)))
end
local function flip(fen)
    local rows={}
    for row in fen:match("^%S+"):gmatch("[^/]+") do
        table.insert(rows,1,(row:gsub("%a",function(p) return p:upper()==p and p:lower() or p:upper() end)))
    end
    return table.concat(rows,"/")..(fen:match(" w KQkq") and " b KQkq - 0 1" or " b - - 0 1")
end
local cases={
    {"c7","c7"},{"f7","f7"},{"sem_damas","c7"},{"dupla","c7","d8"},
    {"remendo","c7",nil,true},{"meio","c6"}
}
local middle="r1bq1rk1/1pp1bppp/p1np1n2/4p3/4P3/1BP2N2/PP1P1PPP/RNBQR1K1 w - - 0 9"
local function move(e,r,defender)
    local rules=E.rules(r)
    if variant=="control" then rules.quakeRisk=nil end
    e:position(r.board,defender and 2200 or 1800,rules)
    local stop=love.timer.getTime()+15
    repeat
        local answer=e:update()
        if answer then return answer end
        assert(not e.error,e.error)
        assert(love.timer.getTime()<stop,r.board:fen())
        if e.running then love.timer.sleep(.0004) end
    until false
end
local function game(e,clock,case,index,seed,side)
    love.math.setRandomSeed(seed)
    math.randomseed(seed)
    local defending=side=="w" and "b" or "w"
    local r=Run.new("test",2,2200,side)
    local function square(s) return side=="w" and s or mirror(s) end
    local center=square(case[2])
    local hammer=case[3] and square(case[3])
    local fen=case[1]=="meio" and middle or Chess.START
    if case[1]=="sem_damas" then fen=fen:gsub("[Qq]","1",2) end
    assert(r:add("press"))
    assert(r:add("quake",5))
    if hammer then assert(r:add("hammer",1)) end
    assert(r:begin(side))
    r.board=Chess.new(side=="w" and fen or flip(fen))
    E.init(r,{gambits=case[4] and {"G09","G09"} or {}},seed)
    local start=material(r,defending)
    local result,reason,early,delta,after
    local losses,firstCopy,hammerTurn,cards,replies=0,0,0,0,0
    local list={}
    local function action(id,target,choice)
        local hand=r.effects.players[r.board.turn].gambits
        for i,key in ipairs(hand) do
            if key==id then
                local old=material(r,defending)
                local ok=E.use(r,i,target,choice,0)
                if not ok then return false end
                local loss=old-material(r,defending)
                if r.board.turn==side then losses=losses+loss cards=cards+1 end
                list[#list+1]=id.."@"..target.."."..r.effects.turn.."-"..loss
                result,reason=E.result(r)
                return true
            end
        end
    end
    local turn=0
    while not result do
        assert(#r.moves<650)
        local attacker=r.board.turn==side
        if attacker then
            turn=turn+1
            if turn==1 then assert(action("quake",center))
            elseif not result and turn==((variant=="copy" or variant=="release") and 4 or 3) then
                if action("quake",center) then firstCopy=turn end
            end
            if not result and hammer and hammerTurn==0 then
                if r.board:piece(hammer) and action("hammer",hammer) then hammerTurn=turn end
            end
            if turn==3 then early,delta=losses,start-material(r,defending) end
            if turn==4 then after=losses end
        elseif case[4] and turn<=2 then
            action("G09",square("d8"))
        end
        if not result then
            local dt=2
            clock:advance(dt)
            result,reason=r:tick(dt)
            if not result then
                local uci
                if attacker and turn==1 and index~=6 then
                    uci=({"e2e4","d2d4","c2c4","g1f3","b1c3"})[seed%5+1]
                    if side=="b" then uci=mirror(uci:sub(1,2))..mirror(uci:sub(3,4)) end
                    if not r.board:moveInfo(uci,E.rules(r)) then uci=nil end
                end
                assert(E.play(r,uci or move(e,r,not attacker)))
                if not attacker then replies=replies+1 end
                result,reason=E.result(r)
            end
        end
    end
    local outcome=r:finish(result,reason)
    print("CASE",variant,case[1],seed,side,early or losses,delta or start-material(r,defending),
        after or losses,firstCopy,hammerTurn,cards,reason=="mate" and result==side and replies<2 and 1 or 0,outcome,reason,#r.moves,table.concat(list,","),table.concat(r.san," "))
end
return function()
    if variant~="release" and variant~="copy" then E.printedQuake=function() return false end end
    if variant~="release" and variant~="hammer" then E.hammerBlocked=function() return false end end
    local e=Engine.new()
    local channel=e.commands
    e.commands={push=function(_,cmd)
        if cmd:find("go movetime ") then
            cmd=cmd:gsub("go movetime %d+","go nodes "..math.max(90,math.floor(600/#e.job.branches)))
        end
        channel:push(cmd)
    end}
    local clock=Pace.new()
    print("fields","variant","scenario","seed","attacker","cards3","material3","cards4","copy","hammer","uses","mateBeforeReply2","outcome","reason","plies","actions","SAN")
    local ok,err=xpcall(function()
        for index,case in ipairs(cases) do
            for k=1,5 do
                for _,side in ipairs({"w","b"}) do
                    game(e,clock,case,index,26000+index*100+k,side)
                end
            end
        end
    end,debug.traceback)
    e:close()
    E.printedQuake,E.hammerBlocked=printed,blocked
    clock:report()
    assert(ok,err)
end
