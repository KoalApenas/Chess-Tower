-- Same referee, clocks, policies and alternating colors as the original
-- duel. Both players choose entire loadouts. No purchases or carry-over.
return function()
    for _,letter in ipairs({"A","B"}) do
        local policy=require("tests.team"..letter)
        local choices=require("tests.escolhas"..letter)
        assert(#choices==12)
        function policy.shop(r,n,log)
            for _,group in ipairs({"gambits","jokers","tokens"}) do
                for i=#r[group],1,-1 do assert(r:remove(group,i)) end
            end
            r.pocket,r.permanent,r.cash,r.stamps=0,{},4,0
        end
        function policy.setup(r,n,log)
            for id in choices[n]:gmatch("%w+") do assert(r:add(id),id) end
            log("FIXED",n,choices[n])
        end
    end
    require("tests.duel")()
end
