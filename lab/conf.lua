-- The live game's configuration is never loaded. Offline simulation is the default.
function love.conf(t)
    local session = os.getenv("CT_SESSION") or "standalone"
    t.identity, t.version = "ChessTower_lab_"..session, "11.5"
    t.modules.audio, t.modules.sound = false, false
    t.modules.physics, t.modules.video, t.modules.joystick = false, false, false
    local visual = os.getenv("CT_VISUAL")=="1"
    if visual then
        -- Refuse to initialize a window outside the launcher's non-interactive desktop.
        local ok, private = pcall(function()
            local ffi=require("ffi")
            ffi.cdef[[
                unsigned long __stdcall GetCurrentThreadId(void);
                void* __stdcall GetThreadDesktop(unsigned long id);
                int __stdcall GetUserObjectInformationA(void *obj,int index,void* buf,unsigned long n,unsigned long* needed);
            ]]
            local u=ffi.load("user32")
            local buf, len=ffi.new("char[256]"), ffi.new("unsigned long[1]")
            local desk=u.GetThreadDesktop(ffi.C.GetCurrentThreadId())
            assert(u.GetUserObjectInformationA(desk,2,buf,256,len)~=0)
            return ffi.string(buf):match("^ChessTowerLab_%x+$")
        end)
        visual=ok and private
    end
    if not visual then
        t.window=false
        for _,k in ipairs({"window","graphics","mouse","keyboard","touch"}) do t.modules[k]=false end
        return
    end
    t.window.title = "Chess Tower Lab"
    t.window.width, t.window.height=1280,720
    t.window.minwidth, t.window.minheight=880,495
    t.window.highdpi,t.window.usedpiscale=true,false
    t.window.resizable,t.window.vsync=true,0
end
