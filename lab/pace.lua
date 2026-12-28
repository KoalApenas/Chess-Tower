-- A single deadline per timeline absorbs search, I/O and scheduler jitter.
local Pace = {factor=100}
Pace.__index=Pace
function Pace.new()
    return setmetatable({start=love.timer.getTime(),elapsed=0},Pace)
end
function Pace:advance(seconds)
    assert(seconds>=0 and seconds<math.huge)
    self.elapsed=self.elapsed+seconds
    local left=self.start+self.elapsed/self.factor-love.timer.getTime()
    if left>0 then love.timer.sleep(left) end
    return self.elapsed
end
function Pace:report()
    local real=love.timer.getTime()-self.start
    local rate=self.elapsed/math.max(real,.000001)
    print(("CLOCK %.2fs / %.3fs = %.2fx"):format(self.elapsed,real,rate))
    return rate
end
return Pace
