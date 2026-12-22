function love.conf(t)
    t.identity = "ChessTower"
    t.version = "11.5"
    t.window.title = "Chess Tower"
    t.window.width = 1280
    t.window.height = 720
    t.window.minwidth = 880
    t.window.minheight = 495
    t.window.resizable = true
    t.window.highdpi = true
    t.window.usedpiscale = false
    t.modules.physics = false
    t.modules.video = false
    for _, option in ipairs(arg or {}) do
        if option == "--server" or option == "--test" then
            t.window = false
            t.modules.graphics = false
            t.modules.audio = false
            t.modules.window = false
            t.modules.keyboard = false
            t.modules.mouse = false
            t.modules.touch = false
            t.modules.joystick = false
            t.modules.sound = false
        end
    end
end
