return function()
    local r=require("src.run").new("offline")
    assert(r:begin("w"))
    local clock=require("pace").new()
    for _=1,10 do clock:advance(10) assert(not r:tick(10)) end
    assert(r.clocks.w==500 and r.clocks.b==600)
    assert(r:play("e2e4"))
    require("observer").save(r,"e4")
    clock:advance(50)
    assert(not r:tick(50) and r.clocks.b==550)
    local speed=clock:report()
    assert(math.abs(speed-100)<3,"Check CPU contention")
end
