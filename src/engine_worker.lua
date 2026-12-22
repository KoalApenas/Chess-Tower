-- O processo e os pipes ficam nesta thread, inclusive durante a abertura do executável.
local commands, output, root, override = ...
local ffi = require("ffi")
if ffi.os ~= "Windows" then
    output:push({error = "O conector do Stockfish requer Windows."})
    return
end

ffi.cdef[[
typedef void *HANDLE;
typedef unsigned long DWORD;
typedef struct { DWORD size; void *descriptor; int inherit; } SECURITY_ATTRIBUTES;
typedef struct {
    DWORD cb;
    wchar_t *reserved, *desktop, *title;
    DWORD x, y, width, height, xChars, yChars, fill, flags;
    unsigned short show, cbReserved;
    void *reserved2;
    HANDLE input, output, err;
} STARTUPINFOW;
typedef struct { HANDLE process, thread; DWORD pid, tid; } PROCESS_INFORMATION;
int __stdcall MultiByteToWideChar(unsigned, DWORD, const char*, int, wchar_t*, int);
DWORD __stdcall GetLastError(void);
DWORD __stdcall GetFileAttributesW(const wchar_t*);
int __stdcall CreatePipe(HANDLE*, HANDLE*, SECURITY_ATTRIBUTES*, DWORD);
int __stdcall SetHandleInformation(HANDLE, DWORD, DWORD);
int __stdcall CreateProcessW(const wchar_t*, wchar_t*, void*, void*, int, DWORD,
                             void*, const wchar_t*, STARTUPINFOW*, PROCESS_INFORMATION*);
int __stdcall PeekNamedPipe(HANDLE, void*, DWORD, DWORD*, DWORD*, DWORD*);
int __stdcall ReadFile(HANDLE, void*, DWORD, DWORD*, void*);
int __stdcall WriteFile(HANDLE, const void*, DWORD, DWORD*, void*);
DWORD __stdcall WaitForSingleObject(HANDLE, DWORD);
int __stdcall TerminateProcess(HANDLE, unsigned);
int __stdcall CloseHandle(HANDLE);
]]
local win = ffi.C
local function check(ok, operation)
    if ok == 0 then error(("Stockfish / %s (Windows %d)"):format(operation, win.GetLastError()), 0) end
end

local function wide(s)
    local buffer = ffi.new("wchar_t[?]", #s + 1)
    check(win.MultiByteToWideChar(65001, 0, s, -1, buffer, #s + 1), "UTF-8")
    return buffer
end

local function executable()
    local candidates = override and {override} or {
        root .. "/tools/stockfish/stockfish.exe",
        root .. "/stockfish.exe",
    }
    for _, path in ipairs(candidates) do
        local name = path:gsub("/", "\\")
        if win.GetFileAttributesW(wide(name)) ~= 0xffffffff then return name end
    end
    error("Stockfish ausente. Verifique tools/stockfish/stockfish.exe ou STOCKFISH_PATH.", 0)
end

local stdin, stdout = ffi.new("HANDLE[2]"), ffi.new("HANDLE[2]")
local child = ffi.new("PROCESS_INFORMATION")
local count = ffi.new("DWORD[1]")
local function send(s)
    check(win.WriteFile(stdin[1], s, #s, count, nil), "escrita")
    if count[0] ~= #s then error("Envio incompleto ao Stockfish.", 0) end
end

local function run()
    local path = executable()
    local attr = ffi.new("SECURITY_ATTRIBUTES")
    attr.size, attr.inherit = ffi.sizeof(attr), 1
    check(win.CreatePipe(stdin, stdin + 1, attr, 8192), "stdin")
    check(win.CreatePipe(stdout, stdout + 1, attr, 65536), "stdout")
    -- Só as duas pontas do filho podem ser herdadas.
    check(win.SetHandleInformation(stdin[1], 1, 0), "herança de stdin")
    check(win.SetHandleInformation(stdout[0], 1, 0), "herança de stdout")
    local si = ffi.new("STARTUPINFOW")
    si.cb, si.flags = ffi.sizeof(si), 0x100 -- STARTF_USESTDHANDLES
    si.input, si.output, si.err = stdin[0], stdout[1], stdout[1]
    check(win.CreateProcessW(wide(path), wide('"' .. path .. '"'), nil, nil, 1,
        0x08000000, nil, nil, si, child), "CreateProcessW") -- CREATE_NO_WINDOW
    win.CloseHandle(stdin[0])
    win.CloseHandle(stdout[1])
    stdin[0], stdout[1] = nil, nil
    win.CloseHandle(child.thread)

    local buffer = ffi.new("char[16384]")
    send("uci\n")
    while true do
        local cmd = commands:demand(0.005)
        if cmd == "quit" then
            send("quit\n")
            return
        end
        if cmd then send(cmd .. "\n") end
        check(win.PeekNamedPipe(stdout[0], nil, 0, nil, count, nil), "pipe")
        if count[0] > 0 then
            check(win.ReadFile(stdout[0], buffer, math.min(count[0], ffi.sizeof(buffer)), count, nil), "leitura")
            output:push(ffi.string(buffer, count[0]))
        end
    end
end

local ok, err = pcall(run)
if not ok then output:push({error = tostring(err)}) end
for _, pipe in ipairs({stdin, stdout}) do
    for i = 0, 1 do
        if pipe[i] ~= nil then win.CloseHandle(pipe[i]) end
    end
end
if child.process ~= nil then
    if win.WaitForSingleObject(child.process, 250) == 258 then win.TerminateProcess(child.process, 1) end
    win.CloseHandle(child.process)
end
