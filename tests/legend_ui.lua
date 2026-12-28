-- Exercise the same clicks, drag releases and keys as a normal practice game.
local Run=require("src.run")
local Chess=require("src.chess")
local E=require("src.effects")
local Cards=require("src.cards")
local View=require("src.viewport")

return function(a,t)
    local original,language=a.run,a.prefs.language
    local function load(deck,fen,moves)
        local r=Run.new("test",1,300,"w")
        for id in deck:gmatch("%w+") do assert(r:add(id),id) end
        assert(r:begin())
        if fen then r.board=Chess.new(fen) end
        E.init(r,nil,716)
        for move in (moves or ""):gmatch("%S+") do assert(E.play(r,move),move) end
        a.cardBurns=nil
        a:begin(r)
        t.hover(1,1)
        return r
    end
    local function sq(square)
        local x=108+72*(square:byte(1)-97)
        local y=108+72*(8-tonumber(square:sub(2)))
        t.move(x,y,x,y)
    end
    local function btn(id)
        for _,b in ipairs(a.buttons) do if b.id==id then return b end end
    end
    local function visible(id)
        local b=assert(btn(id),id)
        local x,y,w,h=View.rect(b.x,b.y,b.w,b.h)
        assert(w>0 and h>0 and x>=View.left and x+w<=View.left+View.width
            and y>=View.top and y+h<=View.top+View.height,id.." outside viewport")
        return b
    end
    local function escape()
        love.keypressed("escape")
        t.frame()
        assert(a.screen=="battle" and not a.aim and not a.aimFirst and not a.aimSecond)
    end
    local function bookList(tier)
        local c=a.choice
        assert(a.screen=="chooseCard" and c.book and c.tier==tier)
        local seen={}
        for i,option in ipairs(c.entries) do
            if i>1 and (i-1)%c.pageSize==0 then t.click("bookNext") end
            visible("choice"..i)
            assert(Cards[option.id].rarity==tier and not seen[option.id])
            seen[option.id]=true
        end
        for _,id in ipairs(Cards.gambits) do
            if Cards[id].rarity==tier then assert(seen[id],"Missing "..id) end
        end
        while c.page>1 do t.click("bookPrev") end
    end
    local function take(id)
        local c=a.choice
        for i,entry in ipairs(c.entries) do
            if entry.id==id then
                while i>c.page*c.pageSize do t.click("bookNext") end
                t.click("choice"..i)
                return
            end
        end
        error("Missing book entry "..id)
    end

    t.resize(1280,720)
    load("battery phalanx press phoenix tripleCrown compass council ultimatum wormhole grimoire")
    for i=1,5 do
        visible("jokers"..i)
        visible("gambits"..i)
    end
    t.capture("legendary-deck")

    t.resize(880,495)
    local r=load("grimoire grimoire council compass ultimatum")
    t.click("gambits1")
    local time=r.clocks.w
    bookList(3)
    t.capture("book-880")
    t.click("bookPair")
    bookList(1)
    love.keypressed("pagedown")
    t.frame()
    assert(a.choice.page==2)
    love.wheelmoved(0,1)
    t.frame()
    assert(a.choice.page==1)
    take("time")
    bookList(2)
    t.click("bookReturn")
    take("time")
    assert(r.clocks.w<time and #r.gambits==5)
    escape()
    assert(#r.gambits==5)
    t.click("gambits1")
    t.click("bookPair")
    take("time")
    take("time2")
    assert(a.screen=="battle" and #r.gambits==6)
    assert(a.cardUI.slots.gambits6.expiry=="turn")
    visible("gambits6")
    t.click("gambits1")
    assert(not btn("bookPair"))
    escape()
    t.waitUntil(function() return not a.cardBurns or #a.cardBurns==0 end)
    t.capture("book-six-880")
    t.click("gambits6")
    assert(#r.gambits==5 and r.clocks.w>time+100)
    t.click("gambits1")
    take("time4")
    assert(r.gambits[5]=="time4" and a.cardUI.slots.gambits5.expiry=="turn")

    r=load("compass","4k2r/8/8/2p5/3P4/2N1B3/8/4K2R w Kk - 0 1")
    t.click("gambits1")
    sq("d4")
    local rotate=visible("rotate_r")
    visible("rotate_l")
    t.hover(rotate.x+10,rotate.y+10)
    t.capture("compass-880")
    assert(#r.gambits==1 and r.board:piece("c3")=="N")
    escape()
    t.drag("gambits1",324,396)
    t.click("rotate_r")
    assert(#r.gambits==0 and r.moves[1]=="@compass" and r.board:piece("c5")=="N")

    r=load("council","5k2/8/8/8/3Q4/8/8/4K3 w - - 0 1")
    t.click("gambits1")
    sq("d4")
    assert(a.aimFirst=="d4" and a.aimCache.c3 and not a.aimCache.c5)
    sq("c3")
    assert(a.aimSecond=="c3" and not a.aimCache.c3 and a.aimCache.e3)
    t.capture("council-880")
    sq("e3")
    assert(#r.gambits==0 and r.moves[1]=="@council")
    assert(r.board:piece("c3")=="B" and r.board:piece("e3")=="N")

    t.resize(1920,1080)
    r=load("ultimatum")
    t.click("gambits1")
    sq("b8")
    assert(a.aimFirst=="b8" and not a.aimCache.a8 and not a.aimCache.b8)
    sq("g8")
    assert(#r.gambits==0 and r.moves[1]=="@ultimatum")
    t.capture("ultimatum")
    r=load("wormhole")
    t.click("gambits1")
    sq("c3")
    assert(a.aimFirst=="c3" and not a.aimCache.d4 and a.aimCache.g6)
    sq("g6")
    assert(r.effects.wormhole.left==6)
    sq("b1")
    assert(a.targets.g6=="b1g6")
    t.hover(540,252)
    t.capture("wormhole")
    sq("g6")
    assert(r.moves[1]=="b1g6")

    t.resize(1280,720)
    r=load("press time2 phoenix tripleCrown battery phalanx",
        "r3k3/8/8/8/8/8/P2PP3/R2QK2R w K - 0 1")
    sq("a1")
    assert(a.targets.a8)
    sq("e2")
    assert(a.targets.f3)
    t.click("gambits1")
    sq("e1")
    sq("g1")
    assert(r.cash==12)
    t.waitUntil(function() return #r.moves==2 end)
    assert(a.cardUI.slots.gambits1.expiry=="match")
    r=load("press quake")
    assert(E.use(r,1,"c7",nil,0))
    assert(require("src.danger").scan(r).d8)
    t.hover(324,108)
    t.frame()
    t.capture("risco-terremoto")
    t.hover(1,1)
    for move in ("e2e4 c7c5 g1f3 d7d6"):gmatch("%S+") do assert(E.play(r,move)) end
    a:resetBoard()
    t.frame()
    local printed=visible("gambits1")
    t.hover(printed.x+printed.w/2,printed.y+printed.h/2)
    t.capture("copia-terremoto")
    t.click("gambits1")
    t.hover(252,180)
    t.frame()
    assert(a.aim==1 and not a.aimCache.c7)
    escape()
    r=load("phoenix grimoire","3r3k/8/8/8/8/8/8/3QK3 w - - 0 1","d1d4 d8d4")
    assert(r.effects.players.w.phoenix.square=="d1")
    t.hover(324,612)
    t.capture("phoenix")
    a.prefs.language="en"
    t.click("gambits1")
    t.click("bookPair")
    take("time")
    t.capture("book-pair")
    escape()
    t.resize(880,495)
    r=load("zombie strongVirus quake virus")
    t.click("gambits1") sq("c7")
    t.click("gambits1") sq("d8")
    assert(r.effects.marks.d8.pending==4 and r.board:piece("d8")=="q")
    t.waitUntil(function() return not a.cardBurns or #a.cardBurns==0 end)
    t.hover(324,108)
    t.capture("pending-en-880")
    a.prefs.language="pt"
    t.resize(1280,720)
    t.hover(324,108)
    t.capture("pending-027")
    r=load("doublePawn phalanx",nil,"a2b3 b3b4 g8f6")
    assert(r.san[1]=="a2→b3" and r.effects.sides[2]=="w" and r.effects.sides[3]=="b")
    t.capture("history-027")
    a.prefs.language=language
    a.cardBurns=nil
    a:begin(original)
    t.hover(1,1)
    print("OK  Dez lendárias na interface, Livro completo, seis cartas, alvos e prévia de rotação")
end
