-- Inspect what the player actually sees before confirming each decision.
local UI=require("src.ui")
return function(a,t)
    local campaign,animation,language=a.storage.run,a.prefs.animation,a.prefs.language
    local function inspect(key,shot,...)
        local slot=key and assert(a.cardUI.slots[key],key)
        local draw,painted=UI.text,{}
        UI.text=function(s,...)
            painted[s]=true
            return draw(s,...)
        end
        t.hover(slot and slot.x or 1,slot and slot.y or 1)
        UI.text=draw
        if key then
            local tip=assert(a.cardUI.tooltip,key)
            assert(tip.key==key and tip.x>=0 and tip.x+tip.w<=1280 and tip.y>=0 and tip.y+tip.h<=720,key)
            if a.screen=="battle" then assert(tip.x>657 or tip.y+tip.h<658,"Clock covered") end
            if slot.group=="token" then assert(tip.y+tip.h<586,"Play button covered") end
        end
        for _,s in ipairs({...}) do assert(painted[s],"Missing shop text "..s) end
        if shot then t.capture(shot) end
        if key then t.hover(1,1) end
    end
    local function confirm(key,action)
        t.click(key)
        t.click(action)
    end

    a.prefs.animation=false
    t.click("trialShop")
    local r=a.run
    assert(r:add("C18"))
    r.game,r.stamps,r.token=3,2,"royalMail"
    t.resize(880,495)
    inspect("token1","mail-none-880","Nenhuma recompra nesta visita.","Jogar   ·   Bullet  2 min")
    -- Unlocking the token completes the stamp book before the buyback.
    r.mail={"promote","time4"}
    inspect("token1","mail-first-880","Promoção forçada   ·   $8")
    confirm("token1","buy")
    assert(r:offerPrice("mail",1)==8 and not r:offerPrice("mail",2))
    r.token="royalMail2"
    a.prefs.language="en"
    t.resize(1280,720)
    inspect("token1","mail-second-en","Forced promotion   ·   $8","Extra time++   ·   $3")
    confirm("token1","buy")
    assert(r:offerPrice("mail",2)==3)
    t.click("save")

    a.prefs.language="pt"
    t.click("trialShop")
    r=a.run
    assert(r:add("C30") and r:add("falseBottom") and r:add("falseBottom2"))
    r.game,r.offers,r.packs=2,{"evilRook","goldR"},{"jokers3","gambits1"}
    t.frame()
    inspect("offers2","rook-count","2 torres rivais no início da partida.")
    confirm("offers2","buy")
    inspect("offers1","rook-removal","A remoção não conta como captura.")
    confirm("offers1","buy")
    inspect("jokers2",nil,"0 alvos no início da partida.")
    r.offers[1]="rookMan"
    t.frame()
    inspect("offers1","rookman-027","EvilRookMan remove as duas torres.")
    r.offers[1]=false
    confirm("packs1","buy")
    r.pack.choices={"doubleGold","C25","press","monitor","strongVirus","phoenix"}
    t.resize(880,495)
    inspect(nil,"pack-prices-880","Revenda $2","Revenda $3","Revenda $8","Pular   +$4")
    inspect("choice1","gold-880","Toque de Midas na mão   0")
    inspect("choice2","damage-880","Cada peça começa com 3 de vida.")
    inspect("choice3","resale-880","Revenda agora   $8   /   Após a partida   $10")
    confirm("choice3","take")
    inspect("jokers4",nil,"Limite do pacote nesta loja   $8","Pular   +$0")
    confirm("jokers4","sell")
    local cash=r.cash
    a.prefs.language="en"
    t.resize(1280,720)
    inspect("choice6","resale-spent-en","Resale $0","Resale limit left for this pack   ·   $0",
        "Resell now   $0   /   After a match   $10")
    confirm("choice6","take")
    t.click("jokers4")
    inspect(nil,"resale-discard-en","Discard","Resell now   $0   /   After a match   $10")
    t.click("sell")
    assert(r.cash==cash)
    a.prefs.language="pt"
    confirm("packs2","buy")
    r.pack.choices={"mistress","hammer","quake","poison"}
    t.frame()
    inspect("choice1","mistress","Pular   +$2")
    t.click("skip")
    assert(r.cash==cash-2)

    -- In battle the tips follow the board, not the previous shop.
    confirm("jokers3","sell")
    assert(r:add("doubleGold") and r:add("midas"))
    t.click("next")
    inspect("jokers2",nil,"Torres rivais em jogo   2")
    a:useGambit(1,"e2")
    inspect("jokers3","gold-live","Suas peças douradas   1","Toque de Midas na mão   0")

    -- White runs out of time while Black has only a king.
    r.board=require("src.chess").new("7k/8/8/8/8/8/4P3/K7 w - - 0 1")
    require("src.effects").init(r)
    a.lastTick=love.timer.getTime()-301
    t.frame()
    assert(a.screen=="result" and a.result.outcome=="draw" and a.result.reason=="time")
    t.resize(880,495)
    inspect(nil,"time-draw-880","As pretas não tinham material para dar mate.")
    t.click("practiceReturn")
    t.click("save")
    a.prefs.animation,a.prefs.language=animation,language
    t.resize(1280,720)
    assert(a.screen=="test" and a.storage.run==campaign)
    print("OK  Loja em dois idiomas, Correio, revenda, dicas, ritmo e empate no relógio")
end
