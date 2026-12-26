-- Same deterministic referee for local play, the TCP server and both clients.
-- A mark travels with a piece. Only permanent immunities follow its home slot.
local Effects = {}
local other = {w="b",b="w"}
local values = {P=1,N=3,B=3,R=5,Q=9,K=0}
local seconds = {time=60,time2=120,time4=240}
local moves = {pawnLeap="P",yin="P",yang="N",mistress="P"}
local targets = {
    freeze="enemy", intangible="piece", hammer="mortal", antidote="poisoned",
    pawnLeap="pawn", yang="knight", poison="mortal", vaccine="own", midas="own",
    value="mortal", devalue="mortal", yin="pawn", mistress="pawn", quake="area",
    virus="mortal", immunity="own", promote="pawn",
}
Effects.targets = targets
local squares = {}
for file=97,104 do
    for rank=1,8 do squares[#squares+1]=string.char(file)..rank end
end

local function owner(p)
    if p then return p==p:upper() and "w" or "b" end
end

local function piece(side,kind)
    return side=="w" and kind:upper() or kind:lower()
end

local function player(data)
    local flags={}
    for _,id in ipairs(data.jokers or {}) do flags[id]=true end
    return {gambits=data.gambits or {},jokers=data.jokers or {},cash=data.cash or 0,
        permanent=data.permanent or {},flags=flags}
end

local function gain(r,side,amount)
    local p=r.effects.players[side]
    p.cash=p.cash+amount
    if r.side==side then r.cash=p.cash end
end

local function shuffle(r,side,seed)
    local board,marks=r.board,r.effects.marks
    local spots,army={},{}
    for _,sq in ipairs(squares) do
        local p=board:piece(sq)
        if owner(p)==side and p:upper()~="P" then
            spots[#spots+1]=sq
            army[#army+1]={p,marks[sq]}
            marks[sq]=nil
            board:setPiece(sq,nil)
        end
    end
    for i=#army,2,-1 do
        seed=seed*48271%2147483647
        local j=1+seed%i
        army[i],army[j]=army[j],army[i]
    end
    for i,sq in ipairs(spots) do
        board:setPiece(sq,army[i][1])
        marks[sq]=army[i][2]
    end
end

local function newMark(p,sq)
    local home=sq:sub(1,1)..(owner(p)=="b" and 9-tonumber(sq:sub(2)) or sq:sub(2))
    return {home=home,hp=3}
end

local function worth(r,p,m)
    if m and m.value then return m.value end
    return r.effects.players[owner(p)].flags.valuable and 9 or values[p:upper()]
end

local function lost(r,p,mark,captured)
    local side=owner(p)
    local flags=r.effects.players[side].flags
    local amount=worth(r,p,mark)
    if flags.refund then gain(r,side,amount) end
    if flags.sacrifice and captured and mark and mark.offered==r.effects.turn then
        gain(r,side,2*amount)
    end
    return amount
end

function Effects.init(r,opponent,seed)
    local players={[r.side]=player(r),[other[r.side]]=player(opponent or {})}
    local e={players=players,marks={},infinite={},turn=#r.moves+1,sides={}}
    -- Old campaign snapshots predate optional extra moves.
    for i=1,#r.san do e.sides[i]=i%2==1 and "w" or "b" end
    r.effects=e
    r.permanent=players[r.side].permanent
    local b=r.board
    for _,sq in ipairs(squares) do
        local p=b:piece(sq)
        if p then
            local mark=newMark(p,sq)
            local permanent=players[owner(p)].permanent[mark.home] or {}
            mark.vaccine,mark.immunity=permanent.vaccine,permanent.immunity
            e.marks[sq]=mark
        end
    end
    for _,side in ipairs({"w","b"}) do
        local flags=players[side].flags
        if flags.timeBoost then r.clocks[side]=r.clocks[side]+60 end
        if flags.fischer then shuffle(r,other[side],(seed or 1)+(side=="w" and 0 or 1)) end
        if flags.evilRook then
            for _,sq in ipairs(squares) do
                if b:piece(sq)==piece(other[side],"R") then
                    lost(r,b:piece(sq),e.marks[sq],false)
                    b:setPiece(sq,nil)
                    e.marks[sq]=nil
                end
            end
        end
        if flags.fischer or flags.evilRook then b:refresh() end
    end
end

function Effects.controller(r)
    return r.effects.controller or r.board.turn
end

local passives={"queenKnight","emperor","doublePawn","doubleKnight","extraPawn","rookMan"}
local function enable(rules,key,where)
    local map=rules[key]
    if not map then map={} rules[key]=map end
    map[where]=true
end

function Effects.rules(r)
    local e=r.effects
    local rules={cavalier=e.cavalier}
    for _,id in ipairs(passives) do
        if e.players.w.flags[id] then enable(rules,id,"w") end
        if e.players.b.flags[id] then enable(rules,id,"b") end
    end
    if e.cavalier then enable(rules,"queenKnight",e.cavalier) end
    -- Keep traversal identical for fresh boards, either peer and decoded saves.
    for i=1,#squares do
        local sq=squares[i]
        local m=e.marks[sq]
        if m then
            if m.frozen then enable(rules,"frozen",sq) end
            if m.intangible then enable(rules,"intangible",sq) end
            if m.pawnLeap then enable(rules,"pawnLeap",sq) end
            if m.yin then enable(rules,"yin",sq) end
            if m.yang then enable(rules,"yang",sq) end
            if m.mistress then enable(rules,"mistress",sq) end
        end
    end
    if e.hint=="bad" then rules.needBadHint=true end
    return rules
end

function Effects.value(r,square)
    local p=r.board:piece(square)
    if p then return worth(r,p,r.effects.marks[square]) end
end

local function kill(r,sq,cause)
    local e,b=r.effects,r.board
    local m,p=e.marks[sq],b:piece(sq)
    if not p or p:upper()=="K" then return end
    local amount=lost(r,p,m,false)
    local enemy=other[owner(p)]
    e.marks[sq]=nil
    b:setPiece(sq,nil)
    if cause=="virus" then
        for _,side in ipairs({"w","b"}) do
            if e.players[side].flags.goldVirus then gain(r,side,amount) end
        end
        if e.players[enemy].flags.zombie then
            local zombie=piece(enemy,p)
            if zombie=="P" and sq:sub(2)=="8" or zombie=="p" and sq:sub(2)=="1" then
                zombie=piece(enemy,"Q")
            end
            b:setPiece(sq,zombie)
            e.marks[sq]={hp=3,zombie=true}
        end
    end
    b:refresh()
end

local function damage(r,sq,amount,cause)
    local m=r.effects.marks[sq]
    if m and r.board:piece(sq):upper()~="K" then
        m.hp=m.hp-amount
        if m.hp<=0 then kill(r,sq,cause) end
    end
end

local function infect(r,sq,side)
    local m=r.effects.marks[sq]
    if not m or m.virus or m.vaccine or r.board:piece(sq):upper()=="K" then return end
    m.virus=true
    if r.effects.players[side].flags.strongVirus then damage(r,sq,1,"virus") end
end

function Effects.canTarget(r,id,sq)
    local target=targets[id]
    if not target then return true end
    if not sq or not sq:match("^[a-h][1-8]$") then return false end
    if target=="area" then return true end
    local p,m=r.board:piece(sq),r.effects.marks[sq]
    if not p or not m then return false end
    local own=owner(p)==r.board.turn
    if target=="enemy" then return not own and not m.frozen end
    if target=="mortal" then
        if p:upper()=="K" then return false end
        if id=="virus" then return not m.vaccine and not m.virus end
        if id=="poison" then return not m.immunity and not m.poison end
        return true
    end
    if target=="piece" then return not m.intangible end
    if not own then return false end
    if target=="poisoned" then return m.poison~=nil end
    if id=="promote" then return p:upper()=="P" end
    if moves[id]=="P" then return p:upper()=="P" and not (m.pawnLeap or m.yin or m.mistress) end
    if moves[id] then return p:upper()==moves[id] and not m[id] end
    if id=="midas" then return not m.gold end
    if id=="vaccine" or id=="immunity" then return p:upper()~="K" and not m[id] end
    return false
end

local function use(r,id,sq,promo,coin)
    local e,b=r.effects,r.board
    local side=b.turn
    local me=e.players[side]
    local m=e.marks[sq]
    if seconds[id] then
        if e.infinite[side] then return false end
        r.clocks[side]=r.clocks[side]+seconds[id]
    elseif id=="infinity" then
        if e.infinite[side] then return false end
        e.infinite[side]=true
    elseif id=="cheat" or id=="flip" then
        e.hint=(id=="flip" and coin==1) and "bad" or "best"
    elseif id=="control" then
        if e.takeover then return false end
        e.takeover=side
    elseif id=="freeze" then m.frozen=true
    elseif id=="intangible" or moves[id] then m[id]=true
    elseif id=="cavalier" then
        if e.cavalier or me.flags.queenKnight then return false end
        local found=false
        for key in pairs(e.marks) do if b:piece(key)==piece(side,"Q") then found=true break end end
        if not found then return false end
        e.cavalier=side
    elseif id=="midas" then m.gold=true
    elseif id=="devalue" then m.value=1
    elseif id=="value" then m.value=9
    elseif id=="hammer" then damage(r,sq,1,"crack")
    elseif id=="quake" then
        local hits=0
        for _,s in ipairs(squares) do
            local p=b:piece(s)
            if p and p:upper()~="K" and math.abs(s:byte(1)-sq:byte(1))<=1
                and math.abs(s:byte(2)-sq:byte(2))<=1 then
                damage(r,s,2,"crack")
                hits=hits+1
            end
        end
        if hits==0 then return false end
    elseif id=="poison" then m.poison=4
    elseif id=="antidote" then m.poison=nil
    elseif id=="virus" then infect(r,sq,side)
    elseif id=="pandemic" then
        local hits=0
        for _,s in ipairs(squares) do
            if owner(b:piece(s))==other[side] and Effects.canTarget(r,"virus",s) then
                infect(r,s,side)
                hits=hits+1
            end
        end
        if hits==0 then return false end
    elseif id=="dose" then
        local cured=false
        for _,mark in pairs(e.marks) do
            if mark.virus then mark.virus=nil cured=true end
        end
        if not cured then return false end
    elseif id=="immunity" or id=="vaccine" then
        m[id]=true
        if id=="immunity" then m.poison=nil else m.virus=nil end
        if m.home then
            me.permanent[m.home]=me.permanent[m.home] or {}
            me.permanent[m.home][id]=true
        end
    elseif id=="promote" then
        if not promo or not promo:match("^[qrbn]$") then return false end
        b:setPiece(sq,piece(side,promo))
        b:refresh()
        if me.flags.goldPromo then gain(r,side,5) end
    else return false end
    return true
end

function Effects.use(r,i,sq,promo,coin)
    local e,b=r.effects,r.board
    if b.again or e.controller then return false end
    local hand=e.players[b.turn].gambits
    local id=hand[i]
    if not id or not Effects.canTarget(r,id,sq) then return false end
    if not use(r,id,sq,promo,coin) then return false end
    table.remove(hand,i)
    if r.side==b.turn and r.removeCost then r:removeCost("gambits",i) end
    return true,id
end

-- Resolve timed effects once per completed turn, never per bonus move.
local function endTurn(r,side)
    local e,b=r.effects,r.board
    e.controller,e.takeover=e.takeover,nil
    e.cavalier,e.hint=nil,nil
    for _,sq in ipairs(squares) do
        local m=e.marks[sq]
        if m then
            local team=owner(b:piece(sq))
            if team==side then m.frozen=nil end
            m.intangible=nil
            m.pawnLeap,m.yin,m.yang,m.mistress=nil,nil,nil,nil
            if m.poison then
                local enemy=other[team]
                if e.players[enemy].flags.goldPoison then gain(r,enemy,2) end
                m.poison=m.poison-1
            end
            if m.virus then damage(r,sq,1,"virus") end
            if m.poison==0 and e.marks[sq]==m then kill(r,sq,"poison") end
        end
    end
    e.turn=e.turn+1
    local rules=Effects.rules(r)
    if b:inCheck(rules) then
        if e.players[side].flags.check then gain(r,side,5) end
        return #b:legal(rules)==0 and "#" or "+"
    end
    return ""
end

function Effects.play(r,uci)
    local b,e=r.board,r.effects
    local side=b.turn
    if uci=="pass" then
        if not b:pass() then return false end
        local suffix=endTurn(r,side)
        r.san[#r.san]=r.san[#r.san]:gsub("[+#]$","")..suffix
        return true
    end
    local rules=Effects.rules(r)
    local info=b:moveInfo(uci,rules)
    if not info then return false end
    local from,to=uci:sub(1,2),uci:sub(3,4)
    local m=e.marks[from]
    local captured=info.capture and b:piece(info.capture)
    local flags=e.players[side].flags
    local ok,san=b:play(uci,rules)
    if not ok then return false end
    if captured then
        local kind=captured:upper()
        local victim=e.marks[info.capture]
        -- En passant attacks the crossed square, not the pawn's destination.
        if info.capture~=to then victim.offered=e.turn end
        local amount=lost(r,captured,victim,true)
        if flags["gold"..kind] then gain(r,side,values[kind]) end
        if m.gold then gain(r,side,amount*(flags.doubleGold and 2 or 1)) end
        e.marks[info.capture]=nil
    end
    if #uci==5 and flags.goldPromo then gain(r,side,5) end
    e.marks[from],e.marks[to]=nil,m
    if info.rookFrom then
        e.marks[info.rookTo],e.marks[info.rookFrom]=e.marks[info.rookFrom],nil
    end
    m.offered=b:attacked(to,other[side],rules) and e.turn+1 or nil
    e.hint=nil
    if b.turn~=side then
        san=san:gsub("[+#]$","")..endTurn(r,side)
    end
    r.moves[#r.moves+1]=uci
    r.san[#r.san+1]=san
    e.sides[#r.san]=side
    return true
end

function Effects.result(r)
    return r.board:result(Effects.rules(r))
end

return Effects
