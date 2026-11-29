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
]]

local sys = {};
local MODS, NEED, NAME = ffi.new('void*[1024]'), ffi.new('unsigned long[1]'), ffi.new('char[260]');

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

-- a module's export taking nothing and giving back a number (xihdui's xh_targetrow, xh_distance_on), nil if none
function sys.proc(h, name)
    local p = ffi.C.GetProcAddress(h, name);
    if (p == nil) then return nil; end
    local f = ffi.cast('xr_export_t', p);
    return function () return tonumber(f()); end
end

return sys;
