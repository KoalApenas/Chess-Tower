-- Additional geometries use the same 10 x rank + file squares as Chess.
-- This module only proposes destinations. Chess performs the final king
-- safety check and owns all mutations of the board.
local M = {}
local names, owner, kind, squares
function M.setup(n,o,k,s)
    names,owner,kind,squares=n,o,k,s
end

local function marked(map,p)
    return map and map[names[p]]
end
local function enabled(map,side)
    return map and map[side]
end

function M.active(r)
    return r.C03 or r.C05 or r.C08 or r.C17 or r.C21 or r.C22 or r.C23 or r.bishops or r.C31 or r.C32 or r.C33
        or r.G01 or r.G02 or r.G03 or r.G04 or r.G05 or r.G06 or r.G07 or r.G10 or r.G11
        or r.G21 or r.G22 or r.G23 or r.G24 or r.G25 or r.G26 or r.G28 or r.G31 or r.G32
        or r.G33 or r.G34 or r.G35
end

-- Relic (C33) expires as the turn ends. In particular a rook copied for
-- one turn cannot continue giving rook checks on the opponent's turn.
local permanent={"C03","C05","C08","C17","C21","C22","C23","bishops","C31","C32","G10","G11","G28"}
function M.keep(out,r)
    for _,key in ipairs(permanent) do out[key]=r[key] end
end

-- Keep simulation of continuations and replies independent of live card state.
local marks={"C03","C05","C21Ready","C23","bishops","C33","G10","G11","G28"}
local single={"G01","G02","G03","G04","G05","G06","G07","G21","G22","G23","G24","G25","G26","G31","G32","G33","G34","G35"}
function M.shift(out,r,from,to,info,side)
    for _,id in ipairs(single) do out[id]=nil end
    local card=info and info.special
    for _,key in ipairs(marks) do
        local map=r[key]
        if key=="C21Ready" and info and info.outposts then
            map=info.outposts
            out.C21Side=side
        end
        if map then
            local nextMap={}
            for sq,v in pairs(map) do
                local dest=sq
                if sq==from then
                    dest=to
                    if key==card or info and info.sacrifice then dest=nil end
                elseif sq==to then
                    dest=info and info.swap and from or nil
                    if info and info.sacrifice then dest=to end
                elseif info then
                    if sq==info.capture then dest=nil
                    elseif sq==info.twin then dest=info.twinTo
                    elseif sq==info.rookFrom then dest=info.rookTo end
                end
                if dest then nextMap[dest]=v end
            end
            out[key]=nextMap
        end
    end
    local widow=info and info.capture and r.bishops and r.bishops[info.capture]
    if widow then
        out.C23=out.C23 or {}
        for sq,team in pairs(out.bishops) do
            if team==widow then out.C23[sq],out.bishops[sq]=true,nil end
        end
    end
    if side and (card=="C17" or card=="C21" or card=="C22" or card=="C32") then
        out[card]={w=r[card].w,b=r[card].b}
        out[card][side]=nil
    end
    if side and info and info.succession then
        out.C31={w=r.C31.w,b=r.C31.b}
        out.C31[side]=nil
    end
end

local function rank(pos) return math.floor(pos/10) end
local function direction(side) return side=="w" and 1 or -1 end
local function sign(n) return n<0 and -1 or n>0 and 1 or 0 end
local function distance(a,b)
    return math.max(math.abs(a%10-b%10),math.abs(rank(a)-rank(b)))
end
local function clear(cells,a,b,step)
    for sq=a+step,b-step,step do
        if cells[sq] then return false end
    end
    return true
end

-- The screen may be of either colour. Always count physical pieces, even
-- those marked Intangible: that card must not buy a second screen.
function M.beyondScreen(cells,screen,step)
    local p=screen+step
    while names[p] and not cells[p] do p=p+step end
    if names[p] then return p end
end

function M.phalanx(cells,from,side)
    local pawn=side=="w" and "P" or "p"
    return rank(from)~=(side=="w" and 7 or 2) and cells[from]==pawn
        and (cells[from-1]==pawn or cells[from+1]==pawn)
end

function M.curfew(r,p)
    return r.G28 and (r.G28[names[p]] or r.G28[names[p]:sub(1,1)])
end

function M.swap(card)
    return card=="C22" or card=="G24" or card=="G31"
end

function M.ends(card)
    return M.swap(card) or card=="G32" or card=="G34" or card=="G35"
end

local function passed(cells,pos,side)
    local forward=direction(side)*10
    local enemy=side=="w" and "p" or "P"
    local p=pos+forward
    while names[p] do
        if cells[p-1]==enemy or cells[p]==enemy or cells[p+1]==enemy then return false end
        p=p+forward
    end
    return true
end

local function fortress(cells,r,side,pos)
    if not enabled(r.C21,side) then return false end
    if r.C21Ready and (not r.C21Side or r.C21Side==side) then return marked(r.C21Ready,pos) end
    if (rank(pos)>=5)~=(side=="w") then return false end
    local pawn=side=="w" and "P" or "p"
    local rear=pos-10*direction(side)
    return cells[rear-1]==pawn or cells[rear+1]==pawn
end

-- Extra moves keep the eligibility of the knights that began this turn
-- on an outpost. Landing on a new outpost only helps on the next turn.
function M.outposts(cells,r,side)
    local ready={}
    local knight=side=="w" and "N" or "n"
    for p,letter in pairs(cells) do
        if letter==knight and fortress(cells,r,side,p) then ready[names[p]]=true end
    end
    return ready
end

local function connected(cells,pos)
    for _,d in ipairs({-10,10,-1,1}) do
        local t=pos+d
        while names[t] and not cells[t] do t=t+d end
        if cells[t]==cells[pos] then return true end
    end
    return false
end

-- One common geometry check for both captures and attacks. It ignores
-- occupancy at the destination so it can also identify defended squares.
local function extension(cells,r,side,a,b,k)
    local dx,dy=b%10-a%10,rank(b)-rank(a)
    local x,y=math.abs(dx),math.abs(dy)
    local sx,sy=sign(dx),10*sign(dy)
    local turn=k=="P" and (marked(r.pawnLeap,a) or marked(r.yin,a) or marked(r.mistress,a))
    if a==b or turn then return end
    if k=="B" then
        if marked(r.C23,a) and x+y==1 then return "C23" end
        if enabled(r.C32,side) and x+y==8 and y>0 then
            local step=-sx
            local free=true
            for i=1,y-1 do
                local p=rank(a)*10+sy*i+(a%10-1+i*step)%8+1
                if cells[p] then free=false break end
            end
            if free then return "C32" end
        end
        if marked(r.G22,a) and x==y and x>=2 then
            local last=b-sx-sy
            if owner[cells[last]]==side and clear(cells,a,last,sx+sy) then return "G22" end
        end
    elseif k=="N" then
        if x==2 and y==0 and fortress(cells,r,side,a) then return "C21" end
        if marked(r.G23,a) and x*y==3 then return "G23" end
    elseif k=="R" and marked(r.G21,a) and x>0 and y>0 and x+y<=3 then
        if y==1 and not cells[a+dx] and clear(cells,a,a+dx,sx)
            or x==1 and not cells[a+dy*10] and clear(cells,a,a+dy*10,sy) then return "G21" end
    end
    local relic=kind[marked(r.C33,a)]
    -- A borrowed piece move cannot skip straight to a promotion or leave
    -- an unpromoted pawn on its own back rank. Normal pawn moves still work.
    if relic and k=="P" and (rank(b)==1 or rank(b)==8) then return end
    local shadow=(k=="B" or k=="R") and marked(r.G33,a)
    if relic=="N" and x*y==2 then return "C33" end
    if (shadow or relic=="Q") and (x==0 or y==0 or x==y)
        or relic=="R" and (x==0 or y==0) or relic=="B" and x==y then
        if clear(cells,a,b,sx+sy) then return shadow and "G33" or "C33" end
    end
end

local function canStrike(r,k,side,p)
    return marked(r.C33,p)
        or k=="N" and (enabled(r.C21,side) or marked(r.G23,p))
        or k=="B" and (marked(r.C23,p) or enabled(r.C32,side) or marked(r.G22,p) or marked(r.G33,p))
        or k=="R" and (marked(r.G21,p) or marked(r.G33,p))
end

function M.attackCards(r,side)
    return enabled(r.C21,side) or r.C23 or enabled(r.C32,side) or r.C33
        or r.G21 or r.G22 or r.G23 or r.G33
end

function M.attacked(cells,pos,side,rules,collect)
    for p,piece in pairs(cells) do
        local k=kind[piece]
        if owner[piece]==side and canStrike(rules,k,side,p) and extension(cells,rules,side,p,pos,k) then
            if collect then collect[p]=true else return true end
        end
    end
    return false
end

local function bridge(board,r,from,rook,attacked)
    local cells,side=board.cells,board.turn
    local enemy=side=="w" and "b" or "w"
    if not rook or owner[cells[rook]]~=side or kind[cells[rook]]~="R" or marked(r.frozen,rook)
        or distance(from,rook)>(marked(r.G11,rook) and 3 or 5)
        or (from%10~=rook%10 and rank(from)~=rank(rook)) then return false end
    local step=sign(rook-from)*(from%10==rook%10 and 10 or 1)
    if not clear(cells,from,rook,step) or attacked(cells,from,enemy,r) then return false end
    local king,ok=cells[from],true
    cells[from]=nil
    for sq=from+step,rook-step,step do
        if attacked(cells,sq,enemy,r) then ok=false break end
    end
    cells[from]=king
    return ok
end

-- Moves that replace a standard UCI displacement must be proposed first.
function M.priority(board,r,from,add)
    local cells,side=board.cells,board.turn
    local step=direction(side)*10
    if board.again or kind[cells[from]]~="P" or M.curfew(r,from)
        or marked(r.yin,from) or marked(r.pawnLeap,from) or marked(r.mistress,from) then return end
    local to=from+step
    if marked(r.G26,from) and names[to+step] and not cells[to+step] and rank(to+step)~=(side=="w" and 8 or 1) then
        add(from,to+step,nil,nil,"G26")
    end
    if r.G32 and names[to] and not cells[to] and rank(to)~=(side=="w" and 8 or 1) then
        for d=-1,1,2 do
            local twin=from+d
            if cells[twin]==cells[from] and marked(r.G32,twin) and not cells[twin+step]
                and not M.curfew(r,twin) and not marked(r.frozen,twin) and not marked(r.yin,twin)
                and not marked(r.pawnLeap,twin) and not marked(r.mistress,twin) then
                add(from,to,twin,twin+step,"G32")
            end
        end
    end
end

function M.moves(board,r,from,add,attacked)
    local side,cells=board.turn,board.cells
    local k=kind[cells[from]]
    local step=direction(side)*10
    local home=side=="w" and 1 or 8
    local row=rank(from)
    local first=not board.again
    local function quiet(to,id)
        if names[to] and not cells[to] then add(from,to,nil,nil,id) end
    end
    if k=="P" then
        if marked(r.yin,from) or marked(r.pawnLeap,from) or marked(r.mistress,from) then return end
        if first and marked(r.G01,from) and row==home+step/10 then
            quiet(from-1,"G01") quiet(from+1,"G01")
        end
        if first and marked(r.G02,from) and math.abs(row-home)>2 then quiet(from-step,"G02") end
        if (first and marked(r.G03,from) or marked(r.C05,from)) and row~=(side=="w" and 7 or 2) then
            local id=first and marked(r.G03,from) and "G03" or "C05"
            quiet(from+step-1,id) quiet(from+step+1,id)
        end
        if enabled(r.C17,side) and (row>=5)==(side=="w") and passed(cells,from,side) then
            quiet(from-1,"C17") quiet(from+1,"C17")
        end
    elseif k=="N" then
        if enabled(r.C08,side) and row==home then
            local pawn=side=="w" and "P" or "p"
            if cells[10*home+step+1]==pawn and cells[10*home+step+8]==pawn then quiet(from+step,"C08") end
        end
        if first and marked(r.G04,from) then
            for _,d in ipairs({-11,-10,-9,-1,1,9,10,11}) do
                if distance(from+d,board.kings[side])==1 then quiet(from+d,"G04") end
            end
        end
        if first and marked(r.G07,from) then quiet(from-2*step,"G07") end
    elseif k=="B" and first and marked(r.G06,from) then
        quiet(from-1,"G06") quiet(from+1,"G06")
    elseif k=="R" then
        if marked(r.C03,from) or first and marked(r.G05,from) then
            for _,d in ipairs({-11,-9,9,11}) do quiet(from+d,marked(r.C03,from) and "C03" or "G05") end
        end
        if first and marked(r.G25,from) and (from%10==1 or from%10==8) then
            quiet(from+(from%10==1 and 7 or -7),"G25")
        end
        if row>1 and row<8 and enabled(r.C22,side) and cells[from+step]==(side=="w" and "P" or "p")
            and not marked(r.frozen,from+step) and connected(cells,from) then
            add(from,from+step,nil,nil,"C22")
        end
        if first and marked(r.G24,from) then
            for d=-1,1,2 do
                local t=from+d
                while names[t] and not cells[t] do t=t+d end
                if kind[cells[t]]=="B" and owner[cells[t]]==side and not marked(r.frozen,t) then
                    add(from,t,nil,nil,"G24")
                end
            end
        end
        if first and marked(r.G34,from) then
            for _,to in ipairs(squares) do
                if (rank(to)>=5)==(side=="w") and cells[to]==(side=="w" and "P" or "p")
                    and not marked(r.frozen,to) then add(from,to,nil,nil,"G34") end
            end
        end
    elseif k=="K" and first and r.G31 then
        for _,to in ipairs(squares) do
            if marked(r.G31,to) and bridge(board,r,from,to,attacked) then add(from,to,nil,nil,"G31") end
        end
    end
    if first and (k=="B" or k=="N") and marked(r.G35,from) then
        for file=1,8 do quiet(home*10+file,"G35") end
    end
    if canStrike(r,k,side,from) then
        for _,to in ipairs(squares) do
            if owner[cells[to]]~=side and kind[cells[to]]~="K" then
                local id=extension(cells,r,side,from,to,k)
                if id and (first or id:sub(1,1)=="C") then add(from,to,nil,nil,id) end
            end
        end
    end
end

return M
