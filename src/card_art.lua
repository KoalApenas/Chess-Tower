-- Miniatures are drawn on a 60 x 80 pixel grid. Keep labels in the native
-- text renderer so the illustrations can rotate without blurring the type.
local Cards = require("src.cards")
local Art = { rarity={"8fcbff","7aebbd","c398ff","ffbb51"} }
local cache = {}
local colors = {
    gold={"fff9c7","ffe381","ffb149","dc6e33","833d3c"},
    pearl={"ffffef","ffedc6","e9b594","ac7483","63406c"},
    flame={"fff4b0","ffba62","ff7652","c43658","732355"},
    rose={"ffefef","ffaab6","ff5c91","c03371","702857"},
    tide={"eaffff","aaf7ff","62cff4","3883ca","294080"},
    leaf={"f5ffc3","c5f373","72cc67","249870","14666a"},
    dusk={"ffefff","dfbdff","b079ee","7049c8","433373"},
    mist={"e8fff5","9cffe1","4dd9c2","239ba9","215781"},
    iron={"fcf5ff","c8c2eb","8c8ecd","595aa6","353c79"},
    dark={"ddc5ff","9a7bb4","644979","3b2755","231738"},
}

-- # body, + highlight, * accent, - engraved shadow.
local shapes={
    pawn={
        "....####....","...#+####...","..#++#####..","..##########","...#######..","....#####...",
        "..#########.","...-------..","....#####...","...#######..","..#########.",".###########",
        "############",
    },
    horse={
        "....##...##....","....#######....","....#+++####...","...#++#######..","..#++#####-###.",
        "..#--######-##.",".##########-###","#######--###-##","#-####-..###-##","####-..#####-##",
        "......#++###-##",".....#++#######","....#++#######.","...###########.",".##############",
    },
    bishop={
        "......##......","......##......",".....####.....","....######....","...##+#--##...",
        "..##+#--####..","..###--#####..","...########...","....######....","..##########..",
        "...--------...","....######....","...########...","..##########..",".############.",
    },
    rook={
        ".###..##..###.",".###..##..###.",".############.",".############.","..##########..",
        "...--------...","...########...","...#+#--###...","...#+#--###...","...#+######...",
        "..##########..",".############.",".------------.","##############",
    },
    queen={
        "......##......",".##..####..##.",".##...##...##.","#.#..####..#.#","####.####.####",
        ".############.",".##--#**#--##.","..####**####..","..##########..","...--------...",
        "....######....","...########...","..##########..",".############.",
    },
    king={
        "......##......","....######....","....######....","......##......",".####.##.####.",
        "######**######","#++##****##+##","######**######",".############.","..##########..",
        "...--------...","....######....","...########...","..##########..",".############.",
    },
    snow={
        ".......+.......","...+.+.#.+.+...","..##..###..##..","...##..#..##...","....##.#.##....",
        ".+...#####...+.","..#..#+*+#..#..","+####**+**####+","..#..#+*+#..#..",".+...#####...+.",
        "....##.#.##....","...##..#..##...","..##..###..##..","...+.+.#.+.+...",".......+.......",
    },
    ghost={
        ".....####.....","...########...","..##++######..",".##+#########.",".#+##########.",
        "###--####--###","###--####--###","######**######","##############","##############",
        "##############","####.####.####","###..###..###.","##...##...##..",
    },
    clock={
        ".....####.....",".....####.....","...########...","..##++++++##..",".##+++--+++##.",
        "#+++++--+++++#","#+++++--+++++#","#+++++**-++++#","#+++++**--+++#","#++++++++--++#",
        ".##++++++++##.","..##++++++##..","...########...",
    },
    coin={
        "....######....","..##########..",".###++++++###.",".##+##--###+#.","##+#------#+##",
        "##+#--#####+##","##+##----##+##","##+####---#+##","##+#------#+##","##+###--###+##",
        ".##+######+##.",".###++++++###.","..##########..","....######....",
    },
    hammer={
        "........#......",".......#+#.....","......#++##....",".....#++####...","....#++######..",
        ".....#####.###.","......###...###",".....**.##..###","....**...#####.","...**.....###..",
        "..**.......#...",".**............","**.............",
    },
    potion={
        "....******....","...########...","....#+###-....","....#+###-....","...#++####-...",
        "..#+#######-..",".#+#########-.","#++****###***-","#+****+******-","##***+++*****-",
        "##****+******-",".#**********-.","..#********-..","...--------...",
    },
    shield={
        "......##......","....######....","..##########..","####++++++####","###++####++###",
        "###**####**###","###***##***###",".##******#*##.",".###*****####.","..###***####..",
        "..####*#####..","...########...","....######....","......##......",
    },
    eye={
        "......#......","..#...#...#..","...#.....#...","....#####....","..###***###..",
        ".##+**-**+##.","#+++*---*+++#",".##+**-**+##.","..###***###..","....#####....",
        "...#.....#...","..#...#...#..","......#......",
    },
    skull={
        "....######....","..##########..",".##+++#######.","##++##########","#+############",
        "###---##---###","##----##----##","##----##----##",".#####--#####.","..####--####..",
        "...########...","...##-##-##...","...##-##-##...",
    },
    hand={
        "......##.......","...##.##.##....","...##.##.##....","...##.##.##.##.","...##.##.##.##.",
        "##.###########.","##.###########.","###+++########.",".#############.","..############.",
        "...##########..","....########...","....########...","....########...",
    },
    up={
        "......#......",".....###.....","....#####....","...#######...","..#########..",
        ".###########.","#############","....#####....","....#####....","....#####....",
        "....#####....","....#####....",
    },
    heart={
        "..####...####..",".######.######.","###++##########","##++###########","##+############",
        "###############",".#############.","..###########..","...#########...","....#######....",
        ".....#####.....","......###......",".......#.......",
    },
    quake={
        "######...######","##++###..#++###","######..#######","#####..########","....##......##.",
        "######...######","#######..######","#####...#######","####..#########","...###....##...",
        "######..#######","#######..######","########...####","#########...###",
    },
    virus={
        "......###......","..#....#....#..",".###...#...###.","..##.#####.##..","....#######....",
        "...##**#####...","#..##**##**#..#","#######**######","#..#####**##..#","...##**#####...",
        "....#######....","..##.#####.##..",".###...#...###.","..#....#....#..","......###......",
    },
    crown={
        ".......#.......","#.....###.....#","##.....#.....##","###...###...###","####.#####.####",
        "###############",".##*##***##*##.",".######*######.","..###########..","..-----------..",
        "..###########..",
    },
    infinity={
        "...####...####...",".#######.#######.","###...#####...###","##.....###.....##",
        "###...#####...###",".#######.#######.","...####...####...",
    },
    star={
        ".......+.......",".......#.......","......###......","......###......",".....#####.....",
        "....#######....","..#####*#####..","+#####***#####+","..#####*#####..","....#######....",
        ".....#####.....","......###......","......###......",".......#.......",".......+.......",
    },
    swirl={
        ".....#####.....","...#########...","..###########..",".##########**#.",".#########****.",
        "#########******","########*******","#######********","######*********","#####****##****",
        ".###****####**.",".###****####**.","..##*****##**..","...#********...",".....*****.....",
    },
    monitor={
        "###############","#-------------#","#--------***--#","#--------***--#","#----***-***--#",
        "#----***-***--#","#-**-***-***--#","#-**-***-***--#","#-------------#","###############",
        ".....#####.....","....#######....","...#########...",
    },
    bolt={
        ".......#####.","......#####..",".....#####...","....#####....","...#####.....",
        "..###########",".###########.","###########..",".....#####...","....#####....",
        "...####......","..###........",".##..........","#............",
    },
    sword={
        "...........###","..........##+#",".........##+##","........##+##.",".......##+##..","......##+##...",
        "...*..#+##....","...**#+##.....","....**##......","...##**.......","..##..**......",".##.....*.....",
        "###...........","##............",
    },
    twin={
        "......#.....#..","......##....##.",".....####..####","......##....##.","##############.",
        "#############..","...............","..#############",".##############","..##....##.....",
        ".####..####....","..##....##.....","...#.....#.....",
    },
    plus={"....###....","....###....","....###....","....###....","###########","###########","###########","....###....","....###....","....###....","....###...."},
    percent={"..##.....##..",".####...###..",".####..###...","..##..###....",".....###.....","....###..##..","...###..####.","..###...####.","..##.....##.."},
    clover={"..###...###..",".#####.#####.","######.######","######.######",".#####.#####.","..#########..",".....###.....","..#########..",".#####.#####.","######.######","######.######",".#####.#####.","..###...###.."},
    dice={"...########...","..##########..",".############.","###--####--###","###--####--###","##############","######--######","######--######","##############","###--####--###","###--####--###",".############.","..##########..","...########..."},
    jester={
        ".##...###...##.","####.#####.####","#.###########.#","..###########..","...#########...",
        "...---------...","...++*+++*++...","...+++++++++...","....+*+++*+....","....++***++....",
        ".....+++++.....","......+++......",
    },
}

-- palette for the sky, subject, subject color, small emblem, emblem color.
local motifs={
    freeze={"tide","snow","tide"}, intangible={"dusk","ghost","mist"},
    time={"tide","clock","gold","plus","leaf"}, flip={"dusk","coin","gold","star","tide"},
    hammer={"flame","hammer","iron"}, antidote={"mist","potion","pearl","plus","leaf"},
    pawnLeap={"tide","pawn","pearl","horse","tide"}, cavalier={"rose","horse","pearl","crown","gold"},
    time2={"mist","clock","mist","plus","gold"}, cheat={"gold","eye","gold","star","rose"},
    yang={"iron","swirl","pearl","pawn","gold"}, poison={"leaf","potion","leaf","skull","pearl"},
    vaccine={"tide","shield","mist","plus","pearl"}, midas={"gold","hand","gold","star","pearl"},
    devalue={"rose","coin","gold","down","flame"}, value={"leaf","coin","gold","up","leaf"},
    yin={"dusk","swirl","dark","horse","pearl"}, mistress={"rose","queen","pearl","heart","rose"},
    time4={"dusk","clock","dusk","bolt","gold"}, quake={"flame","quake","gold"},
    virus={"rose","virus","flame"}, immunity={"leaf","shield","gold","potion","leaf"},
    dose={"mist","potion","tide","star","pearl"}, promote={"flame","pawn","gold","crown","gold"},
    control={"rose","eye","mist","ghost","dusk"}, infinity={"dusk","infinity","tide"},
    pandemic={"flame","virus","leaf","virus","flame"},
    goldQ={"rose","queen","gold"}, goldR={"flame","rook","gold"}, goldB={"dusk","bishop","gold"},
    goldN={"tide","horse","gold"}, goldP={"mist","pawn","gold"},
    goldPromo={"gold","crown","gold","up","mist"}, doubleGold={"gold","coin","gold","coin","pearl"},
    monitor={"tide","monitor","iron","eye","mist"}, timeBoost={"gold","clock","tide","bolt","gold"},
    strongVirus={"flame","virus","flame","bolt","gold"}, goldPoison={"leaf","potion","gold","coin","gold"},
    sadist={"rose","heart","flame","sword","iron"}, sacrifice={"dusk","sword","iron","coin","gold"},
    check={"rose","king","pearl","bolt","flame"}, rookMan={"dusk","rook","iron","queen","gold"},
    doublePawn={"tide","pawn","mist","pawn","gold"}, queenKnight={"flame","queen","rose","horse","gold"},
    refund={"dusk","skull","pearl","coin","gold"}, goldVirus={"gold","virus","gold"},
    fischer={"iron","twin","mist","dice","pearl"}, evilRook={"flame","rook","dark","skull","flame"},
    doubleKnight={"flame","horse","flame","horse","gold"}, extraPawn={"leaf","pawn","pearl","plus","gold"},
    emperor={"gold","king","gold","queen","pearl"}, zombie={"leaf","skull","leaf","virus","mist"},
    valuable={"rose","crown","gold","coin","gold"}, space={"tide","plus","gold"},
    reroll={"rose","dice","pearl"}, discount={"mist","percent","pearl"}, luck={"leaf","clover","leaf"},
}

local ink="17112e"
local rgb={}
local function color(s)
    if not rgb[s] then
        rgb[s]={tonumber(s:sub(1,2),16)/255,tonumber(s:sub(3,4),16)/255,tonumber(s:sub(5,6),16)/255}
    end
    return unpack(rgb[s])
end

-- Expansion subjects are individual pixel masks. The additional ramp is
-- = midtone, @ shadow, % glint. Badges share the original silhouettes.
for _,file in ipairs({"art_gambits_common","art_jokers_common","art_uncommon","art_rare","art_legendary","art_tokens"}) do
    for id,motif in pairs(require("src."..file)) do
        assert(Cards[id] and not motifs[id],"Unregistered or duplicate illustration "..id)
        motifs[id]=motif
    end
end

function Art.pixels(id)
    local c=assert(Cards[id],"Missing card "..tostring(id))
    local token,pack=c.kind=="token",c.kind=="pack"
    local W,H=60,token and 60 or 80
    local data=love.image.newImageData(W,H)
    local function dot(x,y,hex)
        if x>=0 and y>=0 and x<W and y<H then data:setPixel(x,y,color(hex)) end
    end
    local function rect(x,y,w,h,hex)
        for yy=y,y+h-1 do for xx=x,x+w-1 do dot(xx,yy,hex) end end
    end
    local function disk(x,y,r,hex)
        for dy=-r,r do
            local d=math.floor(math.sqrt(r*r-dy*dy))
            rect(x-d,y+dy,d*2+1,1,hex)
        end
    end
    local function box(x,y,w,h,k,hex)
        for j=0,h-1 do
            local d=math.max(0,k-math.min(j,h-1-j))
            rect(x+d,y+j,w-2*d,1,hex)
        end
    end
    local function gem(x,y,sz,hex)
        for i=-sz,sz do
            local d=sz-math.abs(i)
            rect(x-d,y+i,2*d+1,1,hex)
        end
    end
    local function glint(x,y,sz,col)
        rect(x-sz,y,2*sz+1,1,col)
        rect(x,y-sz,1,2*sz+1,col)
        dot(x,y,"ffffff")
    end

    local kind=c.kind
    local motif=motifs[token and c.base or c.id]
    if pack then
        local g=c.family=="gambits"
        motif={g and "tide" or "rose",g and "bolt" or "jester",g and "gold" or "pearl"}
    end
    assert(motif,"Missing illustration "..c.id)
    local sky=assert(colors[motif[1]],c.id)
    local trim=Art.rarity[c.rarity]
    local function stamp(what,cx,cy,scale,palette,secondary)
        local mask=type(what)=="table" and what or assert(shapes[what=="down" and "up" or what],c.id)
        local pal=assert(colors[palette],c.id)
        local accent=assert(colors[secondary or "gold"],c.id)
        local ox,oy=cx-math.floor(#mask[1]*scale/2),cy-math.floor(#mask*scale/2)
        for pass=1,2 do
            for j=1,#mask do
                local row=mask[what=="down" and #mask+1-j or j]
                for i=1,#row do
                    local ch=row:sub(i,i)
                    if ch~="." then
                        local x,y=ox+(i-1)*scale,oy+(j-1)*scale
                        if pass==1 then
                            rect(x-1,y-1,scale+2,scale+3,ink)
                        else
                            local step=(j/#mask+i/#row)*.5
                            local fill=pal[1+math.floor(step*3.7)]
                            if ch=="+" then fill=pal[1]
                            elseif ch=="-" then fill=ink
                            elseif ch=="=" then fill=accent[3]
                            elseif ch=="@" then fill=accent[4]
                            elseif ch=="%" then fill=accent[1]
                            elseif ch=="*" then
                                fill=(palette=="gold" or palette=="pearl") and "ed4880" or "ffc357"
                                if what=="swirl" then fill=palette=="pearl" and ink or "ffe2c1" end
                            end
                            rect(x,y,scale,scale,fill)
                            if j==1 or (mask[j-1]:sub(i,i)=="." and ch=="#") then rect(x,y,scale,1,pal[1]) end
                        end
                    end
                end
            end
        end
    end

    if token then
        local evolved=c.level==2
        disk(30,31,28,ink)
        disk(30,30,28,colors.gold[4])
        disk(30,28,27,colors.gold[1])
        disk(30,29,26,colors.gold[3])
        disk(30,29,22,ink)
        disk(30,29,20,sky[5])
        disk(30,29,17,sky[4])
        for i=1,16 do
            local t=i*math.pi/8
            local x,y=30+math.floor(24*math.cos(t)+.5),29+math.floor(24*math.sin(t)+.5)
            if evolved and i%2==0 then
                gem(x,y,5,ink)
                gem(x,y,4,colors.gold[2])
                gem(x,y,3,colors.iron[5])
                gem(x,y-1,2,colors.tide[3])
                dot(x-1,y-1,"ffffff")
            else
                gem(x,y,1,i%2==0 and ink or colors.gold[1])
            end
        end
        stamp(motif[2],30,29,2,motif[3],motif[6])
        glint(12,11,3,colors.gold[1])
        if evolved then
            -- The silk band stays legible when the shop compresses the token.
            for _,x in ipairs({13,37}) do
                box(x,48,11,9,2,ink)
                box(x+1,49,9,7,1,colors.flame[4])
            end
            box(18,45,24,15,3,ink)
            box(19,46,22,13,2,colors.gold[2])
            box(20,47,20,11,2,colors.rose[5])
            for _,x in ipairs({25,31}) do
                rect(x,49,4,1,colors.gold[1])
                rect(x+1,50,2,5,colors.gold[1])
                rect(x,55,4,1,colors.gold[2])
            end
            glint(47,12,2,"ffffff")
        end
    else
        box(0,0,60,80,5,ink)
        box(1,1,58,77,4,trim)
        box(2,2,56,75,3,sky[5])
        box(3,3,54,73,3,ink)
        box(4,4,52,71,3,sky[4])
        box(5,5,50,69,2,ink)
        for y=6,72 do
            for x=6,53 do
                local dx,dy=x-30,y-39
                local radius=math.sqrt(dx*dx+dy*dy)
                local ray=math.atan2(dy,dx)*10+radius*.125
                local tint=sky[math.sin(ray)>0 and 5 or 4]
                if radius>25 then tint=((x+y)%9==0 or (x-y)%9==0) and sky[5] or ink
                elseif radius<15 then tint=sky[math.cos(ray)>0 and 3 or 4]
                elseif math.abs(radius-20)<.6 then tint=sky[2]
                elseif radius>23 then tint=sky[5] end
                dot(x,y,tint)
            end
        end
        if kind=="joker" then
            for i=1,6 do
                gem(6,17+7*i,2,trim)
                gem(53,17+7*i,2,trim)
            end
            for i=0,4 do
                gem(14+i*8,10,4,sky[3])
                gem(14+i*8,10,2,ink)
            end
        elseif kind=="gambit" then
            for i=0,8 do
                dot(i+5,18-i,trim)
                dot(54-i,18-i,trim)
                dot(i+5,60+i,trim)
                dot(54-i,60+i,trim)
            end
            gem(30,9,6,ink)
            gem(30,9,4,trim)
            gem(30,9,2,sky[4])
        else
            for _,y in ipairs({1,71}) do
                rect(1,y,58,8,sky[3])
                for i=0,18 do
                    rect(2+i*3,y,1,7,sky[1])
                    rect(3+i*3,y+2,1,6,sky[4])
                end
            end
            for i=0,5 do
                rect(2,10+i*10,3,7,sky[2])
                rect(55,12+i*10,3,7,sky[3])
            end
            for i=1,c.size do gem(30+(i-(c.size+1)/2)*10,14,3,"fff3a8") end
        end
        stamp(motif[2],motif[4] and 27 or 30,motif[4] and 36 or 39,2,motif[3],motif[6])
        if motif[4] then
            disk(42,52,10,ink)
            disk(42,52,9,sky[3])
            disk(42,52,8,sky[5])
            stamp(motif[4],42,51,1,motif[5])
        end
        glint(12,23,2,sky[1])
        glint(48,21,1,sky[1])
        glint(11,53,1,sky[1])
        rect(9,66,42,1,sky[3])
        for i=1,c.rarity do
            local x=30+(i-(c.rarity+1)/2)*8
            gem(x,66,4,ink)
            gem(x,66,3,trim)
            dot(x-1,65,"ffffff")
        end
        rect(7,1,19,1,"fffce2")
    end
    return data
end

function Art.image(id)
    if not cache[id] then
        local pixels=Art.pixels(id)
        local image=love.graphics.newImage(pixels)
        pixels:release()
        image:setFilter("nearest","nearest")
        cache[id]=image
    end
    return cache[id]
end
return Art
