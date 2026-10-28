-- The addon run under LuaJIT with a stand-in Ashita (no game, no hdui DLL): load, frames with and without a target,
-- a job change and its ability list, the settings window open, an action packet, commands, unload. Catches mistakes
-- that only show at run time. Run: luajit test_addon.lua (from tests\).
package.path = '../addon/xirange/?.lua;' .. package.path
local tmp = os.getenv('TMPDIR') or '/tmp'
local install = tmp .. '/xr_test_ashita'
os.execute(('rm -rf %s && mkdir -p %s'):format(install, install))
local real_open = io.open
io.open = function (p, m) return real_open((p:gsub('\\', '/')), m) end   -- (Windows paths, run on Linux)

local fails, n = 0, 0
local function check(c, msg) n = n + 1; if not c then fails = fails + 1; io.write('FAIL  ', msg, '\n') end end

-- the parts of Ashita the addon uses
bit = require('bit')
function T(t) return t or {} end
string.fmt = string.format
function string.args(s) local t = {} for w in s:gmatch('%S+') do t[#t + 1] = w end return t end
local events = {}
addon = { path = '../addon/xirange' }
local now_ms = 1000
ashita = {
    events = { register = function (ev, name, fn) events[ev] = fn end },
    fs = { exists = function () return false end, create_directory = function (d) os.execute('mkdir -p "' .. (d:gsub('\\', '/')) .. '"') return true end },
    time = { clock = function () return { ms = now_ms } end },
}
package.loaded.common = true
local said = {}
package.loaded.chat = { header = function () return { append = function (_, m) return m end } end, message = function (m) return m end, error = function (m) return m end }
local real_print = print
print = function (m) said[#said + 1] = tostring(m) end
local saved = 0
package.loaded.settings = { load = function (d) return d end, save = function () saved = saved + 1 end, register = function () end }
local font_obj
package.loaded.fonts = { new = function (t) font_obj = { visible = true, text = '', color = 0, position_x = t.position_x, position_y = t.position_y,
    destroy = function () font_obj.destroyed = true end }; return font_obj end }
-- hdui: a stand-in for its DLL's call (drawn from the next frame on, as the real one)
local hd_text, hd_loaded, hd_cleared = nil, true, 0
package.loaded.xr_hdui = { names = { 'xihdui-0.13.0.dll' },
    draw = function (text, argb, dx, dy, size, side, now) local was = hd_text; hd_text = text; return hd_loaded and was == text and text ~= '' end,
    clear = function () hd_cleared = hd_cleared + 1 end }
local imgui_calls = 0
ImGuiWindowFlags_NoTitleBar, ImGuiWindowFlags_AlwaysAutoResize, ImGuiWindowFlags_NoFocusOnAppearing, ImGuiWindowFlags_NoNav = 1, 2, 4, 8
ImGuiCond_FirstUseEver = 4
package.loaded.imgui = setmetatable({}, { __index = function (_, k)
    return function (...)
        imgui_calls = imgui_calls + 1
        if k == 'Begin' or k == 'BeginTabBar' or k == 'BeginTabItem' then return true end
        if k == 'GetFontSize' then return 13 end
        return false
    end
end })

-- the game: you (index 1, size 0.6), a target (index 300), a pet (index 1800)
local game = { job = 17, sub = 13, level = 99, target = 0, pet = 0, dist = { [300] = 25.0, [1800] = 9.0 }, size = { [1] = 0.6, [300] = 1.0, [1800] = 1.7 },
               z = { [1] = 0, [300] = -9 }, has = { [0x200] = true, [0x220] = true }, sub_active = 0 }
local entity = {
    GetModelSize = function (_, i) return game.size[i] or 0 end,
    GetPetTargetIndex = function () return game.pet end,
    GetDistance = function (_, i) return game.dist[i] or 0 end,
    GetName = function () return 'Olden Treant' end,
    GetServerId = function (_, i) return i == 300 and 0x01000300 or 0 end,
    GetLocalPositionZ = function (_, i) return game.z[i] or 0 end,
}
function GetEntity(i) return (i == 1 or i == game.target or i == game.pet or i == 300) and {} or nil end
local abilities = {
    [0x200] = { Id = 0x200, Name = { 'Provoke' }, Targets = 0x20, Range = 9 },
    [0x210] = { Id = 0x210, Name = { 'Berserk' }, Targets = 1, Range = 0 },          -- (self only: left out)
    [0x220] = { Id = 0x220, Name = { 'Quick Draw' }, Targets = 0x20, Range = 8 },
}
AshitaCore = {
    GetInstallPath = function () return install .. '\\' end,
    GetMemoryManager = function () return {
        GetParty = function () return { GetMemberTargetIndex = function () return 1 end, GetMemberServerId = function () return 0x0100ABCD end } end,
        GetPlayer = function () return { GetMainJob = function () return game.job end, GetSubJob = function () return game.sub end,
            GetMainJobLevel = function () return game.level end, HasAbility = function (_, id) return game.has[id] == true end,
            HasPetCommand = function () return false end } end,
        GetEntity = function () return entity end,
        GetTarget = function () return { GetIsSubTargetActive = function () return game.sub_active end,
            GetTargetIndex = function (_, k) return k == 0 and game.target or 0 end } end,
        GetInventory = function () return { GetEquippedItem = function () return nil end } end,
    } end,
    GetResourceManager = function () return {
        GetAbilityById = function (_, id) return abilities[id] end,
        GetAbilityRange = function (_, id) return id == 0x200 and 16.0 or 18.0 end,
        GetItemById = function () return nil end,
    } end,
}

dofile('../addon/xirange/xirange.lua')
check(addon.version ~= nil and addon.name == 'xirange', 'loads: name and version')
events.load()
local function frame(dt) now_ms = now_ms + (dt or 16); events.d3d_present() end

-- no target: nothing drawn
frame()
check(hd_text == '' and font_obj.visible == false, 'no target: no text, no font')

-- a target 5 yalms off (COR: gun mode): its distance in the Target window, coloured, the font hidden
game.target = 300; game.dist[300] = 25.0
frame(); frame()
check(hd_text == '5.00', 'target: "5.00" given to hdui (got ' .. tostring(hd_text) .. ')')
check(font_obj.visible == false, 'drawn by hdui: the font hidden')
-- 5.00 less both sizes (1.6) is 3.40: gun True Shot
frame()
local hd_color = nil
package.loaded.xr_hdui.draw = function (text, argb) local was = hd_text; hd_text = text; hd_color = argb; return hd_loaded and was == text end
frame()
check(hd_color == 0xFF5AA0FF, 'COR at 3.40 past the sizes: True Shot blue')

-- hdui not drawing (window hidden): the font shows it after a moment, not at once
hd_loaded = false
frame()
check(font_obj.visible == false, 'hdui stopped: not the font at once')
frame(400)
check(font_obj.visible == true and font_obj.text == '5.00', 'hdui stopped for a moment: the font shows it')
hd_loaded = true

-- the job's abilities, read 2 s after the job is known
frame(2100)
events.command({ command = '/xr status', blocked = false })
local all = table.concat(said, '\n')
check(all:find('2 abilities') ~= nil, 'ability list: Provoke and Quick Draw, not Berserk (self)')
check(all:find('Olden Treant: 5.0000') ~= nil, 'status: the target and its distance')

-- a ranged hit of yours: logged with its message and distance
local function pack(fields)
    local bytes = {}
    for i = 1, 64 do bytes[i] = 0 end
    for _, f in ipairs(fields) do
        for i = 0, f[2] - 1 do
            if math.floor(f[3] / 2 ^ i) % 2 == 1 then local p = f[1] + i; local b = math.floor(p / 8) + 1; bytes[b] = bytes[b] + 2 ^ (p % 8) end
        end
    end
    local s = {}
    for i = 1, 64 do s[i] = string.char(bytes[i]) end
    return table.concat(s)
end
local act = 150 + 32 + 4
events.packet_in({ id = 0x28, data = pack({ { 40, 32, 0x0100ABCD }, { 72, 10, 1 }, { 82, 4, 2 }, { 150, 32, 0x01000300 }, { act + 44, 10, 577 } }) })
local f = real_open(install .. '/config/addons/xirange/calib.csv', 'r')
local logged = f and f:read('*a') or ''
if f then f:close() end
check(logged:find('^gun,0,577,5%.0000,0%.6000,1%.0000') ~= nil, 'ranged hit logged: kind, message, distance, sizes (got ' .. logged .. ')')
said = {}
events.command({ command = '/xr learn', blocked = false })
check(table.concat(said, '\n'):find('true: 1 hits, 3%.40 to 3%.40') ~= nil, '/xr learn: the hit read back, less both sizes')

-- commands
local e = { command = '/xr mode magic', blocked = false }
events.command(e)
check(e.blocked, '/xr mode: blocked from the game')
frame()
check(hd_color == 0xFF50E050, 'magic mode, 5 yalms: green')
events.command({ command = '/xr decimals 12', blocked = false }); frame(); frame()
check(#hd_text == 14, '/xr decimals 12: 12 digits (got ' .. hd_text .. ')')
events.command({ command = '/xr height', blocked = false })
events.command({ command = '/xr abilities', blocked = false })
events.command({ command = '/xr pet', blocked = false })
game.pet = 1800
local before = imgui_calls
frame()
check(imgui_calls > before, 'panel: drawn with height, abilities and a pet')

-- the settings window
events.command({ command = '/xr', blocked = false })
before = imgui_calls
frame()
check(imgui_calls > before + 40, 'settings window: drawn (its tabs and settings)')

-- a target let go, still there: noted for /xr status
game.target = 0
frame()
said = {}
events.command({ command = '/xr status', blocked = false })
check(table.concat(said, '\n'):find('let go at %(largest first%): 5%.00') ~= nil, 'a target let go: its distance noted')

events.unload()
check(font_obj.destroyed and hd_cleared > 0, 'unload: the font destroyed, hdui\'s text cleared')

print = real_print
print(fails == 0 and ('test_addon.lua: %d checks passed'):format(n) or ('test_addon.lua: %d of %d FAILED'):format(fails, n))
os.exit(fails == 0 and 0 or 1)
