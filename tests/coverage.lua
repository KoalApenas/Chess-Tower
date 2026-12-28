-- Each suite returns IDs only after validating the observed effect. Owning
-- a card or drawing it in a shop is not enough to satisfy this check.
return function()
    local Cards=require("src.cards")
    local covered={}
    for _,suite in ipairs({"effects","shop","passives","movements","gambits",
                            "legend_actions","legend_moves","legend_economy"}) do
        for id,hit in pairs(require("tests."..suite)()) do
            if hit then covered[id]=true end
        end
    end
    assert(not Cards.C06)
    for _,group in ipairs({"jokers","gambits"}) do
        local ids={}
        local totals={0,0,0}
        for _,id in ipairs(Cards[group]) do
            assert(covered[id],"Efeito sem teste: "..id)
            if id:match("^[GC]%d%d$") then
                assert(covered[id],"Efeito sem teste: "..id)
                local i=Cards[id].rarity
                totals[i]=totals[i]+1
                ids[#ids+1]=id
            end
        end
        assert(totals[1]==(group=="jokers" and 19 or 20) and totals[2]==10 and totals[3]==5)
        print("OK",#ids,group,table.concat(ids," "))
    end
    assert(#Cards.gambits==67 and #Cards.jokers==65)
    print("OK  132/132 cartas, incluindo as dez lendárias, loja e combate")
end
