-- Controlled openings followed by the actual UCI player on both sides.
-- These are paired probes of a mechanic, not estimators of human Elo.
local Run=require("src.run")
local E=require("src.effects")
local Engine=require("src.engine")
local Book=require("src.grimoire")
local function key(r,id,first)
    for _,o in ipairs(Book.options(r,first)) do if o.id==id then return o.key end end
    error(id)
end
local function play(r,list)
    for move in list:gmatch("%S+") do assert(E.play(r,move),move.." "..r.board:fen()) end
end
local function use(r,id,target,choice)
    for i,c in ipairs(r.gambits) do
        if c==id then assert(E.use(r,i,target,choice,0),id.." "..r.board:fen()) return end
    end
    error(id)
end
local function castling(r,on)
    play(r,"e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 e1g1")
    if on then
        assert(r.effects.players.w.triggered.tripleCrown)
        if r.game==2 then assert(#r.gambits==1) end
    end
end
local trials={
    {"press","quake",function(r,on)
        use(r,"quake","g7")
        play(r,"e2e4 g8f6")
        if on then
            if E.canTarget(r,"quake","g7") then use(r,"quake","g7")
            else use(r,"quake","b7") end
        end
    end},
    {"ultimatum","",function(r,on)
        play(r,"e2e4 e7e5 g1f3 g8f6")
        if on then use(r,"ultimatum","d8","f6") end
    end},
    {"council","phoenix C31",function(r,on)
        play(r,"d2d4 d7d5 e2e4 e7e6")
        if on then
            use(r,"council","d1","d2e2")
            assert(not r.effects.players.w.queenLost)
        end
    end},
    {"compass","",function(r,on)
        play(r,"e2e4 e7e5 g1f3 b8c6")
        if on then use(r,"compass","d5","r") end
    end},
    {"phoenix","sacrifice",function(r,on)
        play(r,"d2d4 d7d5 d1d3 e7e5 d3f5 c8f5 g2g3 b8c6")
        assert((r.board:piece("d1")=="Q")==on)
    end},
    {"grimoire","press",function(r,on)
        if on then
            use(r,"grimoire",nil,key(r,"poison",key(r,"freeze")))
            use(r,"poison","d8") use(r,"freeze","e7")
            assert(not r.effects.players.w.printNext)
        end
        play(r,"e2e4")
    end},
    {"tripleCrown","C03",castling,1},
    {"tripleCrown","C03",castling,2},
    {"tripleCrown","C03",castling,3},
    {"wormhole","C15",function(r,on)
        if on then use(r,"wormhole","c3","f5") play(r,"b1f5")
        else play(r,"b1c3") end
    end},
    {"battery","rookMan",function(r,on)
        if on then play(r,"a1a7") end
    end},
    {"phalanx","doublePawn",function(r,on)
        if on then play(r,"d2e3 e3e4") else play(r,"e2e4 pass") end
    end},
}
local value={Q=9,R=5,N=3,B=3,P=1,K=0}
local function material(b)
    local total=0
    for _,p in pairs(b.cells) do total=total+value[p:upper()]*(p==p:upper() and 1 or -1) end
    return total
end
local function trial(e,i,on,rating)
    local cfg=trials[i]
    love.math.setRandomSeed(5810+i+rating)
    local r=Run.new("offline",cfg[4] or (i-1)%3+1,rating)
    for id in cfg[2]:gmatch("%S+") do assert(r:add(id)) end
    if on then assert(r:add(cfg[1])) end
    assert(r:begin())
    E.init(r,nil,5810+i+rating)
    cfg[3](r,on)
    local start=r.board:fen()
    local before,clock,cash=material(r.board),r.clocks.w,r.cash
    local winner,reason=E.result(r)
    local after
    while not winner do
        assert(#r.moves<500)
        winner,reason=r:tick(3)
        if winner then break end
        e:position(r.board,r.board.turn=="w" and "max" or rating,E.rules(r))
        local deadline=love.timer.getTime()+30
        local action
        repeat
            action=e:update()
            assert(not e.error,e.error)
            assert(love.timer.getTime()<deadline,"timeout "..r.board:fen())
            if not action and e.running then love.timer.sleep(.0004) end
        until action
        assert(E.play(r,action),action.." "..r.board:fen())
        if not after then after=material(r.board) end
        winner,reason=E.result(r)
    end
    local phase=r.game
    r:finish(winner,reason)
    print(table.concat({"TRIAL",i,cfg[1],rating,on and "on" or "off",phase,before,after,clock,cash,
        winner,reason,#r.moves,start,table.concat(r.san," ")},"|"))
end
return function()
    local e=Engine.new()
    local channel=e.commands
    e.commands={push=function(_,s)
        if s:match("go movetime ") then
            local nodes=math.max(90,math.floor(3600/#e.job.branches))
            s=s:gsub("go movetime %d+","go nodes "..nodes)
        end
        channel:push(s)
    end}
    local ok,err=xpcall(function()
        for rating in (os.getenv("CT_LEVELS") or "1000 1800"):gmatch("%d+") do
            for i=tonumber(os.getenv("CT_FIRST")) or 1,tonumber(os.getenv("CT_LAST")) or #trials do
                for _,on in ipairs({false,true}) do trial(e,i,on,tonumber(rating)) end
            end
        end
    end,debug.traceback)
    e:close()
    assert(ok,err)
end
