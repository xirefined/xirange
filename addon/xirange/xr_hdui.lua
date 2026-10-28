--[[
* xirange - the distance drawn by xihdui, in the game's Target window (0.12.38 or later: its hdui_targettext).
* xihdui is another addon, so its DLL is found among the game's loaded modules (xihdui-<version>.dll, hdui-<version>.dll
* before 0.13.0, when it was called hdui; a running game keeps
* older copies loaded, switched off): the text is given to every copy that has the call, and only the one in use draws.
* (Holding on to a copy's call is safe because the game never frees a DLL xihdui loaded: it names each build anew.)
--]]

local ffi = require 'ffi';

ffi.cdef[[
    typedef unsigned (*xr_targettext_t)(const char *text, unsigned argb, float dx, float dy, float size);
    typedef void (*xr_targetside_t)(int side);
    int __stdcall K32EnumProcessModules(void *process, void **modules, unsigned long cb, unsigned long *needed);
    unsigned long __stdcall K32GetModuleBaseNameA(void *process, void *module, char *name, unsigned long size);
    void * __stdcall GetCurrentProcess(void);
    void * __stdcall GetProcAddress(void *module, const char *name);
]]

local hd = { calls = {}, sides = {}, names = {}, next_scan = 0 };

-- the loaded xihdui DLLs with the call, looked for again every few seconds (it loads a new copy when reloaded)
local function scan()
    hd.calls, hd.sides, hd.names = {}, {}, {};
    local proc, mods, need = ffi.C.GetCurrentProcess(), ffi.new('void*[1024]'), ffi.new('unsigned long[1]');
    if (ffi.C.K32EnumProcessModules(proc, mods, ffi.sizeof(mods), need) == 0) then return; end
    local name = ffi.new('char[260]');
    for i = 0, math.min(tonumber(need[0]) / ffi.sizeof('void*'), 1024) - 1 do
        local n = ffi.C.K32GetModuleBaseNameA(proc, mods[i], name, 260);
        local s = n > 0 and ffi.string(name, n):lower() or '';
        if (s:match('^xihdui%-[%d%.]+%.dll$') or s:match('^hdui%-[%d%.]+%.dll$')) then
            local f = ffi.C.GetProcAddress(mods[i], 'hdui_targettext');
            if (f ~= nil) then hd.calls[#hd.calls + 1] = ffi.cast('xr_targettext_t', f); hd.names[#hd.names + 1] = s; end
            local g = ffi.C.GetProcAddress(mods[i], 'hdui_targetside');   -- (0.12.39 and later)
            if (g ~= nil) then hd.sides[#hd.sides + 1] = ffi.cast('xr_targetside_t', g); end
        end
    end
end

-- the text for the Target window (or '' for none), on a side of the title (0 right, 1 left, 2 right but left while
-- the game draws an icon there); returns true if xihdui drew it in one of the last few frames
function hd.draw(text, argb, dx, dy, size, side, now)
    if (now >= hd.next_scan) then scan(); hd.next_scan = now + (#hd.calls > 0 and 10 or 3); end
    for _, f in ipairs(hd.sides) do f(side); end
    local drawn = false;
    for _, f in ipairs(hd.calls) do
        if (f(text, argb, dx, dy, size) <= 3) then drawn = true; end
    end
    return drawn;
end

-- clear it in every copy (on unload, or with the window off)
function hd.clear() for _, f in ipairs(hd.calls) do f('', 0, 0, 0, 1); end end

return hd;
