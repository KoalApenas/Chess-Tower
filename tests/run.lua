local Chess = require("src.chess")
local Game = require("src.game")
local Run = require("src.run")
local Stages = require("src.stages")
local Storage = require("src.storage")
local Effects = require("src.effects")

local function checkpoint(store)
    assert(store:save())
    return Storage.open(store.prefix)
end

local function tower(store, mode)
    local ratings = {100, 300, 500, 500, 750, 1000, 1000, 1400, 1800, 1800, 2200, 2800}
    assert(table.concat(Stages.names, "/") == "Rapid/Blitz/Bullet")
    assert(table.concat(Stages.seconds, "/") == "600/300/120")
    assert(not Stages.valid(0, 1) and not Stages.valid(5, 1) and not Stages.valid(1, 4))
    store.run = Run.new(mode)
    assert(store.run.cash==4)
    for index, rating in ipairs(ratings) do
        local ante, game = math.ceil(index / 3), (index - 1) % 3 + 1
        local r = store.run
        assert(Stages.valid(ante, game) and r.ante == ante and r.game == game)
        assert(r:rating() == rating and r.lives == 3 and r.mode == mode)
        assert(r.phase == (index == 1 and "ready" or "shop"))
        assert(not r:play("e2e4") and not r:tick(300))
        r:begin(index % 2 == 1 and "w" or "b")
        assert(r.clocks.w == Stages.seconds[game] and r.clocks.b == r.clocks.w)
        assert(#r.moves == 0 and #r.san == 0 and r.board.turn == "w")
        assert(r:play("e2e4"))
        local before = r.cash
        local outcome, reward, pay = r:finish(r.side,"mate")
        assert(outcome=="win" and reward==game+3+math.min(5,math.floor(before/4)))
        assert(pay.base==game and pay.bonus==3 and r.cash==before+reward)
        assert(r.phase == (index == 12 and "won" or "shop"))
        store = checkpoint(store)
    end
    assert(not store.run)
    return store
end

local function shop(store)
    local r = Run.new("offline")
    store.run = r
    assert(not r:reroll())
    for _ = 1, 4 do
        r:begin()
        r:finish("w")
    end
    r.cash=20
    assert(r:price()==5)
    for price = 5, 7 do
        local balance = r.cash
        assert(r:price() == price and r:reroll())
        store = checkpoint(store)
        r = store.run
        assert(r.phase == "shop" and r.cash == balance - price and r:price() == price + 1)
    end
    assert(r.cash == 2 and not r:reroll())
    r:begin()
    assert(not r:reroll())
    r:finish("w","time")
    assert(r.cash == 6 and r:price() == 5)
    -- Disk saves in the middle of a pack preserve the unfinished draft and
    -- sale prices. Reopening does not restore sold cards or award more cash.
    assert(r:add("infinity") and r:add("sadist") and r:add("discount"))
    r.packs[2]="jokers3"
    assert(r:buy("packs",2) and r.cash==2)
    local first,second=r.pack.choices[1],r.pack.choices[2]
    r.offers={first,"time"}
    assert(r:sell("gambits",1) and r:take(1) and r.cash==7)
    local newOffer=r.offers[1]
    assert(newOffer~=first)
    store=checkpoint(store)
    r=store.run
    assert(r.pack.remaining==1 and r.pack.choices[2]==second and not r:take(1))
    assert(r.offers[1]==newOffer and #r.gambits==0 and r.cash==7 and r:sale("jokers",1)==3)
    assert(r:sell("jokers",1) and r.cash==10)
    store=checkpoint(store)
    r=store.run
    assert(#r.jokers==1 and r.jokers[1]==first and r:take(2) and r.jokers[2]==second)
    assert(not r.pack and not r.packs[2] and r.cash==10)
    return store
end

local function losses(store)
    store.run=Run.new("offline")
    local r=store.run
    assert(r:add("sadist"))
    for lives = 3, 1, -1 do
        local index=(3-lives)*2
        local cash=r.cash
        r:begin("b")
        local outcome, reward, pay = r:finish("draw","stalemate")
        assert(outcome == "draw" and r.lives == lives and r.phase == "shop")
        assert(reward==pay.base+1+math.min(5,math.floor(cash/4)) and r.cash==cash+reward)
        assert((r.ante-1)*3+r.game==index+2)
        r:begin()
        outcome, reward, pay = r:finish("w","mate")
        assert(outcome=="loss" and pay.bonus==0 and pay.sadist==7 and r.lives==lives-1)
        assert(r.phase == (lives == 1 and "lost" or "shop"))
        assert(reward==pay.base+pay.sadist+pay.interest)
        if lives>1 then assert((r.ante-1)*3+r.game==index+3) end
        store = checkpoint(store)
        r = store.run
        if lives > 1 then assert(r.side == "b" and r.lives == lives - 1) end
    end
    assert(not store.run)
    for _,remaining in ipairs({1,2}) do
        local last=Run.new("offline",3)
        last.ante,last.lives=4,remaining
        last:begin()
        last:finish("b","time")
        assert(last.phase==(remaining==1 and "lost" or "won"))
    end
    return store
end

local function clocks()
    local r = Run.new("offline", 2)
    r:begin()
    assert(not r:tick(4.25) and r.clocks.w == 295.75 and r.clocks.b == 300)
    assert(r:play("e2e4"))
    local result, reason = r:tick(301)
    assert(result == "w" and reason == "time" and r.clocks.b == 0 and r.clocks.w == 295.75)
    assert(not Run.restore(r:snapshot()))
    r:finish(result,reason)
    r:begin()
    r.board = Chess.new("7k/8/8/8/8/8/8/Q5K1 w - - 0 1")
    result, reason = r:tick(600)
    assert(result == "draw" and reason == "time")
end

local function withCards(store)
    local r=Run.new("offline")
    store.run=r
    for _,id in ipairs({"vaccine","time4","midas","poison","infinity","doublePawn","timeBoost","fischer"}) do
        assert(r:add(id))
    end
    r:begin()
    Effects.init(r,nil,521)
    assert(r.clocks.w==660)
    assert(Effects.use(r,1,"e2"))
    assert(Effects.use(r,1))
    assert(Effects.use(r,1,"e2"))
    assert(Effects.use(r,1,"e7"))
    assert(r.clocks.w==900 and #r.gambits==1 and r.paid.gambits[1]==10)
    assert(Effects.play(r,"e2e4") and r.board.again=="e4")
    local fen=r.board:fen()
    store=checkpoint(store)
    r=store.run
    assert(r.board:fen()==fen and r.board.again=="e4" and r.board.againSame)
    assert(r.clocks.w==900 and r.effects.marks.e4.gold and r.effects.marks.e7.poison==4)
    assert(r.effects.players.w.gambits==r.gambits and r.effects.players.w.jokers==r.jokers)
    assert(r.effects.players.w.permanent==r.permanent and r.permanent.e2.vaccine)
    assert(Effects.play(r,"pass") and r.board.turn=="b")
    assert(r.effects.marks.e7.poison==3)
    assert(Effects.play(r,"a7a6"))
    assert(Effects.use(r,1))
    store=checkpoint(store)
    r=store.run
    assert(#r.gambits==0 and #r.paid.gambits==0)
    assert(not r:tick(9001) and r.clocks.w==900)
    r:finish("w","mate")
    store=checkpoint(store)
    r=store.run
    r:begin("b")
    Effects.init(r,nil,523)
    assert(r.clocks.b==360 and not r.effects.infinite.b)
    assert(r.effects.marks.e7.vaccine and not r.effects.marks.e7.gold)
    return store
end

local function legacy()
    local data={mode="offline",phase="match",side="w",lives=2,game=2,ante=1,rerolls=0,
        cash=0,moves="e2e4 c7c5",w=263,b=256}
    local r=assert(Run.restore(data))
    assert(r.cash==0 and r.board:piece("c5")=="p" and #r.gambits==0)
    data.phase="shop"
    r=assert(Run.restore(data))
    assert(r.game==2 and #r.offers==2 and #r.packs==2 and r.token)
end

local function replay(store)
    store.run = Run.new("offline")
    store.run:begin()
    store = checkpoint(store)
    local r = store.run
    assert(r.phase == "match" and #r.moves == 0)
    r:tick(4.5)
    assert(not r:play("e2e5") and #r.moves == 0)
    local cycle = {"g1f3", "g8f6", "f3g1", "f6g8"}
    for _, move in ipairs(cycle) do
        assert(r:play(move))
        r:tick(0.25)
    end
    assert(not r.board:result())
    local invalid = r:snapshot()
    invalid.moves = "a2a6"
    assert(not Run.restore(invalid))
    store = checkpoint(store)
    local restored = store.run
    assert(restored.board:fen() == r.board:fen() and restored.clocks.w == 595 and restored.clocks.b == 599.5)
    assert(table.concat(restored.moves) == table.concat(r.moves))
    assert(table.concat(restored.san) == table.concat(r.san))
    for _, move in ipairs(cycle) do assert(restored:play(move)) end
    local result, reason = restored.board:result()
    assert(result == "draw" and reason == "repetition")
    assert(not Run.restore(restored:snapshot()))
    restored:finish(result)
    return checkpoint(store)
end

local function practice(store)
    local original = store.run
    original:begin()
    assert(original:play("e2e4"))
    assert(store:save())
    local game = setmetatable({
        storage = store, prefs = store.prefs,
        go = function(self, screen) self.screen = screen end,
    }, {__index = Game})
    local wins = game.prefs.win
    local build=Run.new("test")
    for _,id in ipairs({"time","promote","timeBoost","doublePawn","goldPromo","space"}) do
        assert(build:add(id))
    end
    for _, level in ipairs({100, 750, 2800, "max"}) do
        game.engine = {position = function() end, stop = function() end, close = function() end}
        game.practice = {game = 3, level = level, side = 2, build=build}
        game:testGame()
        local test = game.run
        assert(test.mode == "test" and test ~= original and game.storage.run == original)
        assert(test:rating() == level and test.clocks.w == 120 and test.side == "b")
        assert(test.clocks.b==180 and test:has("space") and not game:useGambit(1))
        assert(game:applyMove("e2e4") and not next(test:snapshot()))
        assert(game:useGambit(2) and game.aim==2)
        game:select("a7")
        assert(game.screen=="promote" and game.forced.square=="a7")
        assert(game:choosePromotion("b") and test.board:piece("a7")=="b" and test.cash==9)
        game:submit("c7c5")
        assert(test.board.again=="c5" and not game:useGambit(1))
        game:submit("pass")
        assert(test.board.turn=="w" and #test.gambits==1 and #build.gambits==2)
        game:finish("b", "resign")
        assert(game.result.outcome == "win" and game.result.reward == 0 and test.phase == "done")
        assert(not Run.restore(test:snapshot()) and not test:reroll())
        game:home()
    end
    store = Storage.open(store.prefix)
    assert(store.run.mode == "offline" and store.run.phase == original.phase and store.run.lives == 3)
    assert(store.run.moves[1] == "e2e4" and store.prefs.win == wins)
    return store
end

local function interruption(store)
    store.run = Run.new("online")
    local lossesBefore = store.prefs.loss
    for i = 1, 3 do
        local r = store.run
        r:begin(i == 2 and "b" or "w")
        assert(not r:tick(601) and r.clocks.w == Stages.seconds[i])
        assert(r:play("e2e4") and not r:snapshot().moves)
        store = checkpoint(store)
        assert(store.interrupted == "disconnect" and store.prefs.loss == lossesBefore + i)
        store = Storage.open(store.prefix)
        assert(not store.interrupted and store.prefs.loss == lossesBefore + i)
        if i < 3 then assert(store.run.phase == "shop" and store.run.game==i+1 and store.run.lives == 3-i) end
    end
    assert(not store.run)
    return store
end

local function suite(prefix)
    local store = Storage.open(prefix)
    assert(store.sequence == 0 and not store.run and store.prefs.language == "pt")
    store.prefs.name, store.prefs.volume, store.prefs.vsync = "João", 47, false
    store.prefs.win, store.prefs.theme = 12, 2
    clocks()
    legacy()
    store = withCards(store)
    store = tower(store, "offline")
    store = tower(store, "online")
    store = losses(shop(store))
    store = practice(replay(store))
    store = interruption(store)
    assert(store.prefs.name == "João" and store.prefs.volume == 47 and not store.prefs.vsync)
    assert(store.prefs.win == 12 and store.prefs.theme == 2)
    local previous = store.sequence
    store.prefs.name = "Outro"
    store = checkpoint(store)
    assert(store.prefs.name == "Outro")
    assert(love.filesystem.write(prefix .. (store.sequence % 2) .. ".sav", "incompleto"))
    store = Storage.open(prefix)
    assert(store.sequence == previous and store.prefs.name == "João" and not store.run)
    -- Sub-millisecond values can use exponential notation in the save file.
    store.run = Run.new("offline", 3)
    store.run:begin()
    store.run:tick(119.99999)
    store = checkpoint(store)
    assert(type(store.run.clocks.w) == "number", type(store.run.clocks.w) .. " " .. tostring(store.run.clocks.w))
    assert(math.abs(store.run.clocks.w - 0.00001) < 1e-9)
end

return function()
    local fs = love.filesystem
    local prefix = string.format("test-run-%d-%d-", os.time(), love.math.random(1, 100000000))
    local files = {prefix .. "0.sav", prefix .. "1.sav"}
    for _, path in ipairs(files) do assert(not fs.getInfo(path)) end
    local ok, err = xpcall(function() suite(prefix) end, debug.traceback)
    for _, path in ipairs(files) do
        if fs.getInfo(path) then assert(fs.remove(path)) end
        assert(not fs.getInfo(path))
    end
    assert(ok, err)
    print("OK  Torre, loja, vidas, relógios, perfil, treino e retomada")
end
