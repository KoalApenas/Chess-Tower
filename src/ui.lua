local Art = require("src.art")
local View = require("src.viewport")
local Typography = require("src.typography")
local g = love.graphics
local UI = {point=View.point, measure=Typography.width}
local hand, arrow, cursor
local skyShader

-- Apply the phosphor pattern only to the illustration. Typography, pieces
-- and hit targets keep their native pixel grid, including on high DPI.
local skyEffect=[[
extern number phase;
vec4 effect(vec4 tint, Image art, vec2 uv, vec2 pixel) {
    vec2 d = uv - vec2(0.5);
    float falloff = 1.0 - dot(d,d)*0.46;
    float lines = 0.965 + 0.035*cos(pixel.y*2.0944);
    float air = sin(phase*0.46 + uv.y*8.0 + cos(uv.x*11.0));
    vec4 sampleColor = Texel(art,uv);
    sampleColor.rgb *= falloff*lines;
    sampleColor.rgb += vec3(0.013,0.004,0.025)*(1.0+air);
    return sampleColor*tint;
}
]]

UI.c = {
    ink="0b0922", night="141331", panel="1d1d40", raised="292953",
    edge="535184", muted="aea9d3", pale="dad6f4", white="fff4db",
    gold="ffd16b", amber="f09b53", pink="ff6d81", mint="81dfbc",
}

function UI.init()
    hand, arrow = love.mouse.getSystemCursor("hand"), love.mouse.getSystemCursor("arrow")
    Art.init()
    skyShader=g.newShader(skyEffect)
end

function UI.begin(app)
    View.resize(g.getPixelDimensions())
    UI.time = app.prefs.animation and app.elapsed or 0
    UI.mouseX, UI.mouseY = UI.point(love.mouse.getPosition())
    UI.buttons, UI.active, UI.hot = {},true,nil
    UI.focus, UI.keys = app.focus,app.keys
    g.clear(0.025,0.02,0.075)
    g.push()
    g.origin()
    g.setScissor(View.left,View.top,View.width,View.height)
end

function UI.finish(app)
    g.setScissor()
    g.pop()
    local target = UI.hot and hand or arrow
    if cursor ~= target then love.mouse.setCursor(target) cursor = target end
    app.buttons = UI.buttons
end

function UI.rect(x,y,w,h,c,a)
    Art.color(c,a)
    g.rectangle("fill",View.rect(x,y,w,h))
end

function UI.box(x,y,w,h,c,corner,a)
    local k = corner or 5
    UI.rect(x+k,y,w-2*k,k,c,a)
    UI.rect(x,y+k,w,h-2*k,c,a)
    UI.rect(x+k,y+h-k,w-2*k,k,c,a)
end

function UI.panel(x,y,w,h,fill,edge)
    local c = UI.c
    UI.box(x-3,y+3,w+6,h+6,c.ink,9,0.78)
    UI.box(x-2,y-2,w+4,h+4,c.ink,8)
    UI.box(x,y,w,h,edge or c.edge,7)
    UI.box(x+2,y+2,w-4,h-4,fill or c.night,6)
    UI.rect(x+10,y+3,w-20,2,c.white,.06)
end

-- Text positions refer to the optical midline.
function UI.text(s,x,y,size,color,align,limit,small)
    Art.color(color or UI.c.white)
    return Typography.draw(tostring(s),x,y,size,align,limit,small)
end

function UI.label(s,x,y,color,align,limit,size)
    UI.text(s,x,y,size or 17,color or UI.c.muted,align,limit,true)
end

function UI.contains(x,y,w,h,px,py)
    px,py=px or UI.mouseX,py or UI.mouseY
    return px>=x and px<x+w and py>=y and py<y+h
end

function UI.hit(id,x,y,w,h,fn)
    if not UI.active or not fn then return false end
    local buttons=UI.buttons
    buttons[#buttons+1]={id=id,x=x,y=y,w=w,h=h,fn=fn}
    local hover=UI.contains(x,y,w,h)
    if hover then UI.hot = id end
    return UI.keys and UI.focus==#buttons or not UI.keys and hover
end

function UI.button(id,s,x,y,w,h,fn,style,icon)
    local c = UI.c
    local hot = UI.hit(id,x,y,w,h,fn)
    local primary, danger = style=="gold",style=="red" or style=="sale"
    local fill = primary and (hot and "ffe7a3" or c.gold) or danger and (hot and "fd8c91" or "da5369") or (hot and "404075" or c.raised)
    local ink = primary and "38203a" or c.white
    local edge = primary and "ffeec2" or danger and "ff9b96" or (hot and c.gold or c.edge)
    if style=="sale" then
        fill,ink,edge=hot and "ffa4a5" or "ff7988","2e1027","ffc0af"
    end
    if not fn then fill,ink,edge = c.night,"8682a9","38375b" end
    if hot then y = y-2 end
    UI.box(x,y+5,w,h,c.ink,6)
    UI.box(x,y+3,w,h,primary and "b05a39" or danger and "8f374f" or "100f2b",6)
    UI.box(x,y,w,h,edge,6)
    UI.box(x+2,y+2,w-4,h-4,fill,5)
    if icon then Art.icon(icon,x+(s=="" and w/2 or 25),y+h/2,2,ink) end
    UI.text(s,x+w/2+(icon and 10 or 0),y+h/2-1,h>=50 and 35 or 29,ink,"center",w-(icon and 52 or style=="sale" and 12 or 24))
    return hot
end

function UI.shade()
    UI.rect(0,0,1280,720,UI.c.ink,.77)
end

function UI.dialog(title,w,h)
    UI.shade()
    local x,y=640-w/2,360-h/2
    UI.panel(x,y,w,h,UI.c.night,"8271a0")
    UI.rect(x+20,y+76,w-40,2,"403c67")
    UI.text(title,640,y+37,47,UI.c.gold,"center",w-68)
    for _,i in ipairs({-1,1}) do Art.icon("cog",640+i*(w/2-29),y+38,1,UI.c.amber) end
    return x,y
end

function UI.sky(darken)
    local img = Art.background
    g.setColor(1,1,1)
    if skyShader and UI.time>0 then
        skyShader:send("phase",UI.time)
        g.setShader(skyShader)
    end
    g.draw(img,View.left,View.top,0,View.width/img:getWidth(),View.height/img:getHeight())
    g.setShader()
    local t=UI.time
    for i=1,64 do
        local x=(i*137+43)%1260
        local y=(i*i*51+71)%315
        if (x<777 or x>1130) and (x>275 or y>75) then
            local a=math.max(0,math.sin(i*4.3+t*(.65+i%3*.23)))
            UI.rect(x,y,2,2,"fffbe5",a)
            if a>.85 then
                UI.rect(x-3,y,8,2,"fffbe5",(a-.85)*4)
                UI.rect(x,y-3,2,8,"fffbe5",(a-.85)*4)
            end
        end
    end
    for i=1,27 do
        local phase=(i*.27+t*.035)%1
        local x=575+(i*269)%716+math.floor(math.sin(t*.4+i)*15)
        local y=math.floor(706-305*phase)
        UI.rect(x,y,i%2+2,i%2+2,"ffd36b",.85*math.sin(phase*math.pi))
    end
    if darken then UI.rect(0,0,1280,720,"100e29",darken) end
end

function UI.lives(x,y,count)
    for i=1,3 do
        local cx=x+(i-1)*30
        Art.icon("heart",cx,y+3,2,UI.c.ink)
        Art.icon("heart",cx,y,2,i<=count and "fa5776" or "514769")
        if i<=count then UI.rect(cx-7,y-5,4,3,"ffb8a2") end
    end
end

function UI.gold(x,y,cash)
    Art.icon("coin",x,y,2,UI.c.gold)
    UI.text("$"..cash,x+17,y,31,UI.c.gold)
end

return UI
