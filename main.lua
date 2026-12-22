local function headless(args)
    if args[1] == "--server" then
        return require("src.server").run(tonumber(args[2]) or 32145, args[3] or "127.0.0.1")
    end
    for i = 2, #args do
        local name = assert(args[i]:match("^[%w_]+$"))
        print("Testando " .. name)
        require("tests." .. name)()
    end
end

function love.load(args)
    if args[1]=="--smoke" and love.filesystem.getInfo("tests/smoke.lua") then
        function love.errorhandler(err)
            print(debug.traceback(tostring(err),2))
            if love.quit then pcall(love.quit) end
            return function() return 1 end
        end
    end
    if args[1] == "--test" or args[1] == "--server" then
        local ok, err = xpcall(function() headless(args) end, debug.traceback)
        if not ok then print(err) end
        love.event.quit(ok and 0 or 1)
        return
    end
    require("src.app").start(args)
end
