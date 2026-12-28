local E=require('src.effects')
local Cards=require('src.cards')
local Book=require('src.grimoire')
local A={}
local builds={
    "battery rookMan press C07 C25 quake hammer antidote grimoire",
    "phalanx doublePawn extraPawn C04 C17 grimoire poison hammer freeze",
    "press battery strongVirus zombie C25 quake grimoire virus hammer",
    "tripleCrown C03 C22 C07 battery grimoire freeze poison hammer",
    "phoenix queenKnight C31 sacrifice check grimoire poison freeze ultimatum",
    "council C15 doubleKnight C23 tripleCrown C32 grimoire poison freeze",
    "wormhole doubleKnight C15 C24 C21 press grimoire poison freeze",
    "ultimatum press phoenix queenKnight C33 C31 grimoire virus freeze",
    "compass battery C07 rookMan press C33 grimoire freeze poison",
    "battery C25 rookMan press phoenix grimoire quake dose hammer",
    "wormhole phalanx doubleKnight extraPawn C35 C21 grimoire freeze ultimatum",
    "council battery doubleKnight press C15 phoenix grimoire quake hammer",
}
if os.getenv("CT_ADAPT")=="1" then builds[4]=builds[4]:gsub("freeze","quake") end
local buy={freeze=8,virus=8,poison=7,quake=7,grimoire=10,ultimatum=10,
    antidote=6,dose=8,immunity=8,vaccine=8,
    hammer=5,time=2,time2=4,time4=6,infinity=7,cavalier=4}
function A.shop(r,n,log)
    for i=#r.gambits,1,-1 do assert(r:remove('gambits',i)) end
    for i=#r.jokers,1,-1 do assert(r:remove('jokers',i)) end
    if r.token=='discount' and r:canBuy('token') then assert(r:buy('token')) end
    for k=1,2 do
        local pick,best=nil,-1
        for i,id in ipairs(r.offers) do
            if buy[id] and buy[id]>best and r:canBuy('offers',i) then pick,best=i,buy[id] end
        end
        if pick then assert(r:buy('offers',pick)) return end
        if k==1 and r.cash>=r:price()+8 then assert(r:reroll()) end
    end
    if r:canBuy("packs",1) then
        assert(r:buy("packs",1))
        local best,pick=0
        for i,id in ipairs(r.pack.choices) do
            if (buy[id] or 0)>best then best,pick=buy[id],i end
        end
        if pick then assert(r:take(pick)) end
        if r.pack then assert(r:skip()) end
    end
end
function A.setup(r,n,log)
    for id in builds[n]:gmatch("%w+") do assert(r:add(id),id) end
    log("LOAN",builds[n])
end

local function copy(t)
    if type(t)~='table' then return t end
    local z={}
    for k,v in pairs(t) do z[k]=copy(v) end
    return z
end
local function clone(r)
    local s={side=r.side,game=r.game,mode=r.mode,board=r.board:clone(),effects=copy(r.effects),cash=r.cash,
        clocks=copy(r.clocks),san={r.san[#r.san] or ""},moves={}}
    s.gambits=s.effects.players[s.side].gambits
    return s
end
local function test(r,i,t,c)
    local s=clone(r)
    if E.use(s,i,t,c,0) then return s end
end
local function own(p,side) return p and (p==p:upper())==(side=="w") end
local function other(side) return side=="w" and "b" or "w" end
local function sq(x) return string.char(96+x%10)..math.floor(x/10) end
local function mirror(s,x)
    return s=="w" and x or x:gsub("%d",function(d) return tostring(9-d) end)
end
local value={P=1,N=3.2,B=3.2,R=5,Q=9,K=0}
local function val(p) return p and value[p:upper()] or 0 end
local function mat(b,side)
    local total=0
    for _,p in pairs(b.cells) do total=total+val(p)*(own(p,side) and 1 or -1) end
    return total
end
local function threat(b,rules,side)
    local us,them=0,0
    for i,p in pairs(b.cells) do
        local pos=sq(i)
        if own(p,side) then
            if b:attacked(pos,other(side),rules) then them=them+val(p) end
        elseif b:attacked(pos,side,rules) then
            us=us+val(p)*(b:attacked(pos,other(side),rules) and .46 or 1.0)
        end
        if own(p,other(side)) and p:upper()=="P" then
            local advance=tonumber(mirror(side,pos):sub(2))
            if advance>=2 and advance<=4 then
                local step=side=="w" and -10 or 10
                local defenders=b:attacked(pos,side,rules)
                local stops=b.cells[i+step] or b:attacked(sq(i+step),side,rules)
                local weight=({[2]=75,[3]=49,[4]=18})[advance]
                them=them+weight*(stops and .24 or 1)*(defenders and .72 or 1)
            end
        end
    end
    return us*.16-them*.06
end
local function exposure(b,rules,side,replies)
    local danger=0
    local k=sq(b.kings[side])
    for _,u in ipairs(replies) do
        local src,dst=u:sub(1,2),u:sub(3,4)
        local a,v=b:piece(src),b:piece(dst)
        local gain=own(v,side) and val(v) or 0
        if gain>0 and b:attacked(dst,side,rules) then gain=gain-.84*val(a) end
        if u:sub(5)=="q" then gain=gain+8 end
        local x,y=math.abs(k:byte(1)-dst:byte(1)),math.abs(k:byte(2)-dst:byte(2))
        if x==0 or y==0 or x==y or x*y==2 then
            local _,san=b:clone():play(u,rules)
            if san:find("#") then return 550 end
            if san:find("+",1,true) then gain=gain+.38 end
        end
        danger=math.max(danger,gain)
    end
    return danger
end
local function score(r,u,side,rules)
    local s=clone(r)
    assert(E.play(s,u),u)
    local b=s.board
    local f=E.rules(s)
    local replies=b:legal(f)
    if not b.again and #replies==0 then
        if not b:inCheck(f) then return -1 end
        return b.turn==side and -1000 or 1000
    end
    local q=mat(b,side)-mat(r.board,side)
    if b.turn==other(side) then
        q=q-exposure(b,f,side,replies)
        if b:inCheck(f) then q=q+.7+2/#replies end
    elseif r.board.turn==side then
        local future=0
        for _,step in ipairs(replies) do
            local v=b:piece(step:sub(3,4))
            local _,san=b:clone():play(step,f)
            if san:find("#") then return 999 end
            future=math.max(future,own(v,other(side)) and val(v) or 0)
        end
        q=q+.6*future+.15
    end
    q=q+threat(b,f,side)
    if u~='pass' and r.board.turn==side then
        local from,to=u:sub(1,2),u:sub(3,4)
        local info=r.board:moveInfo(u,rules)
        local kind=r.board:piece(from):upper()
        local x,y=to:byte(1)-96,tonumber(mirror(side,to):sub(2))
        q=q-.07*(math.abs(x-4.5)+math.abs(y-4.5))
        if info.rookTo then q=q+2.3 end
        if info.portal then q=q+1.9 end
        if info.special=="battery" and val(r.board:piece(to))<=1 then
            q=q-(b:attacked(to,other(side),f) and 1.3 or .35)
        end
        if info.special=="phalanx" then q=q+.15 end
        if kind=="P" then q=q+.024*y*y end
        if kind=="N" and y>=5 then q=q+.22 end
        if (kind=="N" or kind=="B") and from:sub(2)==mirror(side,"a1"):sub(2) then q=q+.42 end
        if kind=="K" and not info.rookTo and #r.moves<20 then q=q-.51 end
        local bonus=r.effects.players[side].flags
        if bonus.tripleCrown and #r.moves<10 and (from==mirror(side,"g1") or from==mirror(side,"f1")) then q=q+.6 end
        if r.moves[#r.moves-2] and r.moves[#r.moves-2]:sub(1,2)==to then q=q-.61 end
    end
    return q+(s.effects.players[side].cash-r.effects.players[side].cash)*.05-(b.repetitions>=2 and 2.5 or 0)
end
local function chooseBook(r,first,second)
    for _,o in ipairs(Book.options(r)) do
        if o.id==first then
            if not second then return o.key end
            for _,p in ipairs(Book.options(r,o.key)) do if p.id==second then return p.key end end
        end
    end
end
local function card(r,i,id,n,log)
    local side,b,e=r.side,r.board,r.effects
    local rival=other(side)
    local rules=E.rules(r)
    local function mir(s) return mirror(side,s) end
    local function try(t,c)
        local s=test(r,i,t,c)
        if s then return i,t,c end
    end
    if id=="time" or id=="time2" or id=="time4" or id=="infinity" or id=="cavalier" then return try() end
    if id=="dose" or id=="vaccine" or id=="immunity" or id=="antidote" then
        local virus=id=="dose" or id=="vaccine"
        local target,priority=nil,0
        for pos,m in pairs(e.marks) do
            local p=b:piece(pos)
            if own(p,side) and (virus and m.virus or not virus and m.poison) and val(p)>priority then
                target,priority=pos,val(p)
            end
        end
        if target then
            if id=="dose" then return try() end
            return try(target)
        end
    end
    if id=="grimoire" then
        local infected,poisoned=0,0
        for pos,m in pairs(e.marks) do
            local p=b:piece(pos)
            if own(p,side) then
                if m.virus then infected=infected+val(p) end
                if m.poison then poisoned=poisoned+val(p) end
            end
        end
        if infected>=5 then return try(nil,chooseBook(r,"dose")) end
        if poisoned>=5 then return try(nil,chooseBook(r,"antidote","poison")) end
        local k=(n==2 or n==5 or n==7 or n==11) and chooseBook(r,"freeze","poison") or chooseBook(r,"virus")
        if k then return try(nil,k) end
    end
    if id=="wormhole" and not e.wormhole then
        for _,pair in ipairs({{"c3","d5"},{"f3","e5"},{"c3","b5"},{"f3","g5"}}) do
            local t,c=mir(pair[1]),mir(pair[2])
            local s=test(r,i,t,c)
            if s then
                local f=E.rules(s)
                for _,u in ipairs(s.board:legal(f)) do
                    if u:sub(3,4)==c and s.board:moveInfo(u,f).portal then return i,t,c end
                end
            end
        end
    end
    if id=="quake" then
        local best,t=0,nil
        for x=2,7 do
            for y=5,7 do
                local center=mir(string.char(96+x)..y)
                local q=0
                for pos,m in pairs(e.marks) do
                    if E.areaHit(r,id,center,pos,i) then
                        local p=b:piece(pos)
                        q=q+val(p)*(own(p,rival) and 1 or -1)*(m.hp<3 and 3 or 1)
                    end
                end
                if q>best then t,best=center,q end
            end
        end
        if t then return try(t) end
    end
    if id=="hammer" or id=="poison" or id=="virus" or id=="freeze" then
        local best,t=0,nil
        for pos,m in pairs(e.marks) do
            local p=b:piece(pos)
            if own(p,rival) and E.canTarget(r,id,pos) then
                local q=val(p)
                if id=="hammer" and m.hp~=1 then q=0 end
                if id=="freeze" then
                    if p:upper()=="K" then q=#r.moves>9 and 7 or 0 end
                    if m.poison or m.virus then q=q+1 end
                    if b:attacked(pos,side,rules) then q=q+3 end
                elseif m.poison or m.virus then q=q*.1 end
                if (id=="poison" and m.immunity or id=="virus" and m.vaccine) then q=0 end
                if q>best then t,best=pos,q end
            end
        end
        if t then return try(t) end
    end
    if id=="ultimatum" and not e.takeover then
        local targets={}
        for pos,m in pairs(e.marks) do
            local p=b:piece(pos)
            if own(p,rival) and val(p)>=3 and not m.poison and not m.virus then
                targets[#targets+1]={sq=pos,v=val(p)}
            end
        end
        table.sort(targets,function(a,z) if a.v==z.v then return a.sq<z.sq end return a.v>z.v end)
        for j,m in ipairs(targets) do
            for k=j+1,#targets do
                if test(r,i,m.sq,targets[k].sq) then return i,m.sq,targets[k].sq end
            end
        end
    end
    if id=="compass" or id=="council" then
        local best,t,c=-1e3
        local function eval(x,y)
            local s=test(r,i,x,y)
            if not s then return end
            local f=E.rules(s)
            local q=mat(s.board,side)-mat(b,side)+threat(s.board,f,side)
            q=q-exposure(s.board,f,side,s.board:legal(f))
            if q>best then best,t,c=q,x,y end
        end
        if id=="compass" then
            for x=2,7 do for y=4,7 do
                local center=mir(string.char(96+x)..y)
                eval(center,"l") eval(center,"r")
            end end
        else
            for pos in pairs(e.marks) do
                local p=b:piece(pos)
                if own(p,side) and p:upper()=="Q" then
                    local close={}
                    for x=-1,1 do for y=-1,1 do
                        local u=string.char(pos:byte(1)+x,pos:byte(2)+y)
                        if u:match("^[a-h][1-8]$") and not b:piece(u) then close[#close+1]=u end
                    end end
                    for _,b1 in ipairs(close) do for _,n1 in ipairs(close) do if b1~=n1 then eval(pos,b1..n1) end end end
                end
            end
        end
        if t and best>=-.4 then return i,t,c end
    end
end
local order={"dose","vaccine","immunity","antidote","grimoire","quake","hammer","virus","poison","time","time2","time4","infinity","ultimatum","council","compass","wormhole","cavalier","freeze"}
function A.act(r,can,n,log)
    local b,side=r.board,r.side
    local rules=E.rules(r)
    local legal=b:legal(rules)
    if b.again then legal[#legal+1]="pass" end
    local best,move=-math.huge,nil
    for _,u in ipairs(legal) do
        local v=score(r,u,side,rules)
        if v>best then best,move=v,u end
    end
    if can and best<990 then
        for _,id in ipairs(order) do
            for i,g in ipairs(r.gambits) do
                if id==g then
                    local i1,t,k=card(r,i,g,n,log)
                    if i1 then return i1,t,k end
                end
            end
        end
        local function ask(u)
            local m=mirror(side,u)
            if b:moveInfo(m,rules) and score(r,m,side,rules)>-1.3 then return m end
        end
        if best<2 and r:has("council") and #r.moves<8 then
            local step=ask("e2e4") or ask("d2d4")
            if step then return step end
        end
        if best<1 and r:has("tripleCrown") and #r.moves<10 then
            local step=ask("e1g1") or ask("e2e4") or ask("g1f3") or ask("f1c4") or ask("f1e2")
            if step then return step end
        end
    end
    return assert(move)
end
return A
