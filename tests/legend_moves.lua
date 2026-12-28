local Chess=require("src.chess")
local plan=require("src.engine_turn")

local function position(pieces,turn,castle,ep)
    local b=Chess.new("4k3/8/8/8/8/8/8/4K3 "..(turn or "w").." - - 0 1")
    for square,piece in pairs(pieces) do b:setPiece(square,piece) end
    b.castling=castle or ""
    b:refresh()
    if ep then
        b=Chess.new((b:fen():gsub(" %- 0 1$"," "..ep.." 0 1")))
    end
    return b
end

local function battery()
    local rules={battery={w=true,b=true}}
    for _,screen in ipairs({"P","p"}) do
        local b=position({a1="R",a4=screen,a8="q"})
        assert(not b:moveInfo("a1a8"))
        assert(not b:moveInfo("a1a5",rules))
        local info=b:moveInfo("a1a8",rules)
        assert(info.capture=="a8" and info.special=="battery")
        local ok,san=b:play("a1a8",rules)
        assert(ok and san=="Rxa8+" and b:piece("a4")==screen)
    end
    local b=position({a1="R",a4="P",a5="P",a8="q"})
    for _,intangible in ipairs({"a4","a5"}) do
        local r={battery=rules.battery,intangible={[intangible]=true}}
        assert(not b:attacked("a8","w",r) and not b:moveInfo("a1a8",r))
    end
    b=position({e7="r",e4="P"})
    assert(not b:inCheck() and b:inCheck(rules))
    assert(table.concat(b:attackers("e1","b",rules))=="e7")
    assert(not b:moveInfo("e4e5",rules))
    assert(not b:moveInfo("e1e2",rules))
    b=position({e7="r",e4="P",e3="N"})
    assert(not b:inCheck(rules) and not b:moveInfo("e3c4",rules))
    b=position({f8="r",f7="p",h1="R"},"w","K")
    assert(b:moveInfo("e1g1") and not b:moveInfo("e1g1",rules))
    b=position({a7="r",c7="p",g7="N"},"b")
    assert(b:play("a7g7",rules) and b:piece("c7")=="p")
    b=position({a4="R",e6="p",a2="P"})
    local ok,san=b:play("a4e4",{battery=rules.battery,extraPawn={w=true}})
    assert(ok and san=="Re4+" and b.turn=="b" and b:inCheck(rules))
end

local function phalanx()
    local r={phalanx={w=true,b=true}}
    for _,case in ipairs({
        {"w",{a3="P",b3="P",a4="n"},"a3a4","a3b4","b3c4"},
        {"b",{h6="p",g6="p",h5="R"},"h6h5","h6g5","g6f5"},
    }) do
        local b=position(case[2],case[1])
        for i=3,5 do
            local move=case[i]
            local info=b:moveInfo(move,r)
            assert(not b:moveInfo(move) and info.special=="phalanx")
            assert((info.capture~=nil)==(i==3))
            assert(b:clone():play(move,r))
        end
    end
    local b=position({d5="P",e5="P",f5="p"},"w",nil,"f6")
    assert(b:moveInfo("e5f6",r).capture=="f5")
    assert(b:play("e5f6",r) and not b:piece("f5"))
    b=position({c7="P",b7="P",c8="n",b8="r"})
    assert(table.concat(b:attackers("c8","w",r))=="b7")
    assert(not b:moveInfo("c7c8q",r) and not b:moveInfo("c7d8q",r))
    assert(b:moveInfo("c7b8q",r) and b:moveInfo("c7b8n",r))
    b=position({e7="P",f7="P"})
    assert(table.concat(b:attackers("e8","w",r))=="f7")
    b=position({d4="P",e4="P",e5="r"})
    assert(b:moveInfo("e4e5",r) and b:attacked("e5","w",r))
    local leap={phalanx=r.phalanx,yin={e4=true}}
    assert(not b:moveInfo("e4e5",leap) and not b:moveInfo("e4f5",leap))
    assert(not b:moveInfo("e4e5",{phalanx=r.phalanx,G28={e=true}}))
    b=position({c2="P",d2="P"})
    local boost={phalanx=r.phalanx,doublePawn={w=true}}
    assert(b:play("c2d3",boost) and b.again=="d3")
    assert(not b:moveInfo("d3e4",boost) and b:moveInfo("d3d4",boost))
    b=position({c5="P",d5="P"})
    local succession={phalanx=r.phalanx,C31={w=true}}
    assert(not b:moveInfo("c5d6q",succession) and b:moveInfo("c5c6q",succession))
    b=position({e4="p",f4="p"})
    assert(table.concat(b:attackers("f3","b",r),",")=="e4,f4")
end

local function portal(a,b,left)
    return {wormhole={a=a,b=b,left=left or 6}}
end

local function wormhole()
    local r=portal("c3","f7")
    r.doubleKnight,r.extraPawn={w=true},{w=true}
    local b=position({b1="N",a2="P"})
    local info=b:moveInfo("b1f7",r)
    assert(info.portal and info.entry=="c3" and info.special=="wormhole" and not info.capture)
    assert(b:clone():play("b1c3",r))
    local ok,san=b:play("b1f7",r)
    assert(ok and san=="Nc3>f7" and not b.again and b.turn=="b" and b:piece("f7")=="N")
    assert(not b:piece("c3") and not b:piece("b1"))
    b=position({h8="n"},"b")
    assert(b:play("h8c3",r) and b:piece("c3")=="n")
    for _,sq in ipairs({"c3","f7"}) do
        for _,letter in ipairs({"P","p"}) do
            b=position({b1="N",[sq]=letter})
            assert(not b:moveInfo("b1f7",r))
        end
    end
    b=position({c2="P",b1="N"})
    assert(not b:moveInfo("c2f7",r))
    assert(not b:moveInfo("e1f7",portal("d2","f7")))
    assert(not b:moveInfo("b1f7",portal("c3","f7",0)))
    assert(not b:moveInfo("b1f6",portal("c3","f6"))) -- immediate check
    assert(not b:moveInfo("b1f7",{wormhole=r.wormhole,frozen={b1=true}}))
    b=position({e2="R",e7="r"})
    assert(b:moveInfo("e2e3") and not b:moveInfo("e2a6",portal("e3","a6")))
    b=position({e2="R",e4="B"})
    assert(not b:moveInfo("e4b6",portal("d3","b6"))) -- opens a rook check
    b=position({c2="B"})
    assert(b:moveInfo("c2e7",portal("b3","e7")))
    assert(not b:moveInfo("c2e7",{wormhole=portal("b3","e7").wormhole,C23={c2=true}}))
    b=position({a1="R"})
    assert(not b:moveInfo("a1a6",portal("a3","a6")).portal) -- direct move wins
    assert(b:moveInfo("a1f6",{wormhole=portal("a3","f6").wormhole,G11={a1=true}}).portal)
    local nextRules=Chess.shiftRules(r,"b1c3")
    assert(nextRules.wormhole.left==6)
    for left=5,1,-1 do
        nextRules=Chess.persistent(nextRules)
        assert(nextRules.wormhole.left==left)
    end
    assert(not Chess.persistent(nextRules).wormhole and r.wormhole.left==6)
end

local function inspect(b,rules)
    local roots,guard={},false
    local before=b:fen()
    for _,branch in ipairs(plan(b,rules)) do
        if branch.first then roots[branch.first]=true end
        if branch.guard then guard=true end
        if branch.fen then
            local standard=Chess.new(branch.fen)
            assert(standard:orthodoxReady())
            local moves={}
            for _,m in ipairs(standard:legal()) do moves[m]=true end
            for _,m in ipairs(branch.moves) do
                assert(moves[m],"Invalid Stockfish candidate "..m)
                if not branch.first then roots[m]=true end
            end
        end
    end
    for _,move in ipairs(b:legal(rules)) do assert(roots[move],"Missing candidate "..move) end
    assert(before==b:fen())
    return guard
end

local function ultimatum(engine)
    local Run,Effects=require("src.run"),require("src.effects")
    local function mark(b,a,c,joker,shield)
        local r=Run.new("offline")
        assert(r:add("ultimatum") and r:begin())
        r.board=b
        Effects.init(r,{jokers={joker}})
        if shield then r.effects.marks[a].shield=true end
        assert(Effects.use(r,1,a,c))
        return r,Effects.rules(r)
    end
    -- A pinned rook may move along the line. Leaving it to die would
    -- uncover the king, so moving the marked knight alone is illegal.
    local b=position({e2="R",e7="r",a7="n"})
    local r,rules=mark(b:clone(),"e7","a7","extraPawn")
    assert(rules.ultimatum.a7 and rules.ultimatum.e7)
    assert(not Effects.play(r,"a7b5") and r.board:moveInfo("a7b5"))
    assert(Effects.play(r,"e7e2") and not r.board.again and not r.board:piece("a7"))
    r,rules=mark(b,"e7","a7","extraPawn",true)
    assert(not rules.ultimatum.e7 and Effects.play(r,"a7b5"))
    assert(r.effects.marks.e7.hp==1 and not r.effects.marks.e7.ultimatum)

    r,rules=mark(Chess.new(),"g8","d7","extraPawn")
    inspect(r.board,rules)
    assert(Effects.play(r,"g8f6") and r.board.again)
    local passed,saved
    for _,branch in ipairs(plan(r.board,Effects.rules(r))) do
        if branch.first=="pass" or branch.first=="d7d5" then
            local outcome=Chess.new(branch.fen)
            assert(not outcome:piece("d7") and outcome:piece("f6")=="n")
            if branch.first=="pass" then
                assert(not outcome:piece("d5"))
                passed=true
            else
                assert(outcome:piece("d5")=="p")
                saved=true
            end
        end
    end
    assert(passed and saved and r.board:piece("d7")=="p")
    assert(Effects.play(r,"pass") and not r.board:piece("d7"))

    -- No material is threatened in ordinary chess. Here any unrelated
    -- move loses both pieces and moving the knight sacrifices the queen.
    r,rules=mark(position({b8="q",g8="n"}),"b8","g8")
    inspect(r.board,rules)
    engine:position(r.board,"max",rules)
    local answer,deadline=nil,love.timer.getTime()+12
    repeat
        answer=engine:update()
        assert(not engine.error,engine.error)
        love.timer.sleep(.005)
    until answer or love.timer.getTime()>deadline
    assert(answer and answer:sub(1,2)=="b8","Ultimato: "..tostring(answer))
    assert(Effects.play(r,answer) and not r.board:piece("g8"))
end

local function stockfish()
    local opponent=position({b8="n",e2="P"})
    assert(inspect(opponent,portal("c6","f4",2)))
    assert(not inspect(opponent,portal("c6","f4",1)))
    local e=require("src.engine").new()
    local ok,err=xpcall(function()
        for _,case in ipairs({
            {position({a1="R",b1="N",a2="P",a8="q"}),
                {battery={w=true},frozen={b1=true,a2=true,e1=true}},"a1a8"},
            {position({d2="P",c2="P",c3="P",d3="r",e3="P"}),
                {phalanx={w=true},frozen={c2=true,c3=true,e3=true,e1=true}},"d2d3"},
            {position({b1="N"}),portal("c3","f7")},
        }) do
            local b,rules,forced=unpack(case)
            inspect(b,rules)
            if forced then assert(table.concat(b:legal(rules))==forced) end
            e:position(b,100,rules)
            local answer,deadline=nil,love.timer.getTime()+12
            repeat
                answer=e:update()
                assert(not e.error,e.error)
                love.timer.sleep(.005)
            until answer or love.timer.getTime()>deadline
            assert(answer and (not forced or answer==forced) and b:play(answer,rules))
        end
        ultimatum(e)
    end,debug.traceback)
    e:close()
    assert(ok,err)
end

local function inventory()
    local Run,Effects=require("src.run"),require("src.effects")
    local r=Run.new("offline")
    for _,id in ipairs({"battery","phalanx","wormhole","wormhole","doubleKnight"}) do
        assert(r:add(id))
    end
    assert(r:begin("w"))
    Effects.init(r)
    local rules=Effects.rules(r)
    assert(r.board:moveInfo("a1a7",rules).special=="battery")
    assert(r.board:moveInfo("a2b3",rules).special=="phalanx")
    local ok,notation=r.board:clone():play("a2b3",rules)
    assert(ok and notation=="a2→b3",notation)
    for _,pair in ipairs({{"a2","b6"},{"a3","b7"},{"c3","d4"},{"c3","x5"},{"c3"}}) do
        assert(not Effects.use(r,1,pair[1],pair[2]) and #r.gambits==2)
    end
    assert(Effects.use(r,1,"c3","f5") and #r.gambits==1)
    assert(not Effects.use(r,1,"a3","a6") and #r.gambits==1)
    local marker=r.effects.marks.b1
    assert(Effects.play(r,"b1f5") and r.effects.marks.f5==marker)
    assert(not r.board.again and r.effects.wormhole.left==5)
    assert(Effects.play(r,"e7e6") and r.effects.wormhole.left==4)
    assert(Effects.play(r,"f5h4") and r.board.again and r.effects.wormhole.left==4)
    assert(Effects.play(r,"pass") and r.effects.wormhole.left==3)
    r=assert(Run.restore(r:snapshot()))
    assert(r.effects.wormhole.left==3)
    assert(Effects.play(r,"g8f6"))
    assert(Effects.play(r,"b2c3"))
    assert(Effects.play(r,"a7a6") and not r.effects.wormhole)
    assert(Effects.play(r,"a1a6"))
    local hits=r.effects.players.w.special
    assert(hits.battery==1 and hits.phalanx==1 and hits.wormhole==1)
end

return function()
    battery()
    phalanx()
    wormhole()
    inventory()
    stockfish()
    print("OK  Bateria Imperial, A Falange, Buraco de Minhoca e decisões do Stockfish no Ultimato")
    return {battery=true,phalanx=true,wormhole=true}
end
