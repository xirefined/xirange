--[[
* xirange - xihdui, when loaded: whether it is drawing your target's distance in the game's Target window (its own
* setting; it reads the distance from xirange's shared block), so xirange's overlay steps aside. xihdui is another
* addon, so its DLL is found among the game's loaded modules (xihdui-<version>.dll, or hdui-<version>.dll before
* 0.13.0; a running game keeps older copies loaded, switched off, and never frees them: xihdui names each build anew).
--]]

local ffi = require 'ffi';

ffi.cdef[[
    typedef unsigned (*xr_targettext_t)(const char *text, unsigned argb, float dx, float dy, float size);
    typedef unsigned (*xr_targetrow_t)(void);
    int __stdcall K32EnumProcessModules(void *process, void **modules, unsigned long cb, unsigned long *needed);
    unsigned long __stdcall K32GetModuleBaseNameA(void *process, void *module, char *name, unsigned long size);
    void * __stdcall GetCurrentProcess(void);
    void * __stdcall GetProcAddress(void *module, const char *name);
]]

local hd = { rows = {}, names = {}, next_scan = 0 };
local cleared = {};                               -- (copies whose old title-row text was cleared)

-- the loaded xihdui DLLs, looked for again every few seconds (xihdui loads a new copy when reloaded)
local function scan()
    hd.rows, hd.names = {}, {};
    local proc, mods, need = ffi.C.GetCurrentProcess(), ffi.new('void*[1024]'), ffi.new('unsigned long[1]');
    if (ffi.C.K32EnumProcessModules(proc, mods, ffi.sizeof(mods), need) == 0) then return; end
    local name = ffi.new('char[260]');
    for i = 0, math.min(tonumber(need[0]) / ffi.sizeof('void*'), 1024) - 1 do
        local n = ffi.C.K32GetModuleBaseNameA(proc, mods[i], name, 260);
        local s = n > 0 and ffi.string(name, n):lower() or '';
        if (s:match('^xihdui%-[%d%.]+%.dll$') or s:match('^hdui%-[%d%.]+%.dll$')) then
            hd.names[#hd.names + 1] = s;
            -- (xirange before 0.2.0 drew right of the window's title through hdui_targettext: cleared once, retired)
            local t = ffi.C.GetProcAddress(mods[i], 'hdui_targettext');
            if (t ~= nil and not cleared[s]) then ffi.cast('xr_targettext_t', t)('', 0, 0, 0, 1); cleared[s] = true; end
            local r = ffi.C.GetProcAddress(mods[i], 'hdui_targetrow');
            if (r ~= nil) then hd.rows[#hd.rows + 1] = ffi.cast('xr_targetrow_t', r); end
        end
    end
end

-- true if xihdui drew the distance in the Target window in one of the last few frames
function hd.showing(now)
    if (now >= hd.next_scan) then scan(); hd.next_scan = now + (#hd.names > 0 and 10 or 3); end
    for _, f in ipairs(hd.rows) do
        if (f() <= 3) then return true; end
    end
    return false;
end

return hd;
