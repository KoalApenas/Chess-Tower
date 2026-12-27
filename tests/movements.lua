-- Exercise the actual inventory, activation and referee for every new card
-- that changes legal moves. Small composed positions isolate each trigger.
local Chess=require("src.chess")
local Effects=require("src.effects")
local Run=require("src.run")
local plan=require("src.engine_turn")
local covered={}

local function position(pieces,side,rights)
    local rows={}
    pieces[pieces.white or "e1"]="K"
    pieces[pieces.black or "e8"]="k"
    for rank=8,1,-1 do
        local row=""
        for file=1,8 do
            row=row..(pieces[string.char(96+file)..rank] or "1")
        end
        rows[#rows+1]=row:gsub("1+",function(gap) return #gap end)
    end
    return Chess.new(table.concat(rows,"/").." "..(side or "w").." "..(rights or "-").." - 0 1")
end

local function match(ids,pieces,side,rights)
    local r=Run.new("offline")
    for id in ids:gmatch("%w+") do assert(r:add(id),id) end
    assert(r:begin("w"))
    r.board=position(pieces,side,rights)
    Effects.init(r,nil,1736)
    return r
end

local function play(r,uci)
    assert(Effects.play(r,uci),uci.." rejected in "..r.board:fen())
    for file=1,8 do
        for rank=1,8 do
            local sq=string.char(96+file)..rank
            assert((not r.board:piece(sq))==(not r.effects.marks[sq]),"Broken mark "..sq.." after "..uci)
        end
    end
end

-- Never feed a variant move directly to Stockfish. A move with the same
-- coordinates as an ordinary UCI advance may still require its own FEN.
local function verifyPlan(b,rules,uci,id)
    local covered,seen={},false
    local before=b:fen()
    for _,branch in ipairs(plan(b,rules)) do
        if branch.first then covered[branch.first]=true end
        if not branch.terminal then
            local orthodox=Chess.new(branch.fen)
            assert(orthodox:orthodoxReady(),id.." invalid UCI position "..branch.fen)
            local normal={}
            for _,move in ipairs(orthodox:legal()) do normal[move]=true end
            for _,move in ipairs(branch.moves) do
                assert(normal[move],id.." invalid UCI move "..move)
                if not branch.first then covered[move]=true end
            end
            if branch.first==uci and branch.reverse then
                local c=b:clone()
                assert(c:play(uci,rules))
                assert(c:fen()==branch.fen,id.." incorrect variant FEN")
                seen=true
            end
        end
    end
    assert(before==b:fen())
    for _,move in ipairs(b:legal(rules)) do assert(covered[move],id.." missing branch "..move) end
    if id=="G26" or id=="G32" then assert(seen,id.." must use variant FEN") end
end

local scenarios={
    {"C03",{h1="R"},"f1e2",nil,"e1g1 e8d8","K"},
    {"C05",{e5="P"},"e6d7",nil,"e5e6 e8f8"},
    {"C08",{a2="P",h2="P",b1="N"},"b1b2"},
    {"C17",{c5="P"},"c5d5"},
    {"C21",{e5="N",d4="P",g5="b"},"e5g5"},
    {"C22",{a2="R",a3="P",h2="R"},"a2a3"},
    {"C23",{c1="B",f3="B",f7="r",c2="n"},"c1c2",nil,"f7f3","-","b"},
    {"C31",{d5="P",a1="Q",a8="r",b1="N"},"d5d6q",nil,"a8a1","-","b"},
    {"C32",{a1="B",g3="n"},"a1g3"},
    {"C33",{d3="N",e5="r"},"e5e7",nil,"d3e5 e8f8"},
    {"G01",{e2="P"},"e2f2","e2"},
    {"G02",{e4="P"},"e4e3","e4"},
    {"G03",{e2="P"},"e2d3","e2"},
    {"G04",{e3="N"},"e3e2","e3"},
    {"G05",{d4="R"},"d4c3","d4"},
    {"G06",{c1="B"},"c1d1","c1"},
    {"G07",{e5="N",e4="P"},"e5e3","e5"},
    {"G21",{d4="R",f5="p"},"d4f5","d4"},
    {"G22",{c1="B",d2="P",e3="n"},"c1e3","c1"},
    {"G23",{d4="N",e7="p"},"d4e7","d4"},
    {"G24",{a1="R",c1="B"},"a1c1","a1",nil,"Q"},
    {"G25",{a1="R"},"a1h1","a1",nil,"Q"},
    {"G26",{c2="P",c3="B"},"c2c4","c2"},
    {"G31",{white="c1",h1="R"},"c1h1","h1"},
    {"G32",{c2="P",d2="P"},"c2c3","d2"},
    {"G33",{c3="B",c6="n"},"c3c6","c3"},
    {"G34",{a1="R",d5="P"},"a1d5","a1",nil,"Q"},
    {"G35",{c3="N"},"c3h1","c3"},
}

local function specialMoves()
    for _,s in ipairs(scenarios) do
        local id,pieces,uci,target,prefix,rights,side=unpack(s,1,7)
        local r=match(id,pieces,side,rights)
        for m in (prefix or ""):gmatch("%S+") do play(r,m) end
        if target then
            assert(Effects.use(r,1,target),id.." invalid target "..target)
            assert(#r.gambits==0 and #r.paid.gambits==0)
        end
        local rules=Effects.rules(r)
        local info=r.board:moveInfo(uci,rules)
        assert(info and info.special==id,id.." missing move "..uci.." in "..r.board:fen())
        verifyPlan(r.board,rules,uci,id)
        local source,to=uci:sub(1,2),uci:sub(3,4)
        local mark=r.effects.marks[source]
        local dest=r.effects.marks[to]
        play(r,uci)
        assert(r.effects.players.w.special[id],id)
        covered[id]=true
        assert(r.board.turn=="b" and not r.board.again,id)
        if info.swap then assert(r.effects.marks[source]==dest and r.effects.marks[to]==mark,id)
        elseif info.sacrifice then assert(r.effects.marks[to]==dest and r.board:piece(to)=="Q",id)
        else assert(r.effects.marks[to]==mark,id) end
        if id=="G32" then assert(r.board:piece("d3")=="P" and not r.board:piece("d2")) end
        if id=="G33" then
            assert(r.effects.marks.c6.frozen)
            play(r,"e8f8")
            assert(not Effects.play(r,"c6d5"))
            play(r,"e1f1")
            assert(not r.effects.marks.c6.frozen)
        end
        if id=="C31" then assert(r.board:piece("d6")=="Q") end
        if id=="G26" then assert(not r.board.ep and r.effects.marks.c4.hp==2) end
        if id=="G24" or id=="G25" or id=="G34" then assert(r.board.castling=="") end
        if id=="G31" then assert(r.board:piece("c1")=="R" and r.board:piece("h1")=="K") end
        print("OK movement",id,uci)
    end
end

local function restrictions()
    for _,s in ipairs({
        {"G10",{d7="p"},"d7","d7d5","d7d6"},
        {"G11",{h8="r"},"h8","h8h4","h8h5"},
        {"G28",{c7="p",d6="R"},"c4","c7c6","c7d6"},
    }) do
        local id,pieces,target,illegal,legal=unpack(s)
        local r=match(id,pieces)
        assert(Effects.use(r,1,target),id)
        play(r,"e1f1")
        assert(r.board:moveInfo(illegal) and not Effects.play(r,illegal),id)
        local rules=Effects.rules(r)
        if id=="G11" then assert(r.board:attacked("h1","b",rules)) end
        assert(r.board:moveInfo(legal,rules),id)
        verifyPlan(r.board,rules,legal,id)
        play(r,legal)
        print("OK restriction",id,legal)
        covered[id]=true
    end
end

local function invalid()
    local b=position({e3="P"})
    assert(not b:play("e3e2",{G02={e3=true}}))
    b=position({d4="R",d5="P",e4="P"})
    assert(not b:play("d4e5",{G21={d4=true}}))
    b=position({c1="B",d2="p"})
    assert(not b:play("c1e3",{G22={c1=true}}))
    b=position({b5="P",a6="p"})
    assert(not b:play("b5c5",{C17={w=true}}))
    b=position({e5="N",d4="P"})
    assert(not b:play("e5g5",{C21={w=true},C21Ready={}}))
    b=position({a1="B",h2="R"})
    assert(not b:attacked("g3","w",{C32={w=true}}))
    b=position({a1="R",c1="B"})
    assert(not b:play("a1c1",{G24={a1=true},frozen={c1=true}}))
    b=position({a1="R",a2="P",h1="R"})
    assert(not b:play("a1a2",{C22={w=true}}))
    for _,pieces in ipairs({
        {white="b1",h1="R"},{white="c1",h1="R",d1="B"},
        {white="c1",h1="R",f8="r"},{white="c1",h1="R",c8="r"},
        {white="c1",h1="R",h8="r"},
    }) do
        b=position(pieces)
        assert(not b:play(pieces.white.."h1",{G31={h1=true}}))
    end
    b=position({white="a1",a2="R",a8="r",c5="P"})
    assert(not b:play("a2c5",{G34={a2=true}}))
    b=position({c2="P",d2="P",black="d4"})
    local info=b:moveInfo("c2c3",{G32={d2=true}})
    assert(info and not info.twin)
    b=position({e2="P",f2="P"})
    assert(b:play("e2e3",{G32={f2=true},doublePawn={w=true}}) and b.turn=="b")
    b=position({d4="p"},"b")
    for _,suffix in ipairs({"","n","b","r","q"}) do
        local copy=b:clone()
        assert(copy:play("d4d3"..suffix,{C31={b=true}}))
        assert(copy:piece("d3")== (suffix=="" and "p" or suffix))
    end
    b=position({d2="P",e4="p"})
    local rules={G26={d2=true}}
    verifyPlan(b,rules,"d2d4","G26")
    assert(b:play("d2d4",rules) and not b.ep and not b:play("e4d3"))
    b=position({a1="B",g3="R",e2="N",g5="R"})
    assert(table.concat(b:attackers("g3","w",{C32={w=true}}),",")=="a1,e2,g5")
end

local function combinations()
    local edge=position({a1="B"})
    assert(edge:play("a1h2",{C32={w=true},G11={a1=true}}))
    local trade=position({a4="R",h4="B"})
    assert(not trade:play("a4h4",{G24={a4=true},G11={h4=true}}))
    local pair=match("C23",{a3="B",c2="B",h3="r"},"b")
    local guarded=false
    for _,branch in ipairs(plan(pair.board,Effects.rules(pair))) do
        if branch.first=="h3a3" and branch.guard then guarded=true end
    end
    assert(guarded,"Widow reply absent")
    local lock=match("G28",{a2="P",e7="p"})
    assert(Effects.use(lock,1,"e4"))
    local locked=false
    for _,branch in ipairs(plan(lock.board,Effects.rules(lock))) do
        if branch.first=="a2a3" then
            locked=true
            for _,m in ipairs(branch.moves) do assert(m~="e7e5" and m~="e7e6") end
        end
    end
    assert(locked)
    local crown=match("G34",{a1="R",e5="P"})
    assert(not Effects.use(crown,1,"a1") and crown.gambits[1]=="G34")
    local r=match("C23",{black="e2",c3="B",d2="B",a3="r",white="h1"},"b")
    assert(r.board:moveInfo("a3c3") and not r.board:moveInfo("a3c3",Effects.rules(r)))
    r=match("C33",{d4="P",e5="b",h8="r"})
    play(r,"d4e5")
    play(r,"e8d8")
    assert(not Effects.play(r,"e5h8q") and not Effects.play(r,"e5a1"))
    play(r,"e5g7")
    assert(r.effects.players.w.special.C33==1)
    local pawn=position({g7="P",h8="r"})
    assert(pawn:play("g7h8q",{C33={g7="B"}}) and pawn:piece("h8")=="Q")
    local b=position({c2="P",c3="N"})
    assert(not b:play("c2c4",{G10={c2=true},G26={c2=true}}))
    b=position({c3="P",c4="N"})
    assert(not b:play("c3c5",{G28={c=true},G26={c3=true}}))
    assert(b:play("c3c5",{G10={c3=true},G26={c3=true}}))
    b=position({white="c1",h1="R"})
    assert(not b:play("c1h1",{G11={h1=true},G31={h1=true}}))
    b=position({a4="R"})
    assert(b:moveInfo("a4h4",{G25={a4=true}}).special=="G25")
    b=position({c5="P",d5="P"})
    local rules={G32={d5=true},C31={w=true}}
    assert(not b:play("c5c6q",rules))
    assert(b:play("c5c6",rules) and b:piece("d6")=="P")
    b=position({d3="N",d4="P"})
    rules={C21={w=true},doubleKnight={w=true}}
    local ok,_,info=b:play("d3e5",rules)
    assert(ok and b.again)
    assert(not b:play("e5g5",Chess.shiftRules(rules,"d3e5",info,"w")))
    b=position({e4="n",d5="p"})
    assert(b:attacked("g4","b",{C21={w=true,b=true},C21Ready={},C21Side="w"}))
    b=position({a4="N",black="b8"})
    local moved,san=b:play("a4b6",{C33={a4="R"}})
    assert(moved and san=="Nb6")
end

-- The only legal move in each position is an extended pawn push. Require
-- the real UCI engine to return it using the corresponding child position.
local function forcedMoves()
    local e=require("src.engine").new()
    local ok,err=xpcall(function()
        for _,s in ipairs({
            {{c2="P",c3="N"},{G26={c2=true},frozen={e1=true,c3=true}},"c2c4"},
            {{c2="P",d2="P",b4="b"},{G32={d2=true},G10={c2=true},frozen={e1=true}},"c2c3"},
        }) do
            local b,rules,uci=position(s[1]),s[2],s[3]
            assert(table.concat(b:legal(rules))==uci)
            e:position(b,100,rules)
            local answer,deadline=nil,love.timer.getTime()+12
            repeat
                answer=e:update()
                assert(not e.error,e.error)
                love.timer.sleep(0.005)
            until answer or love.timer.getTime()>deadline
            assert(answer==uci and b:play(answer,rules))
            if rules.G32 then assert(b:piece("d3")=="P") end
        end
    end,debug.traceback)
    e:close()
    assert(ok,err)
end

return function()
    specialMoves()
    restrictions()
    invalid()
    combinations()
    forcedMoves()
    print("OK movimentos: 31 cartas, UCI, segurança dos reis, direitos especiais e efeitos")
    return covered
end
