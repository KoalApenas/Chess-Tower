-- Live choices via input.txt. Only show board, shop and the player's cards.
return function()
    local Run,E,C=require("src.run"),require("src.effects"),require("src.cards")
    local player=require("club")
    local pace=require("pace")
    local e=require("src.engine").new()
    local channel=e.commands
    e.commands={push=function(_,v) channel:push((v:gsub("go movetime %d+","go nodes 400"))) end}
    local step=0
    local function input()
        step=step+1
        print("AGUARDO",step)
        local start=love.timer.getTime()
        repeat
            local f=io.open("input.txt","r")
            local line
            if f then
                for _=1,step do line=f:read("*l") if not line then break end end
                f:close()
            end
            if line and line:match("%S") then
                print("ESCOLHA",line)
                return line:match("(%S+)%s*(%S*)%s*(%S*)%s*(%S*)")
            end
            love.timer.sleep(.08)
        until love.timer.getTime()-start>240
        error("Lab input timed out")
    end
    local function cards(list,buy)
        for i,id in ipairs(list or {}) do
            local price=buy and buy(i)
            if C[id] and (not buy or price) then print(i,C[id].name,C[id].desc,price and ("$"..price) or "") end
        end
    end
    love.math.setRandomSeed(94162)
    math.randomseed(94162)
    local r=Run.new("offline")
    for i=1,12 do
        assert(r:begin("w"))
        E.init(r,nil,5181+i)
        print("PARTIDA",i,r:rating(),"vidas",r.lives,"saldo",r.cash)
        cards(r.gambits) cards(r.jokers)
        local winner,why=E.result(r)
        local turns={i=i,j=0}
        local auto=0
        local clock=pace.new()
        while not winner do
            local side=r.board.turn
            local a,b,c,d
            if side=="w" then
                if auto<=0 then
                    print("FEN",r.board:fen(),"tempo",r.clocks.w)
                    a,b,c,d=input()
                    if a=="auto" then auto=tonumber(b) or 999 end
                    if a=="fim" then e:close() return end
                    clock=pace.new()
                end
                if auto>0 then a=player(r,E,C,turns,print) auto=auto-1 end
            else
                e:position(r.board,r:rating(),E.rules(r))
                repeat a=e:update() assert(not e.error,e.error) if not a then love.timer.sleep(.001) end until a
            end
            local dt=a=="use" and .5 or side=="w" and 3 or 2
            clock:advance(dt)
            winner,why=r:tick(dt)
            if not winner then
                if a=="use" then
                    print("Gambito",E.use(r,tonumber(b),c~="" and c or nil,d~="" and d or nil,0))
                else
                    local success,info=E.play(r,a)
                    if success then require("observer").save(r,("n%02d_%03d"):format(i,#r.moves)) end
                    print(side,a,success and "ok" or info,"$",r.cash)
                    if not success then auto=0 elseif side=="w" then turns.j=turns.j+1 end
                end
                winner,why=E.result(r)
            end
        end
        clock:report()
        local outcome,cash=r:finish(winner,why)
        print("FIM",i,outcome,why,"saldo",r.cash,"ganhos",cash,"vidas",r.lives)
        print("SAN",table.concat(r.san," "))
        if r.phase~="shop" then break end
        while true do
            print("LOJA","saldo",r.cash,"reroll",r:price())
            if r.pack then cards(r.pack.choices)
            else
                for _,key in ipairs({"offers","packs","mail"}) do
                    if r[key] and #r[key]>0 and (key~="mail" or r:tokenLevel("royalMail")>0) then
                        print(key)
                        cards(r[key],function(j) return r:offerPrice(key,j) end)
                    end
                end
                if r.token then print("token",C[r.token].name,C[r.token].desc,r:cost(r.token)) end
            end
            local a,b,c=input()
            if a=="fim" then e:close() return
            elseif a=="next" and not r.pack then break
            elseif a=="take" then print(r:take(tonumber(b)))
            elseif a=="skip" then print(r:skip())
            elseif a=="sell" then print(r:sell(b,tonumber(c)))
            elseif a=="reserve" then print(r:reserve(tonumber(b)))
            elseif a=="reroll" then print(r:reroll())
            elseif a=="token" or a=="offers" or a=="packs" or a=="mail" then print(r:buy(a,tonumber(b)))
            else print("Opção inválida") end
        end
    end
    e:close()
end
