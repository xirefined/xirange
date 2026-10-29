--[[
* xirange - xihdui, when loaded: whether it is drawing your target's distance in the game's Target window (its own
* setting; it reads the distance from xirange's shared block), so xirange's overlay steps aside. xihdui is another
* addon, so its DLL is found among the game's loaded modules (xihdui-<version>.dll, or hdui-<version>.dll before
* 0.13.0; a running game keeps older copies loaded, switched off, and never frees them: xihdui names each build anew).
--]]

local ffi = require 'ffi';

ffi.cdef[[
    typedef unsigned (*xr_targetrow_t)(void);
    typedef int (*xr_distance_on_t)(void);
    int __stdcall K32EnumProcessModules(void *process, void **modules, unsigned long cb, unsigned long *needed);
    unsigned long __stdcall K32GetModuleBaseNameA(void *process, void *module, char *name, unsigned long size);
    void * __stdcall GetCurrentProcess(void);
    void * __stdcall GetProcAddress(void *module, const char *name);
]]

local hd = { row = nil, on = nil, names = {}, next_scan = 0 };

-- a DLL's version from its name (xihdui-0.14.2.dll: { 0, 14, 2 }), nil if it is not xihdui's
function hd.version(name)
    local s = name:lower();
    local v = s:match('^xihdui%-([%d%.]+)%.dll$') or s:match('^hdui%-([%d%.]+)%.dll$');
    if (v == nil) then return nil; end
    local t = {};
    for n in v:gmatch('%d+') do t[#t + 1] = tonumber(n); end
    return t;
end

-- true if version a is newer than b, number by number (a missing number is 0)
function hd.newer(a, b)
    for i = 1, math.max(#a, #b) do
        local x, y = a[i] or 0, b[i] or 0;
        if (x ~= y) then return x > y; end
    end
    return false;
end

-- the loaded xihdui DLLs, looked for again every few seconds (xihdui loads a new copy when reloaded). Only the
-- newest is asked: an older copy is switched off, its frame count stopped where it was (it could say "just now"
-- for good).
local function scan()
    hd.row, hd.on, hd.names = nil, nil, {};
    local proc, mods, need = ffi.C.GetCurrentProcess(), ffi.new('void*[1024]'), ffi.new('unsigned long[1]');
    if (ffi.C.K32EnumProcessModules(proc, mods, ffi.sizeof(mods), need) == 0) then return; end
    local name, best = ffi.new('char[260]'), nil;
    for i = 0, math.min(tonumber(need[0]) / ffi.sizeof('void*'), 1024) - 1 do
        local n = ffi.C.K32GetModuleBaseNameA(proc, mods[i], name, 260);
        local v = n > 0 and hd.version(ffi.string(name, n)) or nil;
        if (v ~= nil) then
            hd.names[#hd.names + 1] = ffi.string(name, n):lower();
            if (best == nil or hd.newer(v, best)) then
                best = v;
                local r = ffi.C.GetProcAddress(mods[i], 'hdui_targetrow');
                hd.row = r ~= nil and ffi.cast('xr_targetrow_t', r) or nil;
                local o = ffi.C.GetProcAddress(mods[i], 'hdui_distance_on');   -- (xihdui 0.14.14 and later)
                hd.on = o ~= nil and ffi.cast('xr_distance_on_t', o) or nil;
            end
        end
    end
end

-- true if xihdui (its newest copy) drew the distance in the Target window in one of the last few frames
function hd.showing(now)
    if (now >= hd.next_scan) then scan(); hd.next_scan = now + (#hd.names > 0 and 10 or 3); end
    return hd.row ~= nil and hd.row() <= 3;
end

-- true while xihdui (its newest copy) shows the distance at all: loaded, on, its Target window row or its Network
-- window's Distance on. A window that shows it may be off screen (no Target window up, the Network window faded):
-- xirange still draws none of its own. nil when xihdui cannot say (before 0.14.14): then only hd.showing tells.
function hd.controls(now)
    hd.showing(now);
    if (hd.on == nil) then return nil; end
    return hd.on() == 1;
end

return hd;
