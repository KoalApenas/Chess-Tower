local port, bind, events, stop = ...
local server
local ok, err = pcall(function()
    require("love.filesystem")
    local timer = require("love.timer")
    server = require("src.server").new(port, bind)
    events:push(server.port)
    while not stop:pop() do
        server:step()
        timer.sleep(0.005)
    end
end)
if server then server:close() end
if not ok then
    local reason = tostring(err):gsub("^.-:%d+: ", "", 1)
    events:push(reason)
end
