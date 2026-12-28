local E=require("src.effects")
local G=require("src.gambits")
local T=require("src.tactics")
local Cards=require("src.cards")
local M={}
local Book=require("src.grimoire")
local decks={
 {"battery phoenix C25 rookMan","grimoire G09 freeze ultimatum"},
 {"press phalanx doublePawn zombie","virus wormhole promote compass"},
 {"tripleCrown evilRook doubleKnight queenKnight","G09 promote freeze grimoire"},
 {"phoenix doubleKnight queenKnight C33","council promote freeze ultimatum"},
 {"press C15 doubleKnight evilRook","quake hammer G09 grimoire"},
 {"battery rookMan C07 doubleKnight","compass freeze promote ultimatum"},
 {"tripleCrown C03 phalanx doubleKnight","wormhole freeze promote pandemic"},
 {"tripleCrown phalanx C03 doubleKnight","G09 grimoire promote freeze"},
 {"phoenix evilRook C15 doubleKnight","wormhole council freeze promote"},
 {"press C09 zombie strongVirus","quake pandemic G09 grimoire"},
 {"phalanx doublePawn zombie strongVirus","compass ultimatum pandemic G09"},
 {"battery rookMan doubleKnight queenKnight","wormhole freeze promote grimoire"}
}
if os.getenv("CT_ADAPT")=="1" then decks[12][2]=decks[12][2]:gsub("grimoire","ultimatum") end
local strength={battery=120,phalanx=112,press=85,phoenix=106,tripleCrown=86,
 compass=77,council=81,ultimatum=109,wormhole=88,grimoire=113,quake=93,extraPawn=103,evilRook=114,doublePawn=105,doubleKnight=100,
 G23=90,G33=83,G34=82,G32=66,G29=76,G26=63,G22=75,G21=70,
 G10=50,G11=48,G28=62,G17=52,G08=47,G16=58,G27=65,G09=46,G15=42,
 hammer=60,freeze=92,poison=84,virus=81,dose=56,antidote=51,pawnLeap=69,
 C32=92,C33=90,C31=85,C21=73,C24=77,C26=76,C23=81,C15=78,C04=74,C13=65,
 C25=76,C35=80,C28=71,C12=65,C01=60,C09=59,C14=62,C29=53,C19=51,C30=57,
 check=80,refund=77,goldP=65,goldN=66,goldB=66,queenKnight=95,rookMan=89}
local function score(id) return strength[id] or 0 end
local queued
function M.setup(r,n,log)
    queued=nil
    for k,group in ipairs({"jokers","gambits"}) do
        -- Four test slots. Keep the strongest purchase or reward as the fifth.
        local best=0
        for i,id in ipairs(r[group]) do
            if score(id)>score(r[group][best]) and (k==2 or not decks[n][k]:find(id,1,true)) then best=i end
        end
        for i=#r[group],1,-1 do if i~=best then assert(r:remove(group,i)) end end
        for id in decks[n][k]:gmatch("%w+") do
            local price=0
            if k==2 and r:has("press") and (id=="virus" or id=="quake") and r.cash>=r:cost(id) then
                -- Fixed test offers are billed to the player's balance.
                price=r:cost(id)
                r.cash=r.cash-price
                log("LAB-PAID",id,price,r.cash)
            end
            assert(r:add(id,price))
        end
    end
    log("BUILD-B",n,table.concat(r.jokers,","),table.concat(r.gambits,","))
end
function M.shop(r,n,log)
    -- Remove loaned cards without resale. Unspent paid cards remain.
    for _,group in ipairs({"jokers","gambits"}) do
        for i=#r[group],1,-1 do if r.paid[group][i]==0 then r:remove(group,i) end end
    end
    if r.perks.mirror and r:mirror("gambits",1) then log("MIRROR",r.gambits[1]) end
    local function pack()
        while r.pack do
            local best,max=nil,0
            for k,id in ipairs(r.pack.choices) do
                if score(id)>max and r:canTake(k) then best,max=k,score(id) end
            end
            if best then assert(r:take(best)) else assert(r:skip()) end
        end
    end
    if r:collect() then log("COLLECT") pack() end
    local reserve=decks[n][1]:find("press") and 5 or 0
    if r:canBuy("token") and r.cash>=r:cost(r.token)+reserve and (r.token=="discount" or r.token=="luck" and n<=9) then r:buy("token") end
    local function offers()
        for i,id in ipairs(r.offers) do
            if score(id)>56 and r:canBuy("offers",i) and r.cash>=r:cost(id)+reserve then r:buy("offers",i) end
        end
    end
    offers()
    if r.cash>18 and r:reroll() then offers() end
    for i=1,2 do
        if r:canBuy("packs",i) and r.cash>=r:cost(r.packs[i])+reserve and (n>10 or r.cash-r:cost(r.packs[i])>=7) then r:buy("packs",i) pack() end
    end
end
local function copy(t)
    if type(t)~="table" then return t end
    local a={}
    for k,v in pairs(t) do a[k]=copy(v) end
    return a
end
local function shadow(r)
    local e=copy(r.effects)
    return {has=function(self,id) for _,v in ipairs(self.gambits) do if id==v then return true end end return self.effects.players[self.side].flags[id] end,board=r.board:clone(),effects=e,side=r.side,cash=r.cash,game=r.game,mode=r.mode,ante=r.ante,clocks=copy(r.clocks),
        gambits=e.players[r.side].gambits,moves={},san={}}
end
local function attempt(r,i,sq,key)
    local s=shadow(r)
    if E.use(s,i,sq,key,0) then return s end
end
local worth={K=100,Q=9,R=5,B=3.3,N=3.2,P=1}
local function value(p) return p and worth[p:upper()] or 0 end
local function ally(p,side) return (p==p:upper())==(side=="w") end
local function center(sq) return 7-math.abs(sq:byte(1)-100.5)-math.abs(sq:byte(2)-52.5) end
local function rank(sq,side) return side=="w" and tonumber(sq:sub(2)) or 9-tonumber(sq:sub(2)) end
local function defensive(r,log,n)
    local b,side=r.board,r.side
    local enemy=side=="w" and "b" or "w"
    local rules=E.rules(r)
    local best,bestSq,top=nil,nil,0
    local function consider(i,sq,val)
        if val>top and E.canTarget(r,r.gambits[i],sq) and attempt(r,i,sq) then best,bestSq,top=i,sq,val end
    end
    for i,id in ipairs(r.gambits) do
        if id=="G17" then
            for _,sq in ipairs({"d4","e4","d5","e5"}) do
                local target=b:piece(sq)
                local pressure=b:attacked(sq,enemy,rules)
                if n>6 then
                    if pressure and target and ally(target,side) then consider(i,sq,55+value(target)) end
                else consider(i,sq,(rank(sq,side)==5 and 14 or 9)+(pressure and 4 or 0)-(target and 7 or 0)) end
            end
        elseif id=="G12" then
            for _,sq in ipairs({"d4","d5","e5","e4"}) do consider(i,sq,4+#b:attackers(sq,enemy,rules)) end
        elseif not G.motion[id] then
            for sq,m in pairs(r.effects.marks) do
                local p=b:piece(sq)
                local k=p:upper()
                if ally(p,side) then
                    if id=="antidote" and m.poison then consider(i,sq,90+value(p)) end
                    if id=="dose" and m.virus then consider(i,nil,99) end
                    if id=="G09" and (m.ultimatum or m.hp<3 or #r.moves>5) and k~="K" then consider(i,sq,5+value(p)+(3-m.hp)*11+(m.ultimatum and 250 or 0)) end
                    if (id=="G16" or id=="G27") and k=="P" and b:attacked(sq,enemy,rules) then
                        if n<=6 or rank(sq,side)>=4 and (not b:attacked(sq,side,rules) or #b:attackers(sq,enemy,rules)>=2) then
                            consider(i,sq,20+center(sq))
                        end
                    end
                else
                    if id=="G10" then consider(i,sq,12+center(sq)) end
                    if id=="G28" and k=="P" and #r.moves>=2 then consider(i,sq,5+center(sq)+rank(sq,enemy)) end
                    if id=="G11" and k=="B" and #r.moves>=4 then consider(i,sq,8+center(sq)) end
                    if id=="G14" and G.pinned(r,sq,rules) then consider(i,nil,83) end
                    if id=="G18" then consider(i,sq,70+value(p)) end
                    if id=="freeze" and k~="P" and b:attacked(sq,side,rules) then consider(i,sq,4+value(p)) end
                    if (id=="poison" or id=="virus") and not m.poison and not m.virus then consider(i,sq,14+value(p)) end
                    if id=="hammer" and m.hp==1 then consider(i,sq,78+value(p)) end
                end
            end
        end
    end
    if best then return best,bestSq end
end
local function evaluate(r,m,info)
    local b=r.board
    local from,to=m:sub(1,2),m:sub(3,4)
    local k=b:piece(from):upper()
    local side=b.turn
    local c=shadow(r)
    assert(E.play(c,m))
    local rules=E.rules(c)
    local reply=c.board:legal(rules)
    local check=c.board:inCheck(rules)
    if #reply==0 then return check and 10000 or -1 end
    local score=info.capture and value(b:piece(info.capture)) or 0
    if not c.board:piece(to) then score=score-value(b:piece(from)) end
    if #m==5 then score=score+value(m:sub(5))-1 end
    if info.sacrifice then score=score+3 end
    if info.rookTo then score=score+(r:has("tripleCrown") and 3.9 or .6) end
    if r:has("tripleCrown") and (b.castling:find(side=="w" and "K" or "k")) then
        if (from:sub(1,1)=="g" and k=="N") or (from:sub(1,1)=="f" and k=="B" and rank(from,side)==1) then score=score+.88 end
        if (from:sub(1,1)=="e" or from:sub(1,1)=="g") and k=="P" and rank(from,side)==2 then score=score+.52 end
    end
    if r:has("council") and k=="P" and rank(from,side)==2 and from:find("^[de]") then score=score+.9 end
    if info.capture and b:piece(info.capture):upper()=="R" and r:has("rookMan") and k~="K" then score=score+9-value(b:piece(from)) end
    if info.special=="phalanx" then score=score+.27 end
    if info.portal then score=score+.15 end
    if c.board.again then
        local follow=-50
        for _,u in ipairs(reply) do
            local dest=u:sub(3,4)
            local board=c.board:clone()
            local ok,san=board:play(u,rules)
            if ok then
                local bonus=value(c.board:piece(dest))
                if san:find("#",1,true) then bonus=10000
                elseif san:find("+",1,true) then bonus=bonus+.8 end
                if board:attacked(dest,board.turn,rules) then bonus=bonus-value(board:piece(dest))*.85 end
                if #u==5 then bonus=bonus+8 end
                follow=math.max(follow,bonus)
            end
        end
        return score+.18+math.max(-1,follow),c,rules,reply
    end
    if info.special then score=score+.23 end
    if check then score=score+.67+2.7/#reply end
    local worst,second=0,0
    local enemy=side=="w" and "b" or "w"
    for sq,mark in pairs(r.effects.marks) do
        local p=b:piece(sq)
        if p and ally(p,side) and mark.ultimatum and mark.ultimatum==r.effects.turn and not c.board:piece(sq) then score=score-value(p) end
    end
    if c.board.repetitions>=2 then score=score-3 end
    for _,u in ipairs(reply) do
        local src,dst=u:sub(1,2),u:sub(3,4)
        local p=c.board:piece(dst)
        if p and ally(p,side) then
            local loss=value(p)
            if c.board:attacked(dst,side,rules) then loss=loss-value(c.board:piece(src))*.86 end
            if loss>worst then second,worst=worst,loss elseif loss>second then second=loss end
        end
        if #u==5 then worst=math.max(worst,value(u:sub(5))-1) end
    end
    score=score-worst-.06*second-.014*#reply
    if k~="K" then score=score+.065*(center(to)-center(from)) end
    if k=="P" then
        local dest=rank(to,side)
        score=score+.04*dest+(dest>=6 and .7 or 0)
        if from:match("^[de]") and dest==4 then score=score+.33 end
        if r.effects.players[side].flags.C01 and from:match("^[bg]") and dest==3 then score=score+.6 end
    end
    if k=="B" and r.effects.players[side].flags.C01 and to:match("^[bg]") and rank(to,side)==2 then score=score+.95 end
    if (k=="B" or k=="N") and rank(from,side)==1 then score=score+.3 end
    if k=="N" and center(to)==6 then score=score+.3 end
    if c.board:attacked(to,side,rules) then score=score+.12 end
    return score,c,rules,reply
end
local function choose(r,can)
    local candidates={}
    local function probe(s,i,sq,key)
        local rules=E.rules(s)
        for _,m in ipairs(s.board:legal(rules)) do
            local info=s.board:moveInfo(m,rules)
            if not i or info.special==(key or r.gambits[i]) then
                local score,c,after,reply=evaluate(s,m,info)
                if r.side~=r.board.turn then score=-score end
                candidates[#candidates+1]={score=score+math.random()*.03,m=m,i=i,sq=sq,key=key,
                    info=info,c=c,rules=after,reply=reply}
            end
        end
    end
    probe(r)
    if can then
        for i,id in ipairs(r.gambits) do
            if G.motion[id] or id=="G30" or id=="pawnLeap" then
                local key=id=="G30" and G.options(r,i)[1]
                key=key and key.key or nil
                for sq in pairs(r.effects.marks) do
                    if E.canTarget(r,id,sq,key) then
                        local s=attempt(r,i,sq,key)
                        if s then probe(s,i,sq,key) end
                    end
                end
            end
        end
    end
    table.sort(candidates,function(a,b) return a.score>b.score end)
    local best,score=nil,-math.huge
    for _,a in ipairs(candidates) do
        if a.score<=score then break end
        local penalty=0
        if a.c and r.side==r.board.turn and not a.c.board.again then
            for _,m in ipairs(a.reply) do
                local next=a.c.board:clone()
                local ok,san=next:play(m,a.rules)
                if ok and san:find("#",1,true) then penalty=500 break end
                if ok and san:find("+",1,true) then penalty=.32 end
            end
        end
        if a.score-penalty>score then best,score=a,a.score-penalty end
    end
    return best
end
local function legendary(r,n,log)
    local b,side=r.board,r.side
    local enemy=side=="w" and "b" or "w"
    local rules=E.rules(r)
    local function idx(id)
        for i,v in ipairs(r.gambits) do if v==id then return i end end
    end
    local function bookKey(id,first)
        for _,v in ipairs(Book.options(r,first)) do if v.id==id then return v.key end end
    end
    local i=idx("grimoire")
    if i then
        local choice
        if n==10 then choice=bookKey("virus")
        elseif n==5 then choice=bookKey("quake")
        else choice=bookKey("poison",bookKey("freeze")) end
        if choice and attempt(r,i,nil,choice) then return i,nil,choice end
    end
    -- Preserve the most valuable piece endangered by an ultimatum.
    local top,target=0,nil
    i=idx("G09")
    if i then
        for sq,m in pairs(r.effects.marks) do
            if m.ultimatum and value(b:piece(sq))>top and attempt(r,i,sq) then
                top,target=value(b:piece(sq)),sq
            end
        end
        if target then return i,target end
    end
    i=idx("freeze")
    if i then
        local score,freeze=0
        for sq,m in pairs(r.effects.marks) do
            local p=b:piece(sq)
            if not ally(p,side) and p:upper()~="K" and not m.frozen then
                local danger=value(p)+(p:upper()=="N" and 4 or 0)
                if rank(sq,side)<=4 and danger>score and attempt(r,i,sq) then score,freeze=danger,sq end
            end
        end
        if freeze then return i,freeze end
    end
    for _,id in ipairs({"pandemic","quake"}) do
        i=idx(id)
        if i then
            local best,center=0,nil
            for x=98,103 do for y=2,7 do
                local c=string.char(x)..y
                local gain=0
                for sq,m in pairs(r.effects.marks) do
                    local piece=b:piece(sq)
                    if E.areaHit(r,id,c,sq,i) then
                        if id=="quake" then
                            gain=gain+(ally(piece,side) and -1.8 or 1)*value(piece)*(m.hp<3 and 2 or 1)
                        else
                            gain=gain+value(piece)*(m.hp<3 and 2 or 1)
                        end
                    end
                end
                if gain>best then best,center=gain,c end
            end end
            if center and attempt(r,i,center) then return i,center end
        end
    end
    i=idx("promote")
    if i then
        local best,chosen=-1000
        for sq,m in pairs(r.effects.marks) do
            local p=b:piece(sq)
            if p:upper()=="P" and ally(p,side) and not m.virus and not m.poison then
                local s=attempt(r,i,sq,"q")
                if s then
                    local nextRules=E.rules(s)
                    local score=center(sq)+(b:attacked(sq,enemy,rules) and -10 or 0)
                    for x in pairs(s.effects.marks) do
                        local victim=s.board:piece(x)
                        if not ally(victim,side) and s.board:attacked(x,side,nextRules) and not b:attacked(x,side,rules) then
                            score=score+value(victim)*(s.board:attacked(x,enemy,nextRules) and .4 or 1.3)
                        end
                    end
                    if score>best then best,chosen=score,sq end
                end
            end
        end
        if chosen then return i,chosen,"q" end
    end
    i=idx("wormhole")
    if i and not r.effects.wormhole and not b:inCheck(rules) then
        local best,from,to,move=-1
        for _,src in ipairs({"c3","f3","d2","e2","b3","g3","d4","e4"}) do
            for _,dst in ipairs({"c5","f5","d5","e5","b5","g5","d6","e6","c6","f6"}) do
                local function orient(square)
                    return side=="w" and square or square:sub(1,1)..(9-tonumber(square:sub(2)))
                end
                local a,z=orient(src),orient(dst)
                if not b:piece(a) and not b:piece(z) then
                    local s=attempt(r,i,a,z)
                    if s then
                        local active=E.rules(s)
                        local seen={}
                        for _,u in ipairs(s.board:legal(active)) do
                            if u:sub(3,4)==z then
                                local info=s.board:moveInfo(u,active)
                                if info.portal and not s.board:attacked(z,enemy,active) then
                                    local score,c,after=evaluate(s,u,info)
                                    if c then
                                        for sq in pairs(c.effects.marks) do
                                            local p=c.board:piece(sq)
                                            if not ally(p,side) and p:upper()~="K" then
                                                if c.board:attacked(sq,side,after) and not b:attacked(sq,side,rules) then score=score+.29*value(p) end
                                            end
                                        end
                                    end
                                    if score>best and score>.8 then best,from,to,move=score,a,z,u end
                                end
                            end
                        end
                    end
                end
            end
        end
        if move then queued=move log("PORTAL",from,to,move,best) return i,from,to end
    end
    i=idx("ultimatum")
    if i and not b:inCheck(rules) then
        local movable={}
        for sq,m in pairs(r.effects.marks) do
            local p=b:piece(sq)
            if not ally(p,side) and not m.poison and not m.virus and E.canTarget(r,"ultimatum",sq) then
                movable[#movable+1]={sq=sq,v=value(p)+(m.hp<3 and .03 or 0)}
            end
        end
        table.sort(movable,function(a,b) if a.v==b.v then return a.sq<b.sq end return a.v>b.v end)
        if #movable>=2 and (movable[2].v>=3 or #r.moves>12) then
            local u,v=movable[1].sq,movable[2].sq
            if attempt(r,i,u,v) then return i,u,v end
        end
    end
    i=idx("council")
    if i and (#r.moves>=8 or b:inCheck(rules)) then
        local top,queen,pair=-1000
        for sq in pairs(r.effects.marks) do
            if b:piece(sq)==(side=="w" and "Q" or "q") then
                local vacant={}
                local x,y=sq:byte(1,2)
                for dx=-1,1 do for dy=-1,1 do
                    local a=string.char(x+dx,y+dy)
                    if a:match("^[a-h][1-8]$") and not b:piece(a) then vacant[#vacant+1]=a end
                end end
                for _,bishop in ipairs(vacant) do for _,knight in ipairs(vacant) do
                    local c=bishop~=knight and attempt(r,i,sq,bishop..knight)
                    if c then
                        local active=E.rules(c)
                        local score=center(knight)*.2+center(bishop)*.11
                        for _,target in ipairs({sq,bishop,knight}) do
                            if c.board:attacked(target,enemy,active) then score=score-value(c.board:piece(target)) end
                        end
                        if score>top then top,queen,pair=score,sq,bishop..knight end
                    end
                end end
            end
        end
        if queen and top>-3 then return i,queen,pair end
    end
    i=idx("compass")
    if i and #r.moves>=6 then
        local top,middle,dir=-.8
        for x=98,103 do for y=2,7 do for _,d in ipairs({"l","r"}) do
            local square=string.char(x)..y
            local s=attempt(r,i,square,d)
            if s then
                local after=E.rules(s)
                local score=0
                for sq,m in pairs(s.effects.marks) do
                    local p=s.board:piece(sq)
                    if ally(p,side) then
                        if s.board:attacked(sq,enemy,after) then score=score-value(p)*(s.board:attacked(sq,side,after) and .18 or 1) end
                    elseif s.board:attacked(sq,side,after) then
                        score=score+value(p)*(s.board:attacked(sq,enemy,after) and .12 or .6)
                    end
                end
                if score>top then top,middle,dir=score,square,d end
            end
        end end end
        if middle then return i,middle,dir end
    end
end
function M.act(r,can,n,log)
    if queued then
        local m=queued
        queued=nil
        if r.board:moveInfo(m,E.rules(r)) then return m end
    end
    if can then
        local i,sq,key=legendary(r,n,log)
        if i then return i,sq,key end
        i,sq=defensive(r,log,n)
        if i then return i,sq end
    end
    local p=r.effects.players[r.side]
    if p.watch or p.xray==r.effects.turn then
        local count=0
        for _ in pairs(T.inspect(r)) do count=count+1 end
        if count>0 then log("INTEL",count) end
    end
    local best=choose(r,can)
    if not best or r.board.again and best.score<-.6 then return "pass" end
    if can then
        local from,to=best.m:sub(1,2),best.m:sub(3,4)
        local k=r.board:piece(from):upper()
        if best.i then queued=best.m return best.i,best.sq,best.key end
        for i,id in ipairs(r.gambits) do
            local target
            if id=="G08" and best.info.capture and k=="P" and value(r.board:piece(best.info.capture))>1 then target=from
            elseif id=="G15" and not best.info.capture and k=="N" and center(to)==6 then target=true
            elseif id=="G29" and best.info.capture and (k=="B" or k=="N") then target=true
            elseif (id=="G16" or id=="G27") and k=="P" and best.c and best.c.board:attacked(to,best.c.board.turn,best.rules) then target=from end
            if target then
                local sq=target~=true and target or nil
                if attempt(r,i,sq) then
                    if n<=6 or id~="G16" and id~="G27" then queued=best.m end
                    return i,sq
                end
            end
        end
    end
    if p.flags.C10 and r.side==r.board.turn then
        local to=best.m:sub(3,4)
        if T.danger(r,{[to]=best.m})[to] then log("DANGER",best.m) end
    end
    return best.m
end
return M
