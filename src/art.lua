-- Native-pixel sprites. The same silhouettes use separate light and dark palettes.
local g = love.graphics
local View = require("src.viewport")
local Art = {}
local sprites, colors = {}, {}

local function rgb(hex)
    if not colors[hex] then
        colors[hex] = {tonumber(hex:sub(1,2),16)/255, tonumber(hex:sub(3,4),16)/255, tonumber(hex:sub(5,6),16)/255}
    end
    return colors[hex]
end

function Art.color(c, alpha)
    local v = rgb(c)
    g.setColor(v[1],v[2],v[3],alpha or 1)
end

local foot = {
    "...hhhmmmmmmsss..",
    "..hlllllllllmmss.",
    ".hhmmmmmmmmmmssss",
    ".dddddddddddddddd",
}
local pieces = {
    P = {
        "......hhhmm......",
        ".....hhlmmms.....",
        "....hhlmmmmsd....",
        "....hlmmmmssd....",
        ".....mmssssd.....",
        "....hhmmmmsss....",
        "...hlllllmmmss...",
        "....ddssssddd....",
        ".....hlmmssd.....",
        "....hllmmmssd....",
        "...hhllmmmsssd...",
    },
    B = {
        ".......hms.......",
        ".......msd.......",
        ".......hlm.......",
        "......hlmss......",
        ".....hhlmmss.....",
        "....hhllmddss....",
        "...hhllmddmssd...",
        "...hllmddmmssd...",
        "...hlmmmmmsssd...",
        "....hmmmmsssd....",
        ".....mmssssd.....",
        "...hllllmmmsss...",
        "....dssssssdd....",
        ".....hlmmssd.....",
        "....hhlmmsssd....",
        "...hhlmmmmsssd...",
    },
    R = {
        "..hhm..hhm..hms..",
        "..hlm..hlm..hms..",
        "..hlmmmhmmmmsss..",
        "..hlmmmmmmmmssd..",
        "..hmmmmmmmmsssd..",
        "...hhllllmmmss...",
        "....dssssssdd....",
        "....hlmmmmssd....",
        "....hlmddmssd....",
        "....hlmddmssd....",
        "....hlmmmmssd....",
        "....hlmmmmssd....",
        "...hhlmmmmsssd...",
        "...hmmmmmmmssd...",
    },
    N = {
        ".....h.....m.....",
        ".....hhmmmms.....",
        ".....hlllmmsss...",
        "....hhlmmmmdssd..",
        "...hhlllmmmmdssd.",
        "...hlddmmmmmmdsd.",
        "..hllmmmmmmsmdssd",
        ".hhllmmmmmmssmdsd",
        "hlmmmmmsssmsmmdsd",
        "hdmmmsssdmmsmmsdd",
        "hmssdd..hmmsmmssd",
        ".ssd...hhmmssmssd",
        "......hhlmmmssssd",
        ".....hhlmmmssssd.",
        "....hhlmmmssssd..",
        "...hhlmmmmssssd..",
    },
    Q = {
        ".......hms.......",
        "..hm...msd...hm..",
        "..ms....l....ms..",
        "hm.l...hlm...s.hm",
        "ms.hl..hlm..ms.ms",
        ".hlhlmhlmmmmmsss.",
        ".hllmlhlmmmmsssd.",
        "..hllmmmhmmsmss..",
        "..hlmdmlalmddsd..",
        "...hlmmmdmmssd...",
        "...hhlllllmmss...",
        "....dssssssdd....",
        ".....hlmmssd.....",
        ".....hlmmssd.....",
        "....hhlmmmssd....",
        "...hhlmmmmsssd...",
    },
    K = {
        ".......hhm.......",
        ".....hhlllms.....",
        ".....mmmmsss.....",
        ".......hms.......",
        ".......hlm.......",
        "..hhh..hlm..mmm..",
        ".hlllmhlmmhmmsss.",
        "hllmmmlammhmmmssd",
        "hlmmmslaamsmmmssd",
        ".hmmmmmlmmmssssd.",
        "..hmmmmmmmssssd..",
        "...hhllllmmmss...",
        "....dssssssdd....",
        "....hlmmmmssd....",
        "....hlmmmmssd....",
        "...hhlmmmmsssd...",
    },
}
local light = {h="fffef0",l="fff3d2",m="ffdfa5",s="d79462",d="894553",a="e44c49",o="271932"}
local dark = {h="afa8ed",l="7569ac",m="41376c",s="261e4a",d="110f2a",a="ffb74e",o="0c0b24"}

local function pieceData(rows, palette)
    local data = love.image.newImageData(24,24)
    local points = {}
    for i = 1,#rows + #foot do
        local row = rows[i] or foot[i-#rows]
        for j = 1,#row do
            local color = palette[row:sub(j,j)]
            if color then
                local x, y = j + 3, 21 - #rows - #foot + i
                points[#points+1] = {x,y,color}
                for dx=-1,1 do
                    for dy=-1,1 do
                        data:setPixel(x+dx,y+dy,unpack(rgb(palette.o)))
                    end
                end
            end
        end
    end
    for _,p in ipairs(points) do data:setPixel(p[1],p[2],unpack(rgb(p[3]))) end
    return data
end

local symbols = {
    heart = {"01110001110","11111011111","11111111111","11111111111","01111111110","00111111100","00011111000","00001110000","00000100000"},
    coin = {"001111100","010000010","100111001","101010101","101110101","101010101","100111001","010000010","001111100"},
    play = {"1100000","1111000","1111110","1111111","1111110","1111000","1100000"},
    back = {"000110000","001110000","011111110","111111111","011100011","001100011","000100110"},
    pause = {"11100111","11100111","11100111","11100111","11100111","11100111","11100111","11100111"},
    next = {"11000","11100","01110","00111","01110","11100","11000"},
    continue = {"0001111100","0011111110","0110000111","1111100011","0111000011","0010000011","0000000111","0011111110","0001111100"},
    settings = {"00001110000","01101110110","01111111110","00111011100","11110001111","11100000111","11110001111","00111011100","01111111110","01101110110","00001110000"},
    exit = {"1111111000","1100000000","1100001100","1100000110","1101111111","1100000110","1100001100","1100000000","1111111000"},
    globe = {"00011111000","00100100100","01001001010","10010001001","10010001001","11111111111","10010001001","10010001001","01001001010","00100100100","00011111000"},
    crown = {"00000100000","10001110001","11000100011","11101110111","01111111110","01111111110","00111111100","00000000000","00111111100"},
    bolt = {"00001111","00011110","00111100","01111000","11111111","00011110","00111100","00111000","01110000","01100000","01000000"},
    joker = {"00100000100","01011111010","10001110001","00111111100","00111111100","00011111000","00010001000","00001110000"},
    cog = {"00000100000","00001110000","00001110000","00011111000","01111111110","11111111111","01111111110","00011111000","00001110000","00001110000","00000100000"},
    tick = {"000000011","000000111","000001110","100011100","110111000","011110000","001100000"},
    tower = {"1100110011","1100110011","1111111111","0111111110","0011111100","0011001100","0011001100","0011111100","0111111110","1111111111"},
    time = {"111111111","011000110","011101110","001111100","000111000","001101100","011010110","011111110","111111111"},
    edit = {"000000110","000001111","000010110","000111010","001111100","011111000","011110000","101100000","111000000"},
    sound = {"00001000100","00011010010","00111001001","11111001001","11111001001","11111001001","00111001001","00011010010","00001000100"},
    mute = {"00001000000","00011000000","00111010001","11111001010","11111000100","11111001010","00111010001","00011000000","00001000000"},
}

-- Hand-lettered title, built on an eleven pixel cap height.
local letters = {
    C={"..######.",".########","###...###","###....##","###......","###......","###......","###....##","###...###",".########","..######."},
    H={"####.####","###...###","###...###","###...###","#########","#########","###...###","###...###","###...###","###...###","####.####"},
    E={"#########","#########",".###...##",".###.#...",".######..",".######..",".###.#...",".###...##",".###...##","#########","#########"},
    S={".#######.","#########","###...###","###....##","#####....",".#######.","....#####","##....###","###...###","#########",".#######."},
    T={"#########","#########","##.###.##","#..###..#","...###...","...###...","...###...","...###...","...###...","...###...","..#####.."},
    O={"..#####..",".#######.","###...###","###...###","###...###","###...###","###...###","###...###","###...###",".#######.","..#####.."},
    W={"####..#..####","###..###..###","###..###..###","###..###..###","###..###..###","###.#####.###","###.#####.###",".#####.#####.",".#####.#####.","..###...###..","..###...###.."},
    R={"########.","#########",".###..###",".###..###",".########",".#######.",".######..",".###.###.",".###..###",".###..###","####..####"},
}

local function title()
    local canvas = g.newCanvas(460,220,{dpiscale=1})
    g.push("all")
    g.setCanvas(canvas)
    g.clear(0,0,0,0)
    local function word(text, y, colorset)
        local width = 0
        for i=1,#text do width=width+#letters[text:sub(i,i)][1]+1 end
        local start = 230-(width-1)*4
        local function layer(col, shift, pad)
            local x = start
            for i=1,#text do
                local rows = letters[text:sub(i,i)]
                for r, row in ipairs(rows) do
                    Art.color(col or colorset[r])
                    for c=1,#row do
                        if row:sub(c,c)=="#" then
                            g.rectangle("fill",x+(c-1)*8-pad,y+(r-1)*8+shift-pad,8+2*pad,8+2*pad)
                        end
                    end
                end
                x=x+(#rows[1]+1)*8
            end
        end
        layer("090820",12,6)
        layer("090820",0,6)
        layer("592038",10,2)
        layer("ac4b41",6,1)
        layer(nil,0,0)
    end
    word("CHESS",7,{"ffffff","fffbea","fffbea","fffbea","fffbea","fff6dc","ffe8bc","ffe8bc","ffd79e","ffd79e","e29d71"})
    word("TOWER",105,{"fff8c6","ffe896","ffe896","ffdc71","ffdc71","ffcb60","ffb74f","ffb74f","ffa148","ff9943","f27940"})
    g.pop()
    -- Canvas pixels are discarded on a video mode change. Keep a reloadable image.
    local image = g.newImage(canvas:newImageData())
    image:setFilter("nearest","nearest")
    return image
end

function Art.init()
    for name,rows in pairs(pieces) do
        local data = pieceData(rows,light)
        if name == "R" then love.window.setIcon(data) end
        sprites[name] = g.newImage(data)
        sprites[name:lower()] = g.newImage(pieceData(rows,dark))
    end
    for _,sprite in pairs(sprites) do sprite:setFilter("nearest","nearest") end
    Art.background = g.newImage("assets/tower.png",{mipmaps=true})
    Art.background:setFilter("linear","nearest")
    Art.background:setMipmapFilter("linear")
    Art.title = title()
end

function Art.logo(cx,y)
    local w,h=Art.title:getDimensions()
    local x,top=View.pixel(cx,y)
    local width,height=math.floor(w*View.scale+.5),math.floor(h*View.scale+.5)
    g.setColor(1,1,1,1)
    g.draw(Art.title,x-math.floor(width/2),top,0,width/w,height/h)
end

function Art.piece(piece,x,y,size)
    local cx,cy=View.pixel(x,y)
    local pixels=math.floor(size*View.scale+.5)
    local half=math.floor(pixels/2)
    g.setColor(1,1,1,1)
    g.draw(sprites[piece],cx-half,cy-half,0,pixels/24)
end

function Art.icon(name,x,y,unit,c,alpha)
    local rows = symbols[name]
    Art.color(c,alpha)
    local cx,cy=View.pixel(x,y)
    unit=unit*View.scale
    local left,top = cx-math.floor(#rows[1]*unit/2),cy-math.floor(#rows*unit/2)
    for i,row in ipairs(rows) do
        local y1=top+math.floor((i-1)*unit+.5)
        local y2=top+math.floor(i*unit+.5)
        for j=1,#row do
            if row:sub(j,j)=="1" then
                local x1=left+math.floor((j-1)*unit+.5)
                local x2=left+math.floor(j*unit+.5)
                g.rectangle("fill",x1,y1,x2-x1,y2-y1)
            end
        end
    end
end

return Art
