local log=assert(io.open("console.log","w"))
function print(...)
    local row={}
    for i=1,select("#",...) do row[i]=tostring((select(i,...))) end
    log:write(table.concat(row,"\t"),"\n")
    log:flush()
end
function love.errorhandler(err)
    print("ERROR",debug.traceback(tostring(err),2))
    return function() return 1 end
end
function love.load(args)
    assert(not love.audio and not love.sound,"Audio modules loaded")
    assert(os.getenv("CT_SESSION") and love.filesystem.getIdentity()=="ChessTower_lab_"..os.getenv("CT_SESSION"))
    print("LAB",love.filesystem.getIdentity(),"audio=off","sound=off","window="..tostring(love.window~=nil))
    if args[1]=="--smoke" then
        assert(love.window and love.graphics and os.getenv("CT_VISUAL")=="1","Private desktop not confirmed")
        love.audio={setVolume=function() end}
        love.mouse.setCursor=function() end
        local mode=love.window.setMode
        love.window.setMode=function(w,h,flags)
            flags=flags or {}
            flags.fullscreen,flags.vsync=false,0
            return mode(w,h,flags)
        end
        local quit=love.event.quit
        love.event.quit=function(code)
            if (code or 0)==0 then print("LAB OK") end
            return quit(code or 0)
        end
        require("src.app").start(args)
    else
        assert(args[1]=="--test" and not love.window and not love.graphics and not love.mouse and not love.keyboard)
        for name in assert(os.getenv("CT_SUITE")):gmatch("%S+") do
            print("Suite",name)
            require("tests."..assert(name:match("^[%w_]+$")))()
        end
        print("LAB OK")
        love.event.quit()
    end
end
