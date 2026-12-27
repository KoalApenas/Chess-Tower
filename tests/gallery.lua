-- A contact sheet of the live game textures, at exactly 2x with nearest
-- sampling. The source checkout exports this during --smoke.
local g=love.graphics
local Cards=require("src.cards")
local Faces=require("src.card_art")
local Art=require("src.art")
local View=require("src.viewport")

return function()
    if love.filesystem.isFused() then return end
    local w,h=1800,1840
    local canvas=g.newCanvas(w,h,{dpiscale=1})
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
    local function row(list,y)
        local left=math.floor((w-#list*172)/2)
        for i,id in ipairs(list) do
            local cx=left+(i-1)*172+86
            local face=Faces.image(id)
            local min,mag=face:getFilter()
            assert(min=="nearest" and mag=="nearest" and face==Faces.image(id),id)
            rect(cx-56,y+11,116,155,"090820")
            g.setColor(1,1,1)
            g.draw(face,cx-60,y,0,2,2)
            title(Cards[id].name,cx,y+182,29,"f0ebff","center",156)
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
    g.push("all")
    g.origin()
    g.setScissor()
    g.setCanvas(canvas)
    View.resize(1280,720)
    g.clear(0.060,0.049,0.141,1)
    local gold,blue,pink="ffd16b","94dcff","ff96be"
    rect(22,20,w-44,76,"211d44")
    Art.icon("tower",79,59,5,gold)
    title("CHESS TOWER",126,55,67,gold)
    title("69 NOVAS CARTAS",w-285,57,40,"fff4dc","right")
    rect(w-249,34,2,48,"574f7c")
    title("v0.2.3",w-61,56,52,gold,"right")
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
    g.pop()
    View.resize(g.getPixelDimensions())
    local data=canvas:newImageData()
    local out=assert(io.open("captures/cartas-v0.2.3.png","wb"))
    out:write(data:encode("png"):getString())
    out:close()
    data:release()
    canvas:release()
    for _,font in pairs(fonts) do font:release() end
end
