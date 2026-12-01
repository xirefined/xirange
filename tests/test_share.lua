-- xr_xihdui.lua (with Ashita's system layer, xr_xihdui_ffi.lua) and xr_share.lua under LuaJIT, Windows stood in for (a module list, a block of memory): only xihdui's
-- newest copy is asked; a block found mid-write (seq odd) is made whole again. Run: luajit test_share.lua (from tests\).
package.path = '../addon/xirange/?.lua;' .. package.path
local real = require 'ffi'
local fails, n = 0, 0
local function check(c, msg) n = n + 1; if not c then fails = fails + 1; print('FAIL  ' .. msg) end end
local function stand_in(C) package.loaded.ffi = setmetatable({ C = C }, { __index = real }) end

-- xihdui's versions, from its DLLs' names, compared number by number
local mods = { { 'ashita.dll' }, { 'xihdui-0.12.39.dll', 0 }, { 'xihdui-0.14.9.dll', 0 }, { 'XIHDUI-0.14.10.DLL', 500 } }
local cbs = {}
-- a module unloaded (gone: no longer listed, its exports freed) or another mapped where it was (other); the module
-- references taken and let go, and any call made into a freed copy
local held, freed, called_gone = 0, 0, false
local function export(i, k)
    return function () if mods[i].gone or mods[i].other then called_gone = true end return mods[i][k] end
end
stand_in({
    GetCurrentProcess = function () return nil end,
    K32EnumProcessModules = function (_, m, _, need)
        local k = 0
        for i = 1, #mods do if not mods[i].gone then m[k] = real.cast('void*', i); k = k + 1 end end
        need[0] = k * real.sizeof('void*')
        return 1
    end,
    K32GetModuleBaseNameA = function (_, m, name) local s = mods[tonumber(real.cast('intptr_t', m))][1]; real.copy(name, s); return #s end,
    GetProcAddress = function (m, fn)
        local i, f = tonumber(real.cast('intptr_t', m)), real.string(fn)
        if f == 'xh_targetrow' and mods[i][2] ~= nil then
            cbs[i] = cbs[i] or real.cast('xr_export_t', export(i, 2))
            return real.cast('void*', cbs[i])
        end
        if f == 'xh_distance_on' and mods[i][3] ~= nil then
            cbs[-i] = cbs[-i] or real.cast('xr_export_t', export(i, 3))
            return real.cast('void*', cbs[-i])
        end
        return nil
    end,
    -- the module an address is in, a reference taken: none for a freed copy's; ashita.dll's where another now is
    GetModuleHandleExA = function (flags, addr, out)
        out[0] = nil
        if flags ~= 4 then return 0 end
        for k, cb in pairs(cbs) do
            if real.cast('void*', cb) == real.cast('void*', addr) then
                local i = math.abs(k)
                if mods[i].gone then return 0 end
                out[0] = real.cast('void*', mods[i].other and 1 or i); held = held + 1
                return 1
            end
        end
        return 0
    end,
    FreeLibrary = function () freed = freed + 1; return 1 end,
})
local hd = require 'xr_xihdui'
hd.use(require 'xr_xihdui_ffi')
local v = hd.version('xihdui-0.14.2.dll')
check(v ~= nil and #v == 3 and v[1] == 0 and v[2] == 14 and v[3] == 2, 'version: xihdui-0.14.2.dll is 0.14.2')
check(hd.version('XIHDUI-0.12.39.DLL') ~= nil and hd.version('XIHDUI-0.12.39.DLL')[3] == 39, 'version: any case')
local w = hd.version('xihdui-0.17.2-windower.dll')
check(w ~= nil and w[2] == 17 and w[3] == 2, 'version: on Windower, xihdui-0.17.2-windower.dll is 0.17.2')
check(hd.version('xihdui.dll') == nil and hd.version('ximap-0.3.0.dll') == nil, 'version: not xihdui\'s, nil')
check(hd.newer({ 0, 14, 10 }, { 0, 14, 9 }), 'newer: 0.14.10 over 0.14.9 (numbers, not text)')
check(hd.newer({ 0, 13, 0 }, { 0, 12, 39 }), 'newer: 0.13.0 over 0.12.39')
check(not hd.newer({ 0, 14 }, { 0, 14, 0 }) and not hd.newer({ 0, 14, 0 }, { 0, 14 }), 'newer: 0.14 and 0.14.0 the same')
-- the older copies' frame counts frozen at 0 ("just now"), the newest's not drawing: not shown
check(hd.showing(0) == false and #hd.names == 3, 'showing: only the newest copy asked, the old ones\' frozen counts not (got ' .. #hd.names .. ' names)')
mods[4][2] = 2
check(hd.showing(1) == true, 'showing: the newest copy drew it 2 frames ago')
-- xihdui reloaded: the copy asked switched off (it says off, its frame count frozen at "just drawn"), a newer one
-- loaded beside it that shows it: asked at once, not on the next scan (10 s on)
mods[4][3], hd.next_scan = 1, 0
check(hd.controls(2) == true, 'controls: the newest copy says it shows the distance')
mods[4][3], mods[5] = 0, { 'xihdui-0.14.11.dll', 1, 1 }
check(hd.controls(2.1) == true and #hd.names == 4, 'controls: a reload\'s new copy asked at once (got ' .. #hd.names .. ' names)')
mods[5][3] = 0
check(hd.controls(2.2) == false and hd.controls(2.3) == false, 'controls: xihdui\'s setting off, the same copy, off')
-- an older version put back, the newer copy still loaded, switched off: the one at work is the older
mods[6] = { 'xihdui-0.16.97.dll', 0, 0 }
mods[4][2], mods[4][3], hd.next_scan = 1, 1, 0
check(hd.controls(3) == true and hd.showing(3) == true, 'controls: an older copy at work beside a newer one switched off')
mods[4][2] = 500
check(hd.controls(3.1) == true and hd.showing(3.1) == false, 'showing: the copy at work asked, not the newer one\'s frozen count')
check(held > 0 and held == freed, 'each call: its module held, then let go (got ' .. held .. ' held, ' .. freed .. ' let go)')
-- the copy at work unloaded before it ever installed (its DLL not pinned, so freed): never called into, looked for
-- again at once, the others still asked
mods[4].gone = true
check(hd.controls(3.2) == false and not called_gone, 'unloaded: no call into the freed DLL, not "controls"')
check(#hd.names == 4 and held == freed, 'unloaded: looked for again (got ' .. #hd.names .. ' names), every module let go')
-- another module mapped where a copy was: not called, let go
mods[6][3], mods[6].other = 1, true
check(hd.controls(3.3) == false and not called_gone and held == freed, 'another module at its address: not called, let go')
mods[6].other = nil
check(hd.controls(3.4) == true, 'the copy there again: asked')

-- the shared block, found odd (a write cut short, the block kept by its readers): even again, then written whole
local mem, unmapped = real.new('uint8_t[4096]'), nil
local u = real.cast('uint32_t*', mem)
u[2] = 7
stand_in({
    GetCurrentProcessId = function () return 1234 end,
    CreateFileMappingA = function () return real.cast('void*', 1) end,
    MapViewOfFile = function () return mem end,
    UnmapViewOfFile = function (p) unmapped = pcall(function () real.new('const void*[1]')[0] = p end); return 1 end,   -- (as a C call takes it)
    CloseHandle = function () return 1 end,
})
local share = require 'xr_share'
u[13] = 1800                                       -- (an older ximap's request, at 52: cleared when opened)
check(share.write({ index = 300, dist = 5, argb = 0xFF5AA0FF, text = '5.00' }, 1), 'block: written')
check(u[13] == 0, 'block: the reserved bytes (once ximap\'s tracked entity) cleared')
check(u[0] == share.MAGIC and u[1] == share.VERSION and u[24] == 100 and real.sizeof('xirange_block_t') == 100 and u[2] == 10, 'block: opened odd (7), made even, then written (got ' .. u[2] .. ')')
check(u[2] == 10 and u[3] == 1 and u[4] == 300 and real.string(mem + 28) == '5.00' and u[23] == 1, 'block: seq even, frame, target, text, flags')
share.close()
check(u[4] == 0 and u[2] % 2 == 0, 'block: closed with no target, seq even')
check(unmapped == true, 'block: unmapped with a pointer Windows takes')
package.loaded.ffi = real

print(fails == 0 and ('test_share.lua: %d checks passed'):format(n) or ('test_share.lua: %d of %d FAILED'):format(fails, n))
os.exit(fails == 0 and 0 or 1)
