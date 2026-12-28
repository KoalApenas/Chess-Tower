-- A board view for private headless sessions, assembled with the game's pixel art.
-- Call only on committed positions. Card planners also explore hypothetical moves.
local Observer={}
local enabled=os.getenv("CT_FRAMES")=="1"
local tiles,index
local function init()
    local source=assert(love.filesystem.read("src/art.lua"))
    local art=assert(source:match("^(.-)local symbols ="))
    local shapes,render,light,dark=assert(loadstring(art.."\nreturn pieces,pieceData,light,dark","@lab/sprites"))()
    local pieces={}
    for name,rows in pairs(shapes) do
        pieces[name]=render(rows,light)
        pieces[name:lower()]=render(rows,dark)
    end
    tiles={}
    for i,col in ipairs({{.89,.77,.65},{.45,.34,.52},{.93,.65,.20}}) do
        tiles[i]={}
        local bg=love.image.newImageData(24,24)
        bg:mapPixel(function() return col[1],col[2],col[3],1 end)
        tiles[i]["."]=bg
        for piece,data in pairs(pieces) do
            local tile=bg:clone()
            for y=0,23 do for x=0,23 do
                local r,g,b,a=data:getPixel(x,y)
                if a>0 then tile:setPixel(x,y,r,g,b,1) end
            end end
            tiles[i][piece]=tile
        end
    end
    index=assert(io.open("captures/frames.tsv","w"))
    index:write("frame\tfen\twhite\tblack\tmove\n")
end
function Observer.save(r,name)
    if not enabled then return end
    if not tiles then init() end
    local image=love.image.newImageData(192,192)
    local move=r.moves[#r.moves] or ""
    for y=1,8 do for x=1,8 do
        local square=string.char(96+x)..y
        local piece=r.board:piece(square) or "."
        local shade=(square==move:sub(3,4)) and 3 or 2-(x+y)%2
        image:paste(tiles[shade][piece],(x-1)*24,(8-y)*24,0,0,24,24)
    end end
    assert(name:match("^[%w_-]+$"))
    local file=assert(io.open("captures/"..name..".png","wb"))
    file:write(image:encode("png"):getString())
    file:close()
    index:write(name,"\t",r.board:fen(),"\t",r.clocks.w,"\t",r.clocks.b,"\t",move,"\n")
    index:flush()
end
return Observer
