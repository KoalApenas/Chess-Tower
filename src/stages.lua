local Stages = {
    names = {"Rapid", "Blitz", "Bullet"},
    seconds = {600, 300, 120},
    ratings = {
        {100, 300, 500},
        {500, 750, 1000},
        {1000, 1400, 1800},
        {1800, 2200, 2800},
    },
}

function Stages.valid(ante, game)
    return Stages.ratings[ante] ~= nil and Stages.ratings[ante][game] ~= nil
end

return Stages
