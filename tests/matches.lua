-- Play both seats independently. One seat resumes from disk-format snapshots,
-- the other plays uninterrupted. Both receive the same actions and clock ticks.
local Cards = require("src.cards")
local Chess = require("src.chess")
local Effects = require("src.effects")
local Gambits = require("src.gambits")
local Run = require("src.run")
local Wire = require("src.net_wire")

local random=love.math.random
local other={w="b",b="w"}
local movementTags={"frozen","intangible","pawnLeap","yin","yang","mistress"}
local squares={}
for file=97,104 do
    for rank=1,8 do squares[#squares+1]=string.char(file)..rank end
end

local function equal(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" then return false end
    for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end

local function checkBoard(r)
    local kings={K=0,k=0}
    local rules=Effects.rules(r)
    for _,sq in ipairs(squares) do
        local p,m=r.board:piece(sq),r.effects.marks[sq]
        assert((not p)==(not m),"Missing or orphaned mark at "..sq)
        for _,tag in ipairs(movementTags) do
            local applied=rules[tag] and rules[tag][sq]
            assert((m and m[tag])==applied,tag.." missing or unexpected at "..sq)
        end
        if p then
            assert(m.hp>=1 and m.hp<=3)
            assert(not m.poison or (m.poison>=1 and m.poison<=4 and not m.immunity))
            assert(not (m.virus and m.vaccine))
            if kings[p] then
                kings[p]=kings[p]+1
                assert(not m.virus and not m.poison and m.hp==3)
            end
        end
    end
    assert(kings.K==1 and kings.k==1)
    assert(r.board.cells[r.board.kings.w]=="K" and r.board.cells[r.board.kings.b]=="k")
    assert(#r.moves==#r.san and #r.san==#(r.effects.sides or {}))
end

local function compare(a,b)
    checkBoard(a)
    assert(equal(a.board,b.board),"Boards diverged")
    assert(equal(a.effects,b.effects),"Effects diverged")
    assert(equal(a.clocks,b.clocks) and equal(a.moves,b.moves) and equal(a.san,b.san))
    for _,r in ipairs({a,b}) do
        local me=r.effects.players[r.side]
        assert(me.cash==r.cash and me.permanent==r.permanent)
        assert(me.gambits==r.gambits and me.jokers==r.jokers)
        assert(#r.gambits==#r.paid.gambits and #r.jokers==#r.paid.jokers)
    end
    local win,reason=Effects.result(a)
    local winner,why=Effects.result(b)
    assert(win==winner and reason==why)
    if a.board.again then assert(not win) end
    return win,reason
end

local function build(r)
    for _,group in ipairs({"gambits","jokers"}) do
        local pool={unpack(Cards[group])}
        for _=1,5 do assert(r:add(table.remove(pool,random(#pool)))) end
    end
end

local function loadout(r)
    local encoded=Wire.build(r)
    local data=assert(Wire.readBuild(encoded))
    -- Wire uses explicit false flags. Normalize local permanent marks too.
    r.permanent=assert(Wire.readBuild(encoded)).permanent
    data.cash=r.cash
    return data
end

local function tryCard(a,b,stats)
    local hand=a.effects.players[a.board.turn].gambits
    if #hand==0 or a.board.again or a.effects.controller then return false end
    local i=random(#hand)
    local id=hand[i]
    local square,promo
    if id=="grimoire" then
        local book=require("src.grimoire")
        local opts=book.options(a)
        local pick=opts[random(#opts)]
        if Cards[pick.id].rarity==1 then
            opts=book.options(a,pick.key)
            pick=opts[random(#opts)]
        end
        promo=pick.key
    elseif id=="G19" or id=="G20" or id=="G30" then
        local options=Gambits.options(a,i)
        if #options==0 then return false end
        promo=options[random(#options)].key
        if id=="G20" then promo=Gambits.options(a,i,tonumber(promo))[random(3)].key end
    end
    if Effects.targets[id] then
        local targets={}
        for _,sq in ipairs(squares) do
            if Effects.canTarget(a,id,sq,promo) then targets[#targets+1]=sq end
        end
        if #targets==0 then return false end
        square=targets[random(#targets)]
        if id=="compass" then promo=Effects.canTarget(a,id,square,"r") and "r" or "l"
        elseif id=="council" or id=="ultimatum" or id=="wormhole" then
            promo=""
            for stage=1,id=="council" and 2 or 1 do
                local choices={}
                for _,s in ipairs(squares) do
                    if Effects.canTarget(a,id,square,promo..s) then choices[#choices+1]=s end
                end
                if #choices==0 then return false end
                promo=promo..choices[random(#choices)]
            end
        end
    end
    if id=="promote" then promo=({"q","b","r","n"})[random(4)] end
    local coin=random(0,1)
    stats.action=id.." "..(square or "")
    local count,turn=#hand,a.board.turn
    local ok,used=Effects.use(a,i,square,promo,coin)
    assert(Effects.use(b,i,square,promo,coin)==ok)
    local closing=id=="compass" or id=="council" or id=="ultimatum"
    assert((turn~=a.board.turn)==(ok and closing or false))
    if not ok then assert(#hand==count)
    elseif id=="grimoire" then assert(#hand==count+(#promo==4 and 1 or 0))
    elseif not closing then assert(#hand==count-(id~="G19" and 1 or 0)) end
    if ok then
        assert(used==id)
        stats.cards=stats.cards+1
    end
    return ok
end

local function play(a,b,stats)
    local board,turn=a.board,a.board.turn
    local rules=Effects.rules(a)
    local moves=board:legal(rules)
    local otherRules=Effects.rules(b)
    local replies=b.board:legal(otherRules)
    if #moves==0 or not equal(moves,replies) then
        error(("Move mismatch at %s, same rules %s, extra %s\nA %s\nB %s"):format(
            board:fen(),tostring(equal(rules,otherRules)),tostring(board.again),
            table.concat(moves," "),table.concat(replies," ")))
    end
    local bonus=board.again~=nil
    local move=moves[random(#moves)]
    if bonus then
        stats.extra=stats.extra+1
        assert(not Effects.use(a,1))
        if random(4)==1 then
            move="pass"
            stats.passes=stats.passes+1
        end
    end
    stats.action=move.." in "..board:fen()
    if move~="pass" then
        -- Test the move before end-of-turn poison or virus can uncover lines.
        local copy=board:clone()
        assert(copy:play(move,rules))
        local king=turn=="w" and "K" or "k"
        for _,sq in ipairs(squares) do
            if copy:piece(sq)==king then
                assert(not copy:attacked(sq,other[turn],Chess.persistent(rules)),"Unsafe king")
                break
            end
        end
    end
    local index=a.effects.turn
    assert(Effects.play(a,move) and Effects.play(b,move))
    stats.actions=stats.actions+1
    if board.again then
        assert(not bonus and board.turn==turn and a.effects.turn==index)
    else
        assert(board.turn==other[turn] and a.effects.turn==index+1)
    end
end

local function match(a,stats)
    local side=random(2)==1 and "w" or "b"
    local b=Run.new("offline",a.game)
    build(b)
    local first,second=loadout(a),loadout(b)
    local seed=random(1,10000000)
    assert(a:begin(side) and b:begin(other[side]))
    Effects.init(a,second,seed)
    Effects.init(b,first,seed)
    local winner,reason=compare(a,b)
    for action=1,512 do
        if winner then break end
        if a.board.again or action%13==0 then
            a=assert(Run.restore(a:snapshot()))
            compare(a,b)
            stats.resumes=stats.resumes+1
        end
        local elapsed=random(5,24)
        if stats.tower%2==0 and Effects.controller(a)==a.side then elapsed=elapsed/5 end
        winner,reason=a:tick(elapsed)
        local result,why=b:tick(elapsed)
        assert(result==winner and reason==why and equal(a.clocks,b.clocks))
        if winner then break end
        if random(3)~=1 and tryCard(a,b,stats) then
            winner,reason=compare(a,b)
            if winner then break end
        end
        play(a,b,stats)
        winner,reason=compare(a,b)
    end
    assert(winner and reason,"Unfinished game after 512 actions")
    local lives,cash=a.lives,a.cash
    local outcome,reward=a:finish(winner,reason)
    assert(a.cash==cash+reward and a.lives==lives-(outcome=="loss" and 1 or 0))
    stats.games=stats.games+1
    return a
end

local function checkStock(r)
    for _,list in ipairs({r.offers,r.pack and r.pack.choices or {}}) do
        local seen={}
        for _,id in ipairs(list) do
            if id and Cards[id].kind=="joker" then
                assert(not r:has(id) and not seen[id],"Unavailable joker offered: "..id)
                seen[id]=true
            end
        end
    end
end

local function shop(r,stats)
    checkStock(r)
    if #r.jokers==5 and random(2)==1 then assert(r:sell("jokers",random(5))) end
    if r:canBuy("token") and random(2)==1 then assert(r:buy("token")) end
    if r.cash>=r:price() and random(4)==1 then assert(r:reroll()) end
    checkStock(r)
    for _,group in ipairs({"offers","packs"}) do
        for i,id in ipairs(r[group]) do
            if r:canBuy(group,i) and random(3)~=1 then
                local cash,cost=r.cash,r:cost(id)
                assert(r:buy(group,i) and r.cash==cash-cost)
                stats.bought=stats.bought+1
                if r.pack then
                    local copy=assert(Run.restore(r:snapshot()))
                    assert(equal(r.pack,copy.pack))
                    checkStock(r)
                    for j=1,#r.pack.choices do
                        if not r.pack then break end
                        local family=Cards[id].family
                        if #r[family]==5 then
                            local sale=r:sale(family,1)
                            local before=r.cash
                            assert(r:sell(family,1) and r.cash==before+sale)
                            stats.sales=stats.sales+1
                        end
                        if r:canTake(j) and random(3)~=1 then
                            assert(r:take(j))
                            checkStock(r)
                        end
                    end
                    if r.pack then assert(r:skip()) end
                end
            end
        end
    end
    local copy=assert(Run.restore(r:snapshot()))
    for _,k in ipairs({"offers","packs","token","paid","cash","gambits","jokers","tokens","permanent","mail"}) do
        assert(equal(r[k],copy[k]),k)
    end
    return copy
end

local function simulate(stats)
    for tower=1,12 do
        stats.tower=tower
        local r=Run.new("offline")
        if tower%2==1 then build(r) end
        for game=1,12 do
            stats.game=game
            assert((r.ante-1)*3+r.game==game)
            r=match(r,stats)
            if r.phase~="shop" then break end
            r=shop(r,stats)
        end
        assert((r.phase=="lost" or r.phase=="won") and not next(r:snapshot()))
    end
    assert(stats.extra>stats.passes and stats.passes>0 and stats.resumes>=stats.extra)
    assert(stats.bought>0 and stats.cards>0 and stats.sales>0)
end

return function()
    local state=love.math.getRandomState()
    local seed=42153
    love.math.setRandomSeed(seed)
    local stats={actions=0,extra=0,passes=0,bought=0,sales=0,cards=0,resumes=0,games=0}
    local ok,err=xpcall(function() simulate(stats) end,debug.traceback)
    love.math.setRandomState(state)
    if not ok then
        error(string.format("Seed %d, tower %s, game %s, action %s\n%s",
            seed,tostring(stats.tower),tostring(stats.game),tostring(stats.action),err))
    end
    print(string.format("OK  %d campanhas, %d partidas, %d ações, %d gambitos, %d turnos extras, %d retomadas",
        stats.tower,stats.games,stats.actions,stats.cards,stats.extra,stats.resumes))
end
