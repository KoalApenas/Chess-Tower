-- Card faces stay in their own pixel grid. Position, lighting and the burn
-- front are all evaluated on the same projectively transformed quad.
local View = require("src.viewport")
local Art = require("src.card_art")
local UI = require("src.ui")
local g = love.graphics
local FX = {}
local shader,mesh

local vertex = [[
extern vec2 tilt;
vec4 position(mat4 transform_projection, vec4 vertex_position) {
    vec4 v = vertex_position;
    v.w += dot(v.xy,tilt)*0.195;
    v.xy *= vec2(1.0)-tilt*tilt*0.078;
    return transform_projection*v;
}
]]

local pixel = [[
extern vec2 tilt;
extern number shine;
extern number clockTime;
extern number burn;

float speckle(vec2 p) {
    vec3 a=fract(vec3(p.xyx)*vec3(0.1267,0.1537,0.1129));
    a+=dot(a,a.zyx+19.41);
    return fract((a.x+a.y)*a.z);
}
float cloud(vec2 p) {
    vec2 i=floor(p);
    vec2 f=smoothstep(vec2(0.0),vec2(1.0),fract(p));
    float a=mix(speckle(i),speckle(i+vec2(1,0)),f.x);
    float b=mix(speckle(i+vec2(0,1)),speckle(i+vec2(1,1)),f.x);
    return mix(a,b,f.y);
}

vec4 effect(vec4 color, Image image, vec2 uv, vec2 screen_coords) {
    vec4 base = Texel(image,uv);
    if (base.a<0.01) discard;
    vec2 cell = floor(uv*vec2(60.0,80.0));
    vec2 p = uv-vec2(0.5);
    if (shine>0.001) {
        float stripe = p.x+p.y*0.58+dot(tilt,vec2(0.38,0.24));
        float edge = abs(stripe+0.47*sin(clockTime*1.85));
        float gloss = 1.0-smoothstep(0.0,0.145,edge);
        vec3 spectrum=0.62+0.38*cos(vec3(0.0,2.1,4.2)+stripe*6.2+clockTime*1.3);
        float sheen = 1.0-smoothstep(0.0,0.53,edge);
        float light = mix(0.35,1.0,smoothstep(0.18,0.73,base.r+base.g));
        float prism = speckle(cell)*0.22 + 0.055*mod(cell.y,2.0);
        base.rgb += shine*light*(spectrum*sheen*(prism+0.16)+gloss*0.275);
    }
    if (burn>0.0) {
        float height=1.0-cell.y/80.0;
        float rough=0.33*cloud(cell/15.0)+0.17*cloud(cell/5.0)+0.08*speckle(cell);
        float d=height*0.92+rough+0.08*uv.x+0.10-burn*1.70;
        if (d<0.0) discard;
        if (d<0.145) {
            vec3 heat=mix(vec3(1.0,0.98,0.67),vec3(1.0,0.22,0.04),smoothstep(0.0,0.063,d));
            heat=mix(heat,vec3(0.25,0.016,0.04),smoothstep(0.06,0.10,d));
            base.rgb=mix(heat,base.rgb,smoothstep(0.10,0.145,d));
        }
    }
    return base*color;
}
]]

local function init()
    shader=g.newShader(pixel,vertex)
    mesh=g.newMesh({
        {-.5,-.5,0,0},{.5,-.5,1,0},{.5,.5,1,1},{-.5,.5,0,1}
    },"fan","static")
end

local function clamp(v)
    return math.min(1,math.max(-1,v))
end

-- Damped springs drive pickup, pointer lag, and the settle after a drop.
-- Substeps keep the same response when the game is capped at 30 fps.
local function spring(x,v,goal,dt,k,d)
    v = v + ((goal-x)*k-v*d)*dt
    return x+v*dt,v
end

function FX.start(x,y,scale,angle)
    return {x=x,y=y,z=scale or 1,vx=0,vy=0,vz=0,tx=0,ty=0,a=angle or 0,va=0,light=0}
end

function FX.pose(prev,x,y,rx,ry,hot,drag,dt)
    local s=prev or FX.start(x,y)
    rx,ry=clamp(rx),clamp(ry)
    local n=math.max(1,math.ceil(math.min(dt,.1)*120))
    local h=math.min(dt,.1)/n
    for _=1,n do
        s.x,s.vx=spring(s.x,s.vx,x,h,1500,59)
        s.y,s.vy=spring(s.y,s.vy,y,h,1500,59)
        s.z,s.vz=spring(s.z,s.vz,drag and 1.17 or hot and 1.095 or 1,h,580,28)
        local speed=clamp(s.vx/1800)
        local twist=drag and speed*.26 or hot and rx*.05 or 0
        s.a,s.va=spring(s.a,s.va,twist,h,370,26)
        local blend=1-math.exp(-18*h)
        s.tx=s.tx+((drag and speed or hot and rx or 0)-s.tx)*blend
        s.ty=s.ty+((drag and clamp(s.vy/2000) or hot and ry or 0)-s.ty)*blend
        s.light=s.light+((hot and 1 or 0)-s.light)*blend
    end
    return s
end

function FX.draw(id,x,y,w,h,pose,fire)
    local angle=pose and pose.a or 0
    local lift=pose and pose.light or 0
    local img=Art.image(id)
    if not fire and lift<.01 and math.abs(angle)<.002 and (not pose or math.abs(pose.z-1)<.002) then
        local left,top,pw,ph=View.rect(x-w/2,y-h/2,w,h)
        local sx,sy=pw/img:getWidth(),ph/img:getHeight()
        g.setColor(.02,.015,.07,.65)
        g.draw(img,left,top+math.floor(3*View.scale+.5),0,sx,sy)
        g.setColor(1,1,1)
        g.draw(img,left,top,0,sx,sy)
        return
    end
    if not shader then init() end
    local px,py=View.pixel(x,y)
    local size=View.scale*(pose and pose.z or 1)
    g.push("all")
    mesh:setTexture(img)
    shader:send("shine",lift)
    shader:send("tilt",pose and {pose.tx,pose.ty} or {0,0})
    shader:send("clockTime",UI.time)
    shader:send("burn",fire or 0)
    g.setShader(shader)
    g.setColor(.02,.015,.07,.65)
    g.draw(mesh,px+lift*5*size,py+(3+lift*6)*size,angle,w*size,h*size)
    g.setColor(1,1,1)
    g.draw(mesh,px,py,angle,w*size,h*size)
    g.pop()
end

function FX.burn(f)
    local t,x,y,w,h=f.t,f.x,f.y,f.w,f.h
    y=y-34*t
    FX.draw(f.id,x,y,w,h,f.pose,t)
    for i=1,44 do
        local life=(t-(i*0.2317%1)*.64-.08)*3.8
        if life>0 and life<1 then
            local u=(i*0.6364%1)-.5
            local px=x+u*w+math.sin(i+life*5)*8
            local py=y+(.56-t)*h-life*24+math.sin(i*32)*11
            local color=life<.28 and "fff8c4" or life<.6 and "ffb53f" or "ff5427"
            UI.rect(px,py,3,3+2*(i%2),color,1-life)
        end
    end
end

return FX
