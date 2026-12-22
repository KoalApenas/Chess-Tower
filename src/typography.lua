local View = require("src.viewport")
local g = love.graphics
local Typography = {}
local faces = {
    display = {path="assets/fonts/jersey10-Jersey10-Regular.ttf", hint="mono"},
    label = {path="assets/fonts/chakrapetch-ChakraPetch-SemiBold.ttf", hint="normal"},
}

-- Keep hot sizes across resize events without retaining a font atlas for
-- every size the user passes through while dragging the window.
local fonts, slots, nextSlot = {}, {}, 1
local function font(px,small)
    local key = small and -px or px
    if fonts[key] then return fonts[key] end
    local face = small and faces.label or faces.display
    face.data = face.data or assert(love.filesystem.newFileData(face.path))
    local f = g.newFont(face.data,px,face.hint,1)
    f:setFilter("nearest","nearest")
    local old = slots[nextSlot]
    if old then
        fonts[old]:release()
        fonts[old] = nil
    end
    slots[nextSlot],fonts[key] = key,f
    nextSlot = nextSlot%48+1
    return f
end

-- Fit with a smaller outline rasterization, never by stretching a glyph atlas.
local function fit(s,size,limit,small)
    local px = math.max(1,math.floor(size*View.scale+.5))
    local f = font(px,small)
    local w = f:getWidth(s)
    if limit then
        local maxWidth = math.floor(limit*View.scale)
        while w>maxWidth and px>1 do
            px = math.max(1,math.min(px-1,math.floor(px*maxWidth/w)))
            f = font(px,small)
            w = f:getWidth(s)
        end
    end
    return f,w
end

function Typography.width(s,size,limit,small)
    local _,w = fit(s,size,limit,small)
    return w/View.scale
end

function Typography.draw(s,x,y,size,align,limit,small)
    local f,w = fit(s,size,limit,small)
    local px,py = View.pixel(x,y)
    if align=="center" then px=px-math.floor(w/2)
    elseif align=="right" then px=px-w end
    g.print(s,f,px,py-math.floor(f:getHeight()/2))
    return w/View.scale
end

return Typography
