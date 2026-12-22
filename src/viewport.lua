-- Layout and hit tests use 1280 x 720. Only draw calls use framebuffer pixels.
local View = {scale=1, left=0, top=0, width=1280, height=720}
local function round(v) return math.floor(v+.5) end

function View.resize(w,h)
    View.scale = math.min(w/1280,h/720)
    View.width,View.height = round(1280*View.scale),round(720*View.scale)
    View.left,View.top = math.floor((w-View.width)/2),math.floor((h-View.height)/2)
end

function View.pixel(x,y)
    return View.left+round(x*View.scale),View.top+round(y*View.scale)
end

function View.point(x,y)
    return (x-View.left)/View.scale,(y-View.top)/View.scale
end

-- Adjacent rectangles must share an edge, even on a fractional scale.
function View.rect(x,y,w,h)
    local left,top=View.pixel(x,y)
    local right,bottom=View.pixel(x+w,y+h)
    return left,top,right-left,bottom-top
end

return View
