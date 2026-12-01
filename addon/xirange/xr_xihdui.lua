--[[
* xirange - xihdui, when loaded: whether it is drawing your target's distance in the game's Target window (its own
* setting; it reads the distance from xirange's shared block), so xirange's overlay steps aside. xihdui is another
* addon, so its DLL is found among the game's loaded modules (xihdui-<version>.dll on Ashita,
* xihdui-<version>-windower.dll on Windower; a running game keeps older copies loaded, switched off, once they have
* installed: xihdui names each build anew. One that never installed, with no HD files yet, is freed at its unload).
* The same on both loaders: plain Lua 5.1. The modules come from a system layer the loader gives with hd.use(sys):
* sys.modules() (the loaded modules, { { name, h } }), sys.count() (how many), sys.proc(h, name) (that module's export
* as a Lua function, nil if it has none; the function gives nil once its DLL is gone). Ashita's is xr_xihdui_ffi.lua;
* Windower's is in xr_host_windower.lua (xirange's own DLL there).
--]]

local hd = { row = nil, on = nil, copies = {}, names = {}, count = nil, next_scan = 0, next_count = 0, sys = nil };

function hd.use(sys) hd.sys = sys; end

-- a DLL's version from its name (xihdui-0.14.2.dll: { 0, 14, 2 }), nil if it is not xihdui's
function hd.version(name)
    local s = name:lower();
    local v = s:match('^xihdui%-([%d%.]+)%.dll$') or s:match('^xihdui%-([%d%.]+)%-windower%.dll$');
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

-- the loaded xihdui DLLs, looked for again every minute, and at once when there are more modules (xihdui loads a new
-- copy when reloaded). A copy that can say
-- whether it is at work (0.14.14 and later) is asked that, every one of them: the one at work is not always the newest (an
-- older version put back, the newer copy still loaded, switched off). Of those that cannot say, the newest: an older one's
-- frame count stopped where it was (it could say "just now" for good).
-- how many modules the game has loaded, nil if it cannot be said (no system layer, or Windows says no)
local function modules() return hd.sys ~= nil and hd.sys.count() or nil; end

-- an export as the system layer gives it, nil (its DLL gone: unloaded, or reloaded at another address) also asking
-- for a fresh look at the next question
local function kept(f)
    if (f == nil) then return nil; end
    return function ()
        local v = f();
        if (v == nil) then hd.next_scan = 0; end
        return v;
    end
end

local function scan()
    hd.row, hd.on, hd.copies, hd.names = nil, nil, {}, {};
    local list = hd.sys ~= nil and hd.sys.modules() or nil;
    hd.count = list ~= nil and #list or nil;
    if (list == nil) then return; end
    local best = nil;
    for _, m in ipairs(list) do
        local v = hd.version(m.name);
        if (v ~= nil) then
            hd.names[#hd.names + 1] = m.name:lower();
            local r = kept(hd.sys.proc(m.h, 'xh_targetrow'));
            local o = kept(hd.sys.proc(m.h, 'xh_distance_on'));   -- (xihdui 0.14.14 and later)
            if (o ~= nil) then hd.copies[#hd.copies + 1] = { row = r, on = o }; end
            if (best == nil or hd.newer(v, best)) then best, hd.row, hd.on = v, r, o; end
        end
    end
end

--[[ The answer (f: true if it shows the distance). A "no" may come from a copy just switched off by a
* reload, the new one loaded beside it, or from no xihdui yet: while the answer is no, the modules are counted (once
* a second) and, if there are more, looked through again at once rather than on the next scan. Counting them is a
* few hundred microseconds (measured in the game), looking through them more: neither is done each frame. --]]
local function ask(now, f)
    if (now >= hd.next_scan) then scan(); hd.next_scan = now + 60; end
    local yes = f();
    if (not yes and now >= hd.next_count) then
        hd.next_count = now + 1;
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
    local n = row ~= nil and row() or nil;   -- (nil: its DLL gone)
    return n ~= nil and n <= 3;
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
