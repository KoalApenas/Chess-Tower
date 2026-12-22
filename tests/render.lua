local g = love.graphics
local UI = require("src.ui")
local View = require("src.viewport")
local Battle = require("src.battle")

-- Compare every pixel of actual UI text with a fresh, native-size TrueType
-- rendering. This catches a second scale pass even if the text still fits.
local function checkText(canvas, s, size, small)
    local path = small and "assets/fonts/chakrapetch-ChakraPetch-SemiBold.ttf"
        or "assets/fonts/jersey10-Jersey10-Regular.ttf"
    local px = math.floor(size*View.scale+.5)
    local font = g.newFont(path,px,small and "normal" or "mono",1)
    font:setFilter("nearest","nearest")
    local x,y=View.pixel(135,55)
    local w=font:getWidth(s)
    local function render(draw)
        g.setCanvas(canvas)
        g.clear(0,0,0,1)
        g.setColor(1,1,1)
        draw()
        g.setCanvas()
        return canvas:newImageData():getString()
    end
    local expected=render(function()
        g.print(s,font,x-math.floor(w/2),y-math.floor(font:getHeight()/2))
    end)
    local actual=render(function()
        UI.text(s,135,55,size,"ffffff","center",255,small)
    end)
    assert(actual==expected,("Glyph mismatch for %s at %d px"):format(s,px))
    assert(math.abs(UI.measure(s,size,nil,small)*View.scale-w)<.001)
    font:release()
end

return function()
    local canvas = g.newCanvas(900,370,{dpiscale=1})
    g.push("all")
    g.origin()
    g.setScissor()
    for _,size in ipairs({{880,495},{960,600},{1280,720},{1786,1004},{1920,1080},{2560,1440},{3840,2160}}) do
        View.resize(size[1],size[2])
        checkText(canvas,"Novo jogo",39,false)
        checkText(canvas,"Opções",44,false)
        checkText(canvas,"Português",17,true)
        assert(UI.measure(("W"):rep(24),31,163)<=163)
        for j=0,7 do
            local edge = View.pixel(72,72)
            for i=0,7 do
                local left,_,width = View.rect(72+i*72,72+j*72,72,72)
                assert(edge==left)
                edge=left+width
                local x,y=View.pixel(108+i*72,108+j*72)
                local square=Battle.square({side="w"},View.point(x,y))
                assert(square==string.char(97+i)..(8-j))
            end
            assert(edge==View.pixel(648,72))
        end
    end
    g.pop()
    canvas:release()
    View.resize(g.getPixelDimensions())
    print("OK  Texto nativo, casas e cliques em sete resoluções")
end
