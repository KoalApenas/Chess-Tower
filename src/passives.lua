-- Deterministic match events shared by the referee and each client.
-- All counters live with the player or the piece, so an offline save between
-- the two halves of a turn preserves the exact same opportunities.
local Cards=require("src.cards")
local P={}
local other={w="b",b="w"}
local center={"d4","e4","d5","e5"}
local values={P=1,N=3,B=3,R=5,Q=9,K=0}
local steps={{1,2},{2,1},{2,-1},{1,-2},{-1,-2},{-2,-1},{-2,1},{-1,2}}

local function owner(piece)
    return piece:upper()==piece and "w" or "b"
end

local function rank(side,square)
    local row=square:byte(2)-48
    return side=="w" and row or 9-row
end

local function piece(side,kind)
    return side=="w" and kind or kind:lower()
end

local function available(player,id)
    return player.flags[id] and not (player.triggered and player.triggered[id])
end

local function hit(player,id)
    player.triggered=player.triggered or {}
    player.triggered[id]=(player.triggered[id] or 0)+1
end

local function seconds(r,side,amount)
    if not r.effects.infinite[side] then
        r.clocks[side]=r.clocks[side]+amount
    end
end

function P.init(r)
    local e=r.effects
    for square,m in pairs(e.marks) do
        local letter=r.board:piece(square)
        m.native=letter:upper()
        m.uid=owner(letter)..(m.home or square)
        if m.native=="Q" then m.start=square end
    end
    for _,side in ipairs({"w","b"}) do
        local p=e.players[side]
        if p.flags.C27 and (p.pocket or 0)>0 then
            seconds(r,side,math.min(30,math.floor(p.pocket)))
            hit(p,"C27")
        end
    end
end

function P.clock(r,side)
    if not r.effects then return end
    local p=r.effects.players[side]
    if available(p,"C19") and r.clocks[side]<=10 and not r.effects.infinite[side] then
        hit(p,"C19")
        seconds(r,side,math.min(40,8*#p.gambits))
    end
end

-- Keep grants that depend on a particular piece distinct from side-wide ones.
local function enable(rules,id,key,value)
    rules[id]=rules[id] or {}
    rules[id][key]=value or true
end

local movement={"C08","C17","C21","C22","C31","C32"}
function P.rules(r,rules)
    local e=r.effects
    local marksNeeded=false
    for _,side in ipairs({"w","b"}) do
        local p=e.players[side]
        for _,id in ipairs(movement) do
            if (id=="C08" and p.flags.C08 or available(p,id))
                and (id~="C31" or p.queenLost and not p.successionSpent) then
                enable(rules,id,side)
            end
        end
        if p.flags.C23 or p.flags.C03 or p.flags.C05 or p.flags.C33 or p.flags.C21 and r.board.again then
            marksNeeded=true
        end
    end
    if not marksNeeded then return end
    if r.board.again and rules.C21 and rules.C21[r.board.turn] then
        rules.C21Ready,rules.C21Side={},r.board.turn
    end
    for sq,m in pairs(e.marks) do
        local letter=r.board:piece(sq)
        if letter then
            local p=e.players[owner(letter)]
            local kind=letter:upper()
            if m.gate==e.turn and kind=="R" then enable(rules,"C03",sq) end
            if m.passport and kind=="P" then enable(rules,"C05",sq) end
            if m.native=="B" and kind=="B" and available(p,"C23") then
                if p.bishopLost then enable(rules,"C23",sq)
                else enable(rules,"bishops",sq,owner(letter)) end
            end
            if m.relicTurn==e.turn then enable(rules,"C33",sq,m.relic) end
            if rules.C21Ready and m.outpost==e.turn then enable(rules,"C21Ready",sq) end
        end
    end
end

-- Called for both captures and deaths from status effects.
function P.lost(r,letter,m,captured)
    if not m or not m.native then return end
    local p=r.effects.players[owner(letter)]
    if m.native=="B" and p.flags.C23 then p.bishopLost=true end
    if m.native=="Q" and p.flags.C31 then p.queenLost=true end
    if captured and m.native=="Q" and m.start and p.flags.phoenix and not p.phoenixUsed then
        p.phoenixUsed=true
        p.phoenix={turn=r.effects.turn+3,square=m.start,home=m.home,uid=m.uid,
            vaccine=m.vaccine,immunity=m.immunity}
    end
end

function P.start(r,give,rules)
    local e,b=r.effects,r.board
    local side=b.turn
    local p=e.players[side]
    if p.printNext then
        if give(r,side,p.printNext,"match") then hit(p,"press") end
        p.printNext=nil
    end
    local fire=p.phoenix
    if not fire or fire.turn~=e.turn then return end
    p.phoenix=nil
    local sq,queen=fire.square,piece(side,"Q")
    if b:piece(sq) or b:attacked(sq,other[side],rules(r)) then return end
    for pos in pairs(e.marks) do if b:piece(pos)==queen then return end end
    -- Trial placement catches discovered checks, including a new cannon screen.
    local trial=b:clone()
    trial:setPiece(sq,queen)
    trial.turn=other[side]
    local active=rules(r)
    if trial:inCheck(active) or trial:attacked(sq,other[side],active) then return end
    b:setPiece(sq,queen)
    e.marks[sq]={hp=3,home=fire.home,start=sq,uid=fire.uid,native="Q",
        vaccine=fire.vaccine,immunity=fire.immunity}
    b:refresh()
    hit(p,"phoenix")
end

function P.used(r,id,sq,free,temporary)
    local e,side=r.effects,r.board.turn
    local p=e.players[side]
    local m=e.marks[sq]
    if id=="G08" then m.razor=e.turn
    elseif id=="G15" then p.quiet=e.turn
    elseif id=="G16" then m.baitUntil=e.turn+3
    elseif id=="G17" then
        p.tolls=p.tolls or {}
        p.tolls[sq]=e.turn+5
    elseif id=="G27" then m.trojanUntil=e.turn+3
    elseif id=="G29" then
        p.cash=p.cash-2
        if r.side==side then r.cash=p.cash end
        p.bet=e.turn
    end
    if not free and p.flags.press and not p.printUsed and (Cards[id].rarity==2 or Cards[id].rarity==3) then
        p.printNext,p.printUsed=id,true
    end
    if not temporary and p.flags.C26 and Cards[id].rarity==1 then p.lastCommon=id end
    if p.flags.C28 and not p.C28 then
        p.names=p.names or {}
        if not p.names[id] then
            p.names[id]=true
            p.distinct=(p.distinct or 0)+1
            if p.distinct>=3 then p.C28=true hit(p,"C28") end
        end
    end
end

local function worth(p,letter,m)
    return m.value or (p.flags.valuable and 9 or values[letter:upper()])
end

local function isChecker(r,target,rules)
    local board=r.board
    for sq in pairs(r.effects.marks) do
        if board:piece(sq)==piece(board.turn,"K") then
            for _,attacker in ipairs(board:attackers(sq,other[board.turn],rules)) do
                if attacker==target then return true end
            end
            return false
        end
    end
    return false
end

local function outposts(r,side)
    local b,e=r.board,r.effects
    for sq,m in pairs(e.marks) do
        if b:piece(sq)==piece(side,"N") and rank(side,sq)>=5 then
            local row=sq:byte(2)+(side=="w" and -1 or 1)
            for _,step in ipairs({-1,1}) do
                if b:piece(string.char(sq:byte(1)+step,row))==piece(side,"P") then
                    m.outpost=e.turn
                end
            end
        end
    end
end

function P.before(r,uci,info,rules)
    local e,b=r.effects,r.board
    local from,to=uci:sub(1,2),uci:sub(3,4)
    local p=e.players[b.turn]
    local letter=b:piece(from)
    local event={side=b.turn,first=not b.again,from=from,to=to,info=info,m=e.marks[from],kind=letter:upper()}
    if event.first and available(p,"C21") then outposts(r,b.turn) end
    if info.capture then
        local victim=e.marks[info.capture]
        local target=b:piece(info.capture)
        event.victim,event.captured=victim,target:upper()
        if available(p,"C26") then event.checker=isChecker(r,info.capture,rules) end
        if event.m.razor or available(p,"C33") then
            event.higher=worth(e.players[other[b.turn]],target,victim)>worth(p,letter,event.m)
        end
    end
    return event
end

local function fork(board,side,to)
    local count=0
    for _,step in ipairs(steps) do
        local sq=string.char(to:byte(1)+step[1],to:byte(2)+step[2])
        local target=board:piece(sq)
        if target and owner(target)~=side and target:upper()~="P" then
            count=count+1
            if count==2 then return true end
        end
    end
    return false
end

local function recapture(r,event,give)
    local side,mark=event.side,event.m
    local e=r.effects
    local p=e.players[side]
    if available(p,"C13") and event.victim.reply==e.turn and event.victim.replyAt==event.info.capture then
        seconds(r,side,event.victim.replyKind=="P" and 25 or 15)
        hit(p,"C13")
    end
    mark.reply,mark.replyAt,mark.replyKind=e.turn+1,event.to,event.captured
    if event.checker and available(p,"C26") then
        seconds(r,side,30)
        if p.lastCommon then give(r,side,p.lastCommon) end
        hit(p,"C26")
    end
end

local function queenExchange(r,event)
    local e=r.effects
    if e.previousQueen==e.turn-1 and e.previousOwner~=event.side then
        for _,p in pairs(e.players) do
            if p.flags.C20 then p.C20=true hit(p,"C20") end
        end
    end
    e.previousQueen,e.previousOwner=e.turn,event.side
end

local function capture(r,event,damage,give)
    local e,side=r.effects,event.side
    local p,op=e.players[side],e.players[other[side]]
    local m,victim=event.m,event.victim
    p.captured=e.turn
    recapture(r,event,give)
    if event.kind=="K" and p.flags.C09 then
        for sq,adjacent in pairs(e.marks) do
            if adjacent~=m and owner(r.board:piece(sq))==side
                and math.abs(sq:byte(1)-event.to:byte(1))<=1 and math.abs(sq:byte(2)-event.to:byte(2))<=1 then
                adjacent.hp=math.min(3,adjacent.hp+1)
            end
        end
        hit(p,"C09")
    end
    if event.kind=="B" and m.native=="B" and not m.scored and available(p,"C14") then
        m.scored=true
        p.bishops=(p.bishops or 0)+1
        if p.bishops==2 then give(r,side,"common") hit(p,"C14") end
    end
    if victim.native=="Q" then queenExchange(r,event) end
    if victim.native=="N" and available(op,"C24") then
        if not give(r,other[side],"pawnLeap") then seconds(r,other[side],15) end
        hit(op,"C24")
    end
    if event.kind~="K" and event.captured~="P" and event.higher and not p.relicAssigned and available(p,"C33") then
        m.relic,m.relicTurn=event.captured,e.turn+2
        p.relicAssigned=true
    end
    if event.first and m.razor==e.turn and event.kind=="P" and event.higher then
        seconds(r,side,25)
        hit(p,"G08")
    end
    if event.first and p.bet==e.turn and (event.kind=="N" or event.kind=="B") then
        p.cash=p.cash+2
        if side==r.side then r.cash=p.cash end
        give(r,side,"move2")
        hit(p,"G29")
    end
    if victim.baitUntil and victim.baitUntil>=e.turn then
        seconds(r,other[side],35)
        hit(op,"G16")
    end
    if victim.native=="R" and available(op,"C25") then
        if event.kind~="K" then damage(r,event.to,2,"crack") end
        hit(op,"C25")
    end
    if victim.trojanUntil and victim.trojanUntil>=e.turn and event.kind~="K" then
        damage(r,event.to,2,"crack")
        hit(op,"G27")
    end
end

local function toll(r,side,sq)
    local op=r.effects.players[other[side]]
    if op.tolls and op.tolls[sq] then
        op.tolls[sq]=nil
        local remaining=r.clocks[side]
        if remaining>1 and not r.effects.infinite[side] then
            r.clocks[side]=math.max(1,remaining-15)
            P.clock(r,side)
        end
        hit(op,"G17")
    end
end

local function relay(r,event)
    local p=r.effects.players[event.side]
    local m=event.m
    m.uid=m.uid or event.side.."_"..event.to..r.effects.turn
    p.relay=p.relay or {}
    for i,uid in ipairs(p.relay) do
        if uid==m.uid then
            for _=1,i do table.remove(p.relay,1) end
            break
        end
    end
    table.insert(p.relay,m.uid)
    if #p.relay==4 then seconds(r,event.side,40) hit(p,"C12") end
end

local function arrived(r,event,sq)
    local e,b,side=r.effects,r.board,event.side
    local p,m=e.players[side],e.marks[sq]
    toll(r,side,sq)
    if not m then return end
    local row=rank(side,sq)
    if row==6 and b:piece(sq)==piece(side,"P") then m.sixth=e.turn end
    if row==2 and m.native=="B" and p.flags.C01 and not m.fianchetto
        and (sq:sub(1,1)=="b" or sq:sub(1,1)=="g") and b:piece(sq)==piece(side,"B") then
        seconds(r,side,30)
        m.fianchetto=true
        hit(p,"C01")
    end
end

function P.after(r,event,gain,damage,give)
    local e,side=r.effects,event.side
    local p=e.players[side]
    local special,info=event.info.special,event.info
    -- Paper Crown removes a rook and transforms a stationary pawn. Neither
    -- lands on a square, nor counts as the opening move of a relay.
    if info.sacrifice then p.relay=nil return end
    if event.first and available(p,"C12") then relay(r,event) end
    if event.kind=="Q" then p.queenMoved=true end
    if special and special:sub(1,1)=="C" then
        hit(p,special)
        if special=="C05" then event.m.passport=nil end
        if special=="C33" then event.m.relicTurn=nil end
    end
    if info.rookTo and p.flags.C03 then e.marks[info.rookTo].gate=e.turn+2 end
    if info.rookTo and available(p,"tripleCrown") then
        if r.game==1 then gain(r,side,8)
        elseif r.game==2 then give(r,side,"rare")
        elseif r.game==3 then seconds(r,side,90) end
        hit(p,"tripleCrown")
    end
    if event.captured then capture(r,event,damage,give) end
    arrived(r,event,event.to)
    if info.swap then arrived(r,event,event.from) end
    if info.twinTo then arrived(r,event,info.twinTo) end
    if event.kind=="P" and rank(side,event.to)==6 and p.queenLost then p.successionSpent=true end
    if info.twinTo and rank(side,info.twinTo)==6 and p.queenLost then p.successionSpent=true end
    if available(p,"C15") and r.board:piece(event.to)==piece(side,"N") and fork(r.board,side,event.to) then
        gain(r,side,5)
        hit(p,"C15")
    end
end

local function rentals(r,side,gain)
    local p=r.effects.players[side]
    if not p.flags.C02 then return end
    p.rent=p.rent or {}
    for _,sq in ipairs(center) do
        if (not p.triggered or (p.triggered.C02 or 0)<3) and not p.rent[sq]
            and r.board:piece(sq)==piece(side,"N") then
            p.rent[sq]=true
            gain(r,side,1)
            hit(p,"C02")
        end
    end
end

function P.finish(r,side,gain,give)
    local e,b=r.effects,r.board
    local p=e.players[side]
    p.turns=(p.turns or 0)+1
    if p.flags.C11 and p.turns==5 and not p.queenMoved then p.C11=true hit(p,"C11") end
    local quadrants,n={},0
    local passport
    for sq,m in pairs(e.marks) do
        if m.trojanUntil==e.turn then m.trojanUntil=nil end
        if m.baitUntil==e.turn then m.baitUntil=nil end
        local letter=b:piece(sq)
        if letter and owner(letter)==side then
            local row=rank(side,sq)
            if p.flags.C35 then
                local k=(sq:byte(1)>100 and 1 or 0)+(row>4 and 2 or 0)
                if not quadrants[k] then quadrants[k],n=true,n+1 end
            end
            if letter:upper()=="P" then
                if available(p,"C04") and row~=2 and b:piece(string.char(sq:byte(1)+1,sq:byte(2)))==letter then
                    p.C04=true
                    hit(p,"C04")
                end
                if p.flags.C05 and not p.passportGiven and m.sixth==e.turn and row==6
                    and (not passport or sq<passport) then passport=sq end
            elseif letter:upper()=="R" and row==7 and available(p,"C07") then
                gain(r,side,2)
                hit(p,"C07")
            end
        end
    end
    if passport then
        e.marks[passport].passport=true
        p.passportGiven=true
    end
    if n==4 and available(p,"C35") then give(r,side,"rare") hit(p,"C35") end
    local nextSide=other[side]
    local tolls=e.players[nextSide].tolls
    if tolls then
        for sq,expires in pairs(tolls) do if expires<=e.turn then tolls[sq]=nil end end
    end
    rentals(r,nextSide,gain)
end

function P.check(r,side,check,gain)
    local e=r.effects
    local p=e.players[side]
    if p.quiet==e.turn-1 and not check and p.captured~=p.quiet and not (p.triggered and p.triggered.G15) then
        for _,sq in ipairs(center) do
            if r.board:piece(sq)==piece(side,"N") then
                gain(r,side,3)
                hit(p,"G15")
                break
            end
        end
    end
end

return P
