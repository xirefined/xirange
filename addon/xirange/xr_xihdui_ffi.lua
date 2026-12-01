--[[
* xirange - the system layer xr_xihdui.lua asks on Ashita (LuaJIT's ffi): the game's loaded modules, their names and
* their exports. Windower's is in xr_host_windower.lua.
--]]

local ffi = require 'ffi';

ffi.cdef[[
    typedef unsigned (*xr_export_t)(void);
    int __stdcall K32EnumProcessModules(void *process, void **modules, unsigned long cb, unsigned long *needed);
    unsigned long __stdcall K32GetModuleBaseNameA(void *process, void *module, char *name, unsigned long size);
    void * __stdcall GetCurrentProcess(void);
    void * __stdcall GetProcAddress(void *module, const char *name);
    int __stdcall GetModuleHandleExA(unsigned long flags, const char *name, void **module);
    int __stdcall FreeLibrary(void *module);
]]

local sys = {};
local MODS, NEED, NAME = ffi.new('void*[1024]'), ffi.new('unsigned long[1]'), ffi.new('char[260]');
local HELD = ffi.new('void*[1]');
local FROM_ADDRESS = 4;   -- (GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS)

-- how many modules the game has loaded (the list in MODS), nil if Windows says no
function sys.count()
    if (ffi.C.K32EnumProcessModules(ffi.C.GetCurrentProcess(), MODS, ffi.sizeof(MODS), NEED) == 0) then return nil; end
    return math.min(tonumber(NEED[0]) / ffi.sizeof('void*'), 1024);
end

-- the loaded modules: { { name, h } } (a module whose name cannot be read is left out), nil if Windows says no
function sys.modules()
    local n = sys.count();
    if (n == nil) then return nil; end
    local proc, list = ffi.C.GetCurrentProcess(), {};
    for i = 0, n - 1 do
        local k = ffi.C.K32GetModuleBaseNameA(proc, MODS[i], NAME, 260);
        if (k > 0) then list[#list + 1] = { name = ffi.string(NAME, k), h = MODS[i] }; end
    end
    return list;
end

--[[ a module's export taking nothing and giving back a number (xihdui's xh_targetrow, xh_distance_on), nil if none.
* Its module is held for each call, and only while it is still the module that gives that export: xirange takes no
* lasting reference on xihdui's DLL, and an xihdui that never installed (no HD files yet) never pins it, so unloading
* or reloading xihdui can free it under the kept address. A call there would crash the game, past any pcall. Gone (or
* another module mapped there now): the function gives nil, and xirange looks for xihdui again. --]]
function sys.proc(h, name)
    local p = ffi.C.GetProcAddress(h, name);
    if (p == nil) then return nil; end
    local f = ffi.cast('xr_export_t', p);
    return function ()
        HELD[0] = nil;
        if (ffi.C.GetModuleHandleExA(FROM_ADDRESS, ffi.cast('const char *', p), HELD) == 0 or HELD[0] == nil) then return nil; end
        local m = HELD[0];
        if (ffi.C.GetProcAddress(m, name) ~= p) then ffi.C.FreeLibrary(m); return nil; end
        local r = tonumber(f());
        ffi.C.FreeLibrary(m);
        return r;
    end
end

return sys;
