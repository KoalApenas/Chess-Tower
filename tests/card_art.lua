-- Validate the actual 60x80 rasterizer without requiring a graphics window.
local Cards=require("src.cards")
local Art=require("src.card_art")
local collections={
    {"art_gambits_common",1,20,"gambit"},
    {"art_jokers_common",1,19,"joker"},
    {"art_uncommon",2,20},
    {"art_rare",3,10},
    {"art_legendary",4,10},
    {"art_tokens",1,4,"token"},
}

return function()
    local masks,subjects,seen={}, {}, {}
    for _,group in ipairs(collections) do
        local n=0
        for id,motif in pairs(require("src."..group[1])) do
            local card=assert(Cards[id],id)
            assert(card.rarity==group[2] and (not group[4] or card.kind==group[4]),id)
            local mask=motif[2]
            assert(type(mask)=="table" and #mask>=11 and #mask<=17,id)
            local w=#mask[1]
            assert(w>=11 and w<=17,id)
            for j,line in ipairs(mask) do
                assert(#line==w and not line:find("[^.#+*=@%%-]"),id.." invalid row "..j)
            end
            local key=table.concat(mask,"/")
            assert(not subjects[key] and not masks[id],"Duplicate subject "..id)
            subjects[key],masks[id]=id,true
            n=n+1
        end
        assert(n==group[3],group[1])
    end
    local count,illustrated,codes,levels=0,0,{},{}
    for _,group in ipairs({"gambits","jokers","packs","tokens"}) do
        for _,id in ipairs(Cards[group]) do
            local pixels=Art.pixels(id)
            local w,h=pixels:getDimensions()
            assert(w==60 and h==(group=="tokens" and 60 or 80),id)
            assert(select(4,pixels:getPixel(0,0))==0 and select(4,pixels:getPixel(30,35))==1,id)
            local key=pixels:getString()
            assert(not seen[key],"Duplicate face "..id.." and "..tostring(seen[key]))
            seen[key]=id
            local card=Cards[id]
            if card.kind=="token" then
                assert(card.level==1 or card.level==2,id)
                assert(id==card.base..(card.level==1 and "" or "2"),id)
                levels[card.level]=(levels[card.level] or 0)+1
                if card.level==2 then
                    local basic=Art.pixels(card.base)
                    for y=15,42 do
                        for x=16,43 do
                            local r,g,b=basic:getPixel(x,y)
                            local rr,gg,bb=pixels:getPixel(x,y)
                            assert(r==rr and g==gg and b==bb,"Changed emblem "..id)
                        end
                    end
                    basic:release()
                end
            end
            if card.shortCode then
                local prefix=card.kind=="joker" and "C" or "G"
                assert(card.rarity==4 and card.shortCode:match("^"..prefix.."[1-5]$"),id)
                assert(not codes[card.shortCode],"Duplicate code "..card.shortCode)
                codes[card.shortCode]=id
                assert(require("src.art_legendary")[id],id)
            end
            if id:match("^[CG]%d%d$") or card.shortCode then
                assert(masks[id],id.." missing a hand-drawn subject")
                illustrated=illustrated+1
            end
            pixels:release()
            count=count+1
        end
    end
    assert(levels[1]==8 and levels[2]==8)
    assert(illustrated==79 and count==154 and not Cards.C06)
    print("OK  132 cartas ilustradas, 8 tokens com 8 evoluções e 6 pacotes")
end
