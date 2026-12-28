-- Export the live game textures at integer scales during --smoke.
local g=love.graphics
local Cards=require("src.cards")
local Faces=require("src.card_art")
local Art=require("src.art")
local View=require("src.viewport")

return function()
    if love.filesystem.isFused() then return end
    local w,canvas
    local fonts={}
    local function rect(x,y,width,height,color)
        Art.color(color)
        g.rectangle("fill",x,y,width,height)
    end
    local function title(str,x,y,pt,color,align,limit)
        local font
        repeat
            if not fonts[pt] then
                fonts[pt]=g.newFont("assets/fonts/jersey10-Jersey10-Regular.ttf",pt,"mono",1)
                fonts[pt]:setFilter("nearest","nearest")
            end
            font=fonts[pt]
            pt=pt-1
        until not limit or font:getWidth(str)<=limit
        local width=font:getWidth(str)
        Art.color(color)
        local dx=align=="right" and width or align=="center" and math.floor(width/2) or 0
        g.print(str,font,x-dx,y-math.floor(font:getHeight()/2))
    end
    local function section(x,y,width,icon,heading,color,detail)
        rect(x,y,width,2,"514879")
        rect(x,y,140,4,color)
        Art.icon(icon,x+27,y+33,3,color)
        title(heading,x+57,y+31,42,color)
        title(detail,x+width-8,y+31,29,"c7bfeb","right")
    end
    local function row(list,y,scale)
        scale=scale or 2
        local step=scale==4 and 304 or 172
        local left=math.floor((w-#list*step)/2)
        for i,id in ipairs(list) do
            local cx=left+(i-1)*step+step/2
            local face=Faces.image(id)
            local min,mag=face:getFilter()
            assert(min=="nearest" and mag=="nearest" and face==Faces.image(id),id)
            rect(cx-30*scale+4,y+11,60*scale-4,80*scale-5,"090820")
            g.setColor(1,1,1)
            g.draw(face,cx-30*scale,y,0,scale,scale)
            title(Cards[id].name,cx,y+85*scale+12,scale==4 and 40 or 29,"f0ebff","center",step-16)
        end
    end
    local function batch(prefix,first,last)
        local ids={}
        for n=first,last do
            local id=string.format("%s%02d",prefix,n)
            if id~="C06" then ids[#ids+1]=assert(Cards[id]).id end
        end
        return ids
    end
    local gold,blue,pink="ffd16b","94dcff","ff96be"
    local function beginPage(width,height,version,heading)
        w=width
        canvas=g.newCanvas(w,height,{dpiscale=1})
        g.push("all")
        g.origin()
        g.setScissor()
        g.setCanvas(canvas)
        View.resize(1280,720)
        g.clear(0.060,0.049,0.141,1)
        rect(22,20,w-44,76,"211d44")
        Art.icon("tower",79,59,5,gold)
        title("CHESS TOWER",126,55,67,gold)
        title(heading,w-285,57,40,"fff4dc","right")
        rect(w-249,34,2,48,"574f7c")
        title(version,w-61,56,52,gold,"right")
    end
    local function export(path)
        g.pop()
        View.resize(g.getPixelDimensions())
        local data=canvas:newImageData()
        local out=assert(io.open(path,"wb"))
        out:write(data:encode("png"):getString())
        out:close()
        data:release()
        canvas:release()
    end
    beginPage(1800,1840,"v0.2.3","69 NOVAS CARTAS")
    section(40,118,1720,"bolt","Gambitos",blue,"20 comuns    /    10 incomuns")
    row(batch("G",1,10),183)
    row(batch("G",11,20),397)
    row(batch("G",21,30),611)
    section(40,828,1720,"joker","Coringas",pink,"19 comuns    /    10 incomuns")
    row(batch("C",1,11),893)
    row(batch("C",12,20),1107)
    row(batch("C",21,30),1321)
    section(40,1538,846,"bolt","Gambitos raros",blue,"5 cartas")
    section(914,1538,846,"joker","Coringas raros",pink,"5 cartas")
    local rare=batch("G",31,35)
    for _,id in ipairs(batch("C",31,35)) do rare[#rare+1]=id end
    row(rare,1603)
    rect(40,1819,w-80,2,"514879")
    export("captures/cartas-v0.2.3.png")

    beginPage(1600,1080,"v0.2.4","10 NOVAS LENDÁRIAS")
    Art.icon("crown",800,58,4,gold)
    for _,side in ipairs({-1,1}) do
        rect(758+side*84,57,84,2,"73547b")
        rect(797+side*136,55,6,6,gold)
    end
    section(40,118,w-80,"joker","Coringas",pink,"Efeitos passivos    /    $20")
    row({"battery","phalanx","press","phoenix","tripleCrown"},192,4)
    section(40,590,w-80,"bolt","Gambitos",blue,"Uso único    /    $10")
    row({"compass","council","ultimatum","wormhole","grimoire"},664,4)
    rect(40,1056,w-80,2,"514879")
    export("captures/cartas-v0.2.4.png")

    local tokens={
        {"space","Espaço","1 vaga extra","2 vagas extras"},
        {"reroll","Reroll","−$2 por reroll","−$4 por reroll"},
        {"discount","Desconto","Metade do preço","Um quarto do preço"},
        {"luck","Sorte","Chance de lendária ×2","Chance de lendária ×3"},
        {"falseBottom","Fundo Falso","+1 opção por pacote","+2 opções por pacote"},
        {"royalMail","Correio Real","Recompre 1 gambito","Recompre 2 gambitos"},
        {"hourglass","Ampulheta da Vitrine","Reserva −$1 por visita","Reserva −$2 por visita"},
        {"counteroffer","Contraproposta","1 troca por visita","2 trocas por visita"},
    }
    beginPage(1904,844,"v0.2.5","8 TOKENS E 8 EVOLUÇÕES")
    section(40,118,w-80,"coin","Tokens básicos",gold,"Uma oferta por ante    /    $10")
    section(40,475,w-80,"crown","Tokens aprimorados",blue,"Após comprar o original    /    25% menos chance por item")
    for i,token in ipairs(tokens) do
        local cx=154+(i-1)*228
        for level=1,2 do
            local id=token[1]..(level==1 and "" or "2")
            local y=188+(level-1)*357
            assert(Cards[id].level==level and Cards[id].base==token[1],id)
            g.setColor(1,1,1)
            g.draw(Faces.image(id),cx-90,y,0,3,3)
            title(token[2]..(level==1 and "" or " II"),cx,y+211,36,"f0ebff","center",198)
            title(token[level+2],cx,y+245,27,level==1 and gold or blue,"center",204)
        end
    end
    rect(40,820,w-80,2,"514879")
    export("captures/tokens-v0.2.5.png")
    for _,font in pairs(fonts) do font:release() end
end
