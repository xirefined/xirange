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

local hd = { row = nil, on = nil, copies = {}, names = {}, count = nil, next_scan = 0, next_count = 0 };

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

-- the loaded xihdui DLLs, looked for again every few seconds (xihdui loads a new copy when reloaded). A copy that can say
-- whether it is at work (0.14.14 and later) is asked that, every one of them: the one at work is not always the newest (an
-- older version put back, the newer copy still loaded, switched off). Of those that cannot say, the newest: an older one's
-- frame count stopped where it was (it could say "just now" for good).
local MODS, NEED = ffi.new('void*[1024]'), ffi.new('unsigned long[1]');

-- how many modules the game has loaded (the list in MODS), nil if Windows says no
local function modules()
    if (ffi.C.K32EnumProcessModules(ffi.C.GetCurrentProcess(), MODS, ffi.sizeof(MODS), NEED) == 0) then return nil; end
    return math.min(tonumber(NEED[0]) / ffi.sizeof('void*'), 1024);
end

local function scan()
    hd.row, hd.on, hd.copies, hd.names = nil, nil, {}, {};
    hd.count = modules();
    if (hd.count == nil) then return; end
    local proc, name, best = ffi.C.GetCurrentProcess(), ffi.new('char[260]'), nil;
    for i = 0, hd.count - 1 do
        local n = ffi.C.K32GetModuleBaseNameA(proc, MODS[i], name, 260);
        local v = n > 0 and hd.version(ffi.string(name, n)) or nil;
        if (v ~= nil) then
            hd.names[#hd.names + 1] = ffi.string(name, n):lower();
            local r = ffi.C.GetProcAddress(MODS[i], 'hdui_targetrow');
            r = r ~= nil and ffi.cast('xr_targetrow_t', r) or nil;
            local o = ffi.C.GetProcAddress(MODS[i], 'hdui_distance_on');   -- (xihdui 0.14.14 and later)
            o = o ~= nil and ffi.cast('xr_distance_on_t', o) or nil;
            if (o ~= nil) then hd.copies[#hd.copies + 1] = { row = r, on = o }; end
            if (best == nil or hd.newer(v, best)) then best, hd.row, hd.on = v, r, o; end
        end
    end
end

--[[ The answer (f: true if it shows the distance). A "no" may come from a copy just switched off by a
* reload, the new one loaded beside it: while the answer is no, the modules are counted (4 times a second) and, if
* there are more, looked through again at once rather than on the next scan. --]]
local function ask(now, f)
    if (now >= hd.next_scan) then scan(); hd.next_scan = now + (#hd.names > 0 and 10 or 3); end
    local yes = f();
    if (not yes and now >= hd.next_count) then
        hd.next_count = now + 0.25;
        if (modules() ~= hd.count) then scan(); yes = f(); end
    end
    return yes;
end

-- the copy at work (it shows the distance), nil if none says so
local function working()
    for _, c in ipairs(hd.copies) do if (c.on() == 1) then return c; end end
    return nil;
end
local function on() return working() ~= nil; end
local function drawn()
    local c = working();
    local row = c ~= nil and c.row or hd.row;
    return row ~= nil and row() <= 3;
end

-- true if xihdui (the copy at work, or else its newest) drew the distance in the Target window in one of the last few frames
function hd.showing(now)
    return ask(now, drawn);
end

-- true while xihdui (any copy of it) shows the distance at all: loaded, on, its Target window row or its Network
-- window's Distance on. A window that shows it may be off screen (no Target window up, the Network window faded):
-- xirange still draws none of its own. nil when xihdui cannot say (before 0.14.14): then only hd.showing tells.
function hd.controls(now)
    hd.showing(now);
    if (hd.on == nil) then return nil; end
    return ask(now, on);
end

return hd;
