-- Same deterministic referee for local play, the TCP server and both clients.
-- A mark travels with a piece. Only permanent immunities follow its home slot.
local Effects = {}
local P=require("src.passives")
local G=require("src.gambits")
local Book=require("src.grimoire")
local closing={compass=true,council=true,ultimatum=true}
local Actions=require("src.legend_actions")
local Infection=require("src.infection")
local Cards=require("src.cards")
local other = {w="b",b="w"}
local values = {P=1,N=3,B=3,R=5,Q=9,K=0}
local seconds = {time=60,time2=120,time4=240}
local moves = {pawnLeap="P",yin="P",yang="N",mistress="P"}
local targets = {
    freeze="enemy", intangible="piece", hammer="mortal", antidote="poisoned",
    pawnLeap="pawn", yang="knight", poison="mortal", vaccine="own", midas="own",
    value="mortal", devalue="mortal", yin="pawn", mistress="pawn", quake="area",
    virus="mortal", immunity="own", promote="pawn", pandemic="area",
}
G.targets(targets)
for id in pairs(closing) do targets[id]=id end
targets.wormhole="wormhole"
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
    local flags,free={},{}
    for i=1,#(data.gambits or {}) do
        free[i]=not not (data.free and data.free[i] or data.paid and data.paid.gambits[i]==0)
    end
    for _,id in ipairs(data.jokers or {}) do flags[id]=true end
    return {gambits=data.gambits or {},jokers=data.jokers or {},cash=data.cash or 0,
        permanent=data.permanent or {},flags=flags,pocket=data.pocket or 0,free=free}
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
    P.lost(r,p,mark,captured)
    local side=owner(p)
    local player=r.effects.players[side]
    local flags=player.flags
    local amount=worth(r,p,mark)
    -- The two loss rewards share a budget. The larger reward takes precedence.
    local offered=flags.sacrifice and captured and mark and mark.offered==r.effects.turn
    if offered or flags.refund then
        local paid=player.lossPaid or 0
        local reward=math.min(offered and amount*2 or amount,6,12-paid)
        if reward>0 then
            player.lossPaid=paid+reward
            gain(r,side,reward)
        end
    end
    return amount
end

function Effects.init(r,opponent,seed)
    local players={[r.side]=player(r),[other[r.side]]=player(opponent or {})}
    local e={players=players,marks={},infinite={},turn=#r.moves+1,sides={}}
    e.drawSeed=seed or 1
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
    P.init(r,seed)
end

function Effects.controller(r)
    return r.effects.controller or r.board.turn
end

local passives={"queenKnight","emperor","doublePawn","doubleKnight","extraPawn","rookMan","battery","phalanx"}
local function enable(rules,key,where)
    local map=rules[key]
    if not map then map={} rules[key]=map end
    map[where]=true
end

function Effects.rules(r)
    local e=r.effects
    local rules={cavalier=e.cavalier,wormhole=e.wormhole}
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
            if m.maneuver then enable(rules,m.maneuver,sq) end
            if m.noDouble then enable(rules,"G10",sq) end
            if m.smoke then enable(rules,"G11",sq) end
            if m.ultimatum==e.turn and (not m.shield or m.hp<=2) then enable(rules,"ultimatum",sq) end
        end
    end
    for file,turn in pairs(e.curfew or {}) do
        if turn==e.turn then enable(rules,"G28",file)
        elseif turn==e.turn+1 then enable(rules,"nextCurfew",file) end
    end
    P.rules(r,rules)
    require("src.danger").prepare(r,rules)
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
            b:setPiece(sq,Infection.converted(p,sq))
            e.marks[sq]={hp=3,zombie=true}
        end
    end
    b:refresh()
end

local function damage(r,sq,amount,cause,acting)
    local m=r.effects.marks[sq]
    if m and r.board:piece(sq):upper()~="K" then
        if m.shield then m.shield=nil amount=amount-1 end
        m.hp=m.hp-amount
        if m.hp<=0 then
            if cause=="virus" and Infection.warn(r,sq,acting or r.board.turn) then return end
            kill(r,sq,cause)
        end
    end
end

local function infect(r,sq,side)
    local m=r.effects.marks[sq]
    if not m or m.virus or m.vaccine or r.board:piece(sq):upper()=="K" then return end
    m.virus=true
    if r.effects.players[side].flags.strongVirus then damage(r,sq,1,"virus") end
end

function Effects.inArea(center,square)
    return math.abs(square:byte(1)-center:byte(1))<=1 and math.abs(square:byte(2)-center:byte(2))<=1
end

-- Cooldown follows the piece, not the board square. Both area cards share
-- it for the same caster, so changing the order or using a copy cannot
-- clear a whole flank before the opponent gets a move.
function Effects.quakeEligible(r,sq,side,turn,printed)
    local mark=r.effects.marks[sq]
    if not mark or r.board:piece(sq):upper()=="K" then return false end
    side=side or r.board.turn
    local previous=mark.area and mark.area[side]
    local repeatQuake=printed and mark.quakeCenter and mark.quakeCenter[side]
    return not previous or (turn or r.effects.turn)-previous>=(repeatQuake and 6 or 4)
end

function Effects.printedQuake(r,index)
    local p=r.effects.players[r.board.turn]
    return p.gambits[index]=="quake" and p.expiry and p.expiry[index]=="match"
end

function Effects.hammerBlocked(r,sq)
    local m=r.effects.marks[sq]
    local side=r.board.turn
    return m and m.hp==1 and not m.shield and m.quakeCenter and m.quakeCenter[side]
        and m.area[side]==r.effects.turn
end

function Effects.areaHit(r,id,center,square,index)
    if not Effects.inArea(center,square) then return false end
    local printed=id=="quake" and index and Effects.printedQuake(r,index)
    if not Effects.quakeEligible(r,square,nil,nil,printed) then return false end
    if id=="quake" then return true end
    local m=r.effects.marks[square]
    return owner(r.board:piece(square))~=r.board.turn and not m.virus and not m.vaccine
end

function Effects.canTarget(r,id,sq,choice,index)
    local target=targets[id]
    if not target then return true end
    if not sq or not sq:match("^[a-h][1-8]$") then return false end
    if closing[id] then return Actions.target(r,id,sq,choice,Effects.rules) end
    if id=="wormhole" then
        if r.effects.wormhole or r.board:piece(sq) then return false end
        if not choice then return true end
        return type(choice)=="string" and choice:match("^[a-h][1-8]$")~=nil
            and (sq:sub(2)<="4")~=(choice:sub(2)<="4") and not r.board:piece(choice)
    end
    if id:sub(1,1)=="G" then return G.target(r,id,sq,choice,Effects.rules) end
    if target=="area" then
        for square in pairs(r.effects.marks) do
            if Effects.areaHit(r,id,sq,square,index) then return true end
        end
        return false
    end
    local p,m=r.board:piece(sq),r.effects.marks[sq]
    if not p or not m then return false end
    local own=owner(p)==r.board.turn
    if target=="enemy" then return not own and not m.frozen end
    if target=="mortal" then
        if p:upper()=="K" then return false end
        if id=="hammer" then return not Effects.hammerBlocked(r,sq) end
        if id=="virus" then return not m.vaccine and not m.virus end
        if id=="poison" then return not m.immunity and not m.poison end
        return true
    end
    if target=="piece" then return not m.intangible end
    if not own then return false end
    if target=="poisoned" then return m.poison~=nil end
    if id=="promote" then return p:upper()=="P" end
    if moves[id]=="P" then return p:upper()=="P" and not (m.pawnLeap or m.yin or m.mistress or m.maneuver) end
    if moves[id] then return p:upper()==moves[id] and not m[id] and not m.maneuver end
    if id=="midas" then return not m.gold end
    if id=="vaccine" or id=="immunity" then return p:upper()~="K" and not m[id] end
    return false
end

local function use(r,id,sq,promo,coin,index)
    local e,b=r.effects,r.board
    local side=b.turn
    local me=e.players[side]
    local m=e.marks[sq]
    if closing[id] then return Actions.apply(r,id,sq,promo,Effects.rules)
    elseif id=="wormhole" then
        if not promo then return false end
        e.wormhole={a=sq,b=promo,left=6}
    elseif id:sub(1,1)=="G" then return G.apply(r,id,sq,promo,damage,Effects.rules)
    elseif seconds[id] then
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
    elseif id=="hammer" then
        m.hammerTurn=e.turn
        damage(r,sq,1,"crack")
    elseif id=="quake" or id=="pandemic" then
        for _,s in ipairs(squares) do
            if Effects.areaHit(r,id,sq,s,index) then
                local m=e.marks[s]
                m.area=m.area or {}
                m.area[side]=e.turn
                -- Public traces travel with the piece. No card inventory is exposed.
                m.quakeCenter=m.quakeCenter or {}
                m.quakeCenter[side]=id=="quake" and sq or nil
                if id=="quake" then
                    -- Reversing the card order must not bypass the response turn.
                    local hp=m.hp+(m.shield and 1 or 0)
                    local amount=m.hammerTurn==e.turn and math.min(2,hp-1) or 2
                    if amount>0 then damage(r,s,amount,"crack") end
                else infect(r,s,side) end
            end
        end
    elseif id=="poison" then m.poison=4
    elseif id=="antidote" then m.poison=nil
    elseif id=="virus" then infect(r,sq,side)
    elseif id=="dose" then
        local cured=false
        for _,mark in pairs(e.marks) do
            if mark.virus then mark.virus,mark.pending=nil,nil cured=true end
        end
        if not cured then return false end
    elseif id=="immunity" or id=="vaccine" then
        m[id]=true
        if id=="immunity" then m.poison=nil else m.virus,m.pending=nil,nil end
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
    if not id or not Effects.canTarget(r,id,sq,promo,i) then return false end
    local p=e.players[b.turn]
    local free,temporary=p.free and p.free[i],p.expiry and p.expiry[i]
    if id=="grimoire" then
        if not Book.use(r,i,promo) then return false end
    elseif id=="G19" or id=="G20" then
        if not G.exchange(r,i,promo) then return false end
    else
        if not use(r,id,sq,promo,coin,i) then return false end
        G.remove(r,b.turn,i)
    end
    if not temporary and G.motion[id] and id<="G07" then
        p.replay=p.replay or {}
        p.replay[id]=true
    end
    -- Keep both uses even before Royal Mail is bought. Only the active
    -- player's shop may offer these cards, and each use can be bought once.
    if b.turn==r.side and r.mail then
        r.mail[2],r.mail[1]=r.mail[1],id
    end
    P.used(r,id,sq,free,temporary)
    if closing[id] then
        local side=b.turn
        local suffix=Effects.finishGambit(r)
        r.moves[#r.moves+1]="@"..id
        r.san[#r.san+1]=Cards[id].shortCode..suffix
        e.sides[#r.san]=side
    end
    return true,id
end

-- Resolve timed effects once per completed turn, never per bonus move.
local function endTurn(r,side)
    local e,b=r.effects,r.board
    e.controller,e.takeover=e.takeover,nil
    G.expire(r,side,false)
    if e.wormhole then
        e.wormhole.left=e.wormhole.left-1
        if e.wormhole.left==0 then e.wormhole=nil end
    end
    e.cavalier,e.hint=nil,nil
    local due={}
    for _,sq in ipairs(squares) do
        local m=e.marks[sq]
        if m then
            local team=owner(b:piece(sq))
            if team==side then
                m.frozen,m.freezeNext=m.freezeNext,nil
                m.smoke=nil
            end
            m.maneuver=nil
            m.intangible=nil
            m.pawnLeap,m.yin,m.yang,m.mistress=nil,nil,nil,nil
            if m.poison then
                local enemy=other[team]
                if e.players[enemy].flags.goldPoison then gain(r,enemy,2) end
                m.poison=m.poison-1
            end
            if m.virus then
                if m.hp>1 or m.shield then m.pending=nil end
                if not m.pending then damage(r,sq,1,"virus",side) end
                if m.pending and team==b.turn then due[#due+1]=sq end
            end
            if m.ultimatum==e.turn and e.marks[sq]==m then
                m.ultimatum=nil
                damage(r,sq,3,"ultimatum")
            end
            if m.poison==0 and e.marks[sq]==m then kill(r,sq,"poison") end
        end
    end
    P.finish(r,side,gain,G.give)
    e.turn=e.turn+1
    P.start(r,G.give,Effects.rules)
    Infection.resolve(r,due,Effects.rules,kill)
    local rules=Effects.rules(r)
    local check=b:inCheck(rules)
    P.check(r,side,check,gain,G.give)
    if check then
        local player=e.players[side]
        if player.flags.check and (player.checksPaid or 0)<3 then
            player.checksPaid=(player.checksPaid or 0)+1
            gain(r,side,3)
        end
        return #b:legal(rules)==0 and "#" or "+"
    end
    return ""
end

-- The validation preview calls this on a deep copy before the hand is committed.
function Effects.finishGambit(r)
    local b=r.board
    local side=b.turn
    b:finishGambit()
    return endTurn(r,side)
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
    local event=P.before(r,uci,info,rules)
    local ok,san=b:play(uci,rules)
    if not ok then return false end
    if captured then
        local kind=captured:upper()
        local victim=e.marks[info.capture]
        -- En passant attacks the crossed square, not the pawn's destination.
        if info.capture~=to then victim.offered=e.turn end
        local amount=lost(r,captured,victim,true)
        if flags["gold"..kind] then gain(r,side,kind=="Q" and 5 or values[kind]) end
        if m.yin then gain(r,side,3) end
        if m.gold then gain(r,side,amount*(flags.doubleGold and 2 or 1)) end
        e.marks[info.capture]=nil
    end
    if (#uci==5 or info.sacrifice) and flags.goldPromo then gain(r,side,5) end
    m.ultimatum=nil
    if info.swap then
        e.marks[to].ultimatum=nil
        e.marks[from],e.marks[to]=e.marks[to],m
    elseif info.sacrifice then
        e.marks[info.sacrifice]=nil
        m=e.marks[to]
    else e.marks[from],e.marks[to]=nil,m end
    if info.twin then
        e.marks[info.twin].ultimatum=nil
        e.marks[info.twinTo],e.marks[info.twin]=e.marks[info.twin],nil
    end
    if info.rookFrom then
        e.marks[info.rookFrom].ultimatum=nil
        e.marks[info.rookTo],e.marks[info.rookFrom]=e.marks[info.rookFrom],nil
    end
    m.offered=b:attacked(to,other[side],rules) and e.turn+1 or nil
    G.after(r,side,info,to,damage)
    P.after(r,event,gain,damage,G.give)
    if b.again and #b:legal(Effects.rules(r))==0 then b:pass() end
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
    local winner,reason=r.board:result(Effects.rules(r))
    -- A pending queen can restore mating material. Checkmate and stalemate
    -- still resolve immediately, before any future turn can begin.
    if reason=="material" and (r.effects.players.w.phoenix or r.effects.players.b.phoenix) then return end
    return winner,reason
end

return Effects
