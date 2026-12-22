local Host = {}
Host.__index = Host

function Host.new(port, bind)
    local self = setmetatable({
        state = "starting", port = port == nil and 32145 or tonumber(port), bind = bind or "127.0.0.1",
        events = love.thread.newChannel(), stop = love.thread.newChannel(),
        thread = love.thread.newThread("src/net_host_thread.lua"),
    }, Host)
    if not self.port then
        self.state, self.error = "error", "Porta inválida."
        return self
    end
    self.thread:start(self.port, self.bind, self.events, self.stop)
    return self
end

function Host:update()
    if self.state == "closed" then return end
    local event = self.events:pop()
    if type(event) == "number" then
        self.port, self.state = event, "ready"
    elseif event then
        self.state, self.error = "error", event
    end
end

function Host:close()
    if self.state == "closed" then return end
    self.stop:push(true)
    if self.thread:isRunning() then self.thread:wait() end
    self.state = "closed"
end

return Host
