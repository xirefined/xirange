-- The addon run under LuaJIT with a stand-in Ashita (no game, no xihdui, no shared memory): load, frames with and
-- without a target, what it shares, its overlay (the game's letters when your game's files are there, else the
-- system font), a job change and its ability list, the settings window, an action packet,
-- commands, unload. Catches mistakes that only show at run time. Run: luajit test_addon.lua (from tests\).
package.path = '../addon/xirange/?.lua;' .. package.path
local tmp = os.getenv('TMPDIR') or '/tmp'
local install = tmp .. '/xr_test_ashita'
os.execute(('rm -rf %s && mkdir -p %s'):format(install, install))
local real_open = io.open
io.open = function (p, m) return real_open((p:gsub('\\', '/')), m) end   -- (Windows paths, run on Linux)
-- your game's folder, if this PC has it (WSL's view of it): the game's letters are read from it
local GAME = require('localenv').GAME   -- (local.env: this PC's game folder)
local f0 = real_open(GAME .. 'ROM/119/51.DAT', 'rb')
local have_game = f0 ~= nil
if f0 then f0:close() end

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
local ymdb_h = { 2160, 0 }   -- (the window's height and the menus': 0, as if unknown at first: the scaling library's 3.8 kept)
ashita = {
    events = { register = function (ev, name, fn) events[ev] = fn end },
    fs = { exists = function () return false end, create_directory = function (d) os.execute('mkdir -p "' .. (d:gsub('\\', '/')) .. '"') return true end },
    time = { clock = function () return { ms = now_ms } end },
    -- (the game's YMDB manager, as Ashita's scaling library finds it: its window's height at +0x12, its menus' at +0x16)
    memory = {
        find = function (_, _, pat) return pat == 'A1????????85C05E74????80' and 0x1000 or 0 end,
        read_uint32 = function (a) return ({ [0x1000] = 0x2000, [0x2000] = 0x3000 })[a] or 0 end,
        read_uint16 = function (a) return ({ [0x3012] = ymdb_h[1], [0x3016] = ymdb_h[2] })[a] or 0 end,
    },
}
package.loaded.common = true
local said = {}
package.loaded.chat = { header = function () return { append = function (_, m) return m end } end, message = function (m) return m end, error = function (m) return m end }
local real_print = print
print = function (m) said[#said + 1] = tostring(m) end
local saved = 0
local on_settings, loaded_s
package.loaded.settings = { load = function (d) loaded_s = d return d end, save = function () saved = saved + 1 end, register = function (_, _, fn) on_settings = fn end }
package.loaded.scaling = { scaled = { w = 3.8, h = 3.8 }, window = { w = 3840, h = 2160 } }
local font_obj
-- (whether the drawing thread is running: Ashita's d3d_present; fonts and primitives made off it are counted)
local drawing, made_off = false, 0
package.loaded.fonts = { new = function (t) if not drawing then made_off = made_off + 1 end font_obj = { visible = true, text = '', color = 0,
    get_text_size = function (self) return #self.text * 10, 20 end, destroy = function () font_obj.destroyed = true end }; return font_obj end }
local prims = {}
package.loaded.primitives = { new = function (t) if not drawing then made_off = made_off + 1 end local p = { visible = false, texture = t.texture, destroy = function (self) self.destroyed = true end }; prims[#prims + 1] = p; return p end }
local function prims_shown() local k = 0 for _, p in ipairs(prims) do if p.visible and not p.destroyed and p.texture then k = k + 1 end end return k end
local function bg_prim() for _, p in ipairs(prims) do if not p.texture then return p end end end
-- xihdui: whether it is showing the distance in the Target window (its own setting)
local xihdui_showing, xihdui_controls = true, nil   -- (controls: nil, an xihdui before 0.14.14, that cannot say)
package.loaded.xr_xihdui = { names = { 'xihdui-0.14.0.dll' }, showing = function () return xihdui_showing end,
                           controls = function () return xihdui_controls end, use = function () end }
-- the shared block: what was last written
local shared, share_closed = nil, false
package.loaded.xr_share = { write = function (t, flags) shared = { t = t, flags = flags } return true end,
    close = function () share_closed = true end }
local imgui_calls, texts, notes = 0, {}, {}
-- (where each window was put: the last SetNextWindowPos before its Begin; what a call gives back, where a test says)
local win_at, next_pos, imgui_ret = {}, nil, {}
ImGuiWindowFlags_NoTitleBar, ImGuiWindowFlags_AlwaysAutoResize, ImGuiWindowFlags_NoFocusOnAppearing, ImGuiWindowFlags_NoNav = 1, 2, 4, 8
ImGuiWindowFlags_NoResize, ImGuiWindowFlags_NoScrollbar, ImGuiWindowFlags_NoSavedSettings = 16, 32, 64
ImGuiCond_FirstUseEver, ImGuiCond_Always, ImGuiStyleVar_WindowMinSize = 4, 1, 5
local style_pushed = 0
package.loaded.imgui = setmetatable({}, { __index = function (_, k)
    return function (...)
        imgui_calls = imgui_calls + 1
        if k == 'TextColored' then local a = { ... }; texts[a[2]] = a[1] end
        if k == 'TextDisabled' then notes[#notes + 1] = (...) end
        if k == 'SetNextWindowPos' then next_pos = (...) end
        if k == 'Begin' then win_at[(...)] = next_pos; next_pos = nil end
        if imgui_ret[k] ~= nil then return imgui_ret[k]() end
        if k == 'Begin' or k == 'BeginTabBar' or k == 'BeginTabItem' then return true end
        if k == 'GetFontSize' then return 13 end
        if k == 'PushStyleVar' then style_pushed = style_pushed + 1 elseif k == 'PopStyleVar' then style_pushed = style_pushed - 1 end
        return false
    end
end })

-- the game: you (index 1, size 0.6), a target (index 300), a pet (index 1800)
local game = { flags = {}, claim = {}, job = 17, sub = 13, level = 99, target = 0, pet = 0, dist = { [300] = 25.0, [1800] = 9.0 }, size = { [1] = 0.6, [300] = 1.0, [1800] = 1.7 },
               z = { [1] = 0, [300] = -9 }, has = { [0x200] = true, [0x220] = true }, sub_active = 0, hpp = { [300] = 100 }, zone = 102, sid = {} }
local entity = {
    GetModelHitboxSize = function (_, i) return game.size[i] or 0 end,
    GetPetTargetIndex = function () return game.pet end,
    GetDistance = function (_, i) return game.dist[i] or 0 end,
    GetName = function () return 'Olden Treant' end,
    GetClaimStatus = function (_, i) return game.claim[i] or 0 end,
    GetSpawnFlags = function (_, i) return game.flags[i] or 0x10 end,
    GetServerId = function (_, i) return game.sid[i] or (i == 300 and 0x01000300 or 0) end,
    GetHPPercent = function (_, i) return game.hpp[i] or 0 end,
    GetLocalPositionZ = function (_, i) return game.z[i] or 0 end,
}
function GetEntity(i) return (i == 1 or i == game.target or i == game.pet or i == 300 or i == 400 or i == 1800) and {} or nil end
local abilities = {
    [0x200] = { Id = 0x200, Name = { 'Provoke' }, Targets = 0x20, Range = 9 },
    [0x210] = { Id = 0x210, Name = { 'Berserk' }, Targets = 1, Range = 0 },          -- (self only: left out)
    [0x220] = { Id = 0x220, Name = { 'Quick Draw' }, Targets = 0x20, Range = 8 },
}
AshitaCore = {
    GetInstallPath = function () return install .. '\\' end,
    GetMemoryManager = function () return {
        GetParty = function () return { GetMemberTargetIndex = function () return 1 end, GetMemberServerId = function () return 0x0100ABCD end, GetMemberIsActive = function () return 1 end,
            GetMemberZone = function () return game.zone end } end,
        GetPlayer = function () return { GetMainJob = function () return game.job end, GetSubJob = function () return game.sub end,
            GetMainJobLevel = function () return game.level end, HasAbility = function (_, id) return game.has[id] == true end,
            HasPetCommand = function () return false end } end,
        GetEntity = function () return entity end,
        GetTarget = function () return { GetIsSubTargetActive = function () return game.sub_active end,
            GetTargetIndex = function (_, k) if game.slots then return game.slots[k] or 0 end return k == 0 and game.target or 0 end } end,
        GetInventory = function () return { GetEquippedItem = function () return nil end } end,
    } end,
    GetResourceManager = function () return {
        GetAbilityById = function (_, id) return abilities[id] end,
        GetAbilityRange = function (_, id) return id == 0x200 and 16.0 or 18.0 end,
        GetItemById = function () return nil end,
        GetFilePath = function (_, id) return id == 0 and (GAME:gsub('/', '\\') .. 'ROM\\0\\0.DAT') or '' end,
    } end,
}

dofile('../addon/xirange/xirange.lua')
check(addon.version ~= nil and addon.name == 'xirange', 'loads: name and version')
-- (the clock read as it loads: /xr status says when this build loaded, not the time it is asked)
local real_date = os.date
os.date = function (f, ...) if f == '%H:%M' then return '10:41' end return real_date(f, ...) end
events.load()
os.date = real_date
local function frame(dt) now_ms = now_ms + (dt or 16); drawing = true; events.d3d_present(); drawing = false end
-- (Ashita loads an addon on another thread than the one drawing: the objects that draw are made at the first frame)
check(#prims == 0 and font_obj == nil, 'load: no font or primitives made (another thread than the drawing one)')
frame()
check(not have_game or #prims > 0, 'the game\'s letters read from the game\'s files: primitives made at the first frame')
local s = package.loaded.settings
check(have_game or table.concat(said, '\n'):find("Letters: a system font, not the game's.", 1, true) ~= nil, 'no game files: said so, the system font stands in')
-- the load: one line (the build, on, where the settings are), a second only for something wrong
check(said[1] == ('%s on. /xr for settings.'):format(addon.version), 'load: one short line (' .. tostring(said[1]) .. ')')
check(#said == (have_game and 1 or 2), 'load: nothing more unless something is wrong (' .. #said .. ' lines)')
check(addon.author == 'xirefined', 'by xirefined')
check(s ~= nil and on_settings ~= nil, 'settings: a callback registered')
-- (the overlay placed on first load; a new character's settings, at 0, 0, placed as well)
local placed = {}
for k, v in pairs(loaded_s) do placed[k] = v end
placed.ov_x, placed.ov_y = 0, 0
on_settings(placed)
on_settings(loaded_s)
check(placed.ov_x == math.floor(3840 * 0.62) and placed.ov_y == math.floor(2160 * 0.30), 'a character\'s new settings: the overlay placed (got ' .. placed.ov_x .. ', ' .. placed.ov_y .. ')')

-- no target: nothing shared, nothing on screen
frame()
check(shared ~= nil and shared.t.text == '' and shared.t.index == 0, 'no target: shared as none')
check(prims_shown() == 0 and font_obj.visible == false, 'no target: no overlay')

-- a target 5 yalms off (COR: gun mode), xihdui showing it: shared, coloured; no overlay
game.target = 300; game.dist[300] = 25.0
frame(); frame()
check(shared.t.text == '5.00' and shared.t.index == 300 and math.abs(shared.t.dist - 5) < 1e-9, 'target: "5.00" shared')
check(shared.t.argb == 0xFF5AA0FF, 'COR at 3.40 past the sizes: True Shot blue')
check(shared.flags == 1, 'flags: controlled by xihdui')
check(prims_shown() == 0 and font_obj.visible == false, 'xihdui showing it: no overlay')

-- xihdui not showing it (its setting off, or not loaded): the overlay after a moment, not at once
xihdui_showing = false
frame()
check(prims_shown() == 0 and font_obj.visible == false, 'xihdui stopped: not the overlay at once')
frame(400)
if have_game then
    check(prims_shown() == 4 and font_obj.visible == false, 'overlay in the game\'s letters: 4 characters (got ' .. prims_shown() .. ')')
    local right = 0
    for _, p in ipairs(prims) do if p.visible and p.texture then right = math.max(right, p.position_x + p.width * p.scale_x) end end
    check(math.abs(right - 2380.8) < 12, 'overlay: its right end where set (got ' .. right .. ')')
else
    check(font_obj.visible == true and font_obj.text == '5.00', 'overlay in the system font')
end
-- the interface scale changed while running (3.8 to 3): followed within a second, not at the next load
local ovm = require('xr_overlay')
local function biggest() local k = 0; for _, p in ipairs(prims) do if p.visible and p.texture then k = math.max(k, p.scale_x) end end return k end
local k0 = biggest()
check(math.abs(ovm.ui - 3.8) < 1e-6, 'interface scale: the scaling library\'s at first (the game\'s read giving none)')
ymdb_h[2] = 720
frame(1100)
check(math.abs(ovm.ui - 3) < 1e-6, 'interface scale: read again within a second (got ' .. ovm.ui .. ')')
check(not have_game or math.abs(biggest() / k0 - 3 / 3.8) < 1e-6, 'interface scale: the letters redrawn at the new size')
ymdb_h[1], ymdb_h[2] = 1900, 500
frame(1100)
check(math.abs(ovm.ui - 3.8) < 1e-6 and (not have_game or math.abs(biggest() - k0) < 1e-6), 'interface scale: and back')

-- xihdui says it shows the distance (0.14.14+), its window not on screen (nothing drawn): none of xirange's own, ever
xihdui_controls = true
frame(); frame(1000)
check(prims_shown() == 0 and font_obj.visible == false, 'xihdui shows it, no window up: no overlay, however long')
-- xihdui says it does not (its settings off): the overlay at once
xihdui_controls = false
frame()
check(prims_shown() > 0 or font_obj.visible == true, 'xihdui says it does not show it: the overlay at once')
xihdui_controls = nil

-- not controlled by xihdui: the overlay at once, whatever xihdui does; the system font when chosen
xihdui_showing = true
events.command({ command = '/xr status', blocked = false })
said = {}
frame()
-- (the settings are the table settings.load returned: the defaults table, reached through the window's env)
package.loaded.xr_ui.open[1] = true
local env_s
local real_draw = package.loaded.xr_ui.draw
package.loaded.xr_ui.draw = function (env) env_s = env.s; return real_draw(env) end
local before = imgui_calls
frame()
check(env_s ~= nil and imgui_calls > before + 40, 'settings window: drawn (its tabs and settings)')
check(style_pushed == 0, 'drag handle: its style pushed and popped')
local saves = saved
frame()
check(saved == saves, 'settings window open, nothing changed: not saved each frame')
-- the Where note says what /xr status says: xihdui showing it in no window on screen (its Network window only, or no
-- Target window up) is not "the overlay below does"
local function noted(p) for _, t in ipairs(notes) do if t:find(p, 1, true) then return true end end return false end
xihdui_showing, xihdui_controls = false, true
frame(); notes = {}; frame()
check(noted('Shown: by xihdui.') and not noted('the overlay below does'), 'settings window: xihdui shows it, nothing drawn: not "the overlay below does"')
xihdui_showing, xihdui_controls = true, nil
frame()
env_s.by_xihdui = false
frame()
check((prims_shown() == 4 or font_obj.visible) and shared.flags == 0, 'not controlled by xihdui: the overlay at once, flags 0')
env_s.ov_font = 'system'
frame()
check(font_obj.visible == true and font_obj.text == '5.00' and prims_shown() == 0, 'system font: shown, the game\'s letters hidden')
check(font_obj.position_x == env_s.ov_x - 40, 'system font: its right end where set (its width measured)')
package.loaded.xr_ui.open[1] = false
env_s.by_xihdui, env_s.ov_font = true, 'game'

-- the job's abilities, read 2 s after the job is known
frame(2100)
said = {}
events.command({ command = '/xr status', blocked = false })
check(said[1] == ('%s, loaded at 10:41.'):format(addon.version),
      'status: starts with the build running and when it loaded (' .. tostring(said[1]) .. ')')
-- /xr status: short, for a player (at most 6 lines with the first): the target and its distance, where it shows
check(#said <= 6 and said[2] == 'Target: Olden Treant, 5.00 yalms.' and said[3] == 'Shown: in xihdui\'s Target window.',
      'status: the target, its distance and where it shows, short (' .. table.concat(said, ' | ') .. ')')
local long = 0
for _, l in ipairs(said) do if #l > long then long = #l end end
check(long <= 110, 'status: short lines (longest ' .. long .. ')')
check(not table.concat(said, '\n'):find('indexes', 1, true) and not table.concat(said, '\n'):find('abilit', 1, true),
      'status: no indexes or ability count without all')
-- /xr status all: the rest, as before, after it
said = {}
events.command({ command = '/xr status all', blocked = false })
local all = table.concat(said, '\n')
check(said[2] == 'Target: Olden Treant, 5.00 yalms.', 'status all: the short lines first')
do local long = 0; for _, l in ipairs(said) do if #l > long then long = #l end end
   check(long <= 100, 'status all: no line over 100 characters (longest ' .. long .. ')') end
do local seen, twice = {}, nil; for _, l in ipairs(said) do if seen[l] then twice = l end seen[l] = true end
   check(twice == nil, 'status all: no line twice (' .. tostring(twice) .. ')') end
check(all:find('abilities: 2 on the list', 1, true) ~= nil, 'ability list: Provoke and Quick Draw, not Berserk (self)')
check(all:find('target: Olden Treant, 5.0000', 1, true) ~= nil and all:find('indexes: you 1', 1, true) ~= nil and all:find('mode: gun (auto)', 1, true) ~= nil,
      'status all: the target\'s sizes, the indexes, the mode')
said = {}
events.command({ command = '/xr status x', blocked = false })
check(#said == 1 and said[1]:find('takes all', 1, true), '/xr status x: says what it takes (' .. tostring(said[1]) .. ')')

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
check(shared.t.argb == 0xFF50E050, 'magic mode, 5 yalms: green')
events.command({ command = '/xr decimals 12', blocked = false }); frame()
check(#shared.t.text == 14, '/xr decimals 12: 12 digits (got ' .. shared.t.text .. ')')
events.command({ command = '/xr height on', blocked = false })
events.command({ command = '/xr abilities on', blocked = false })
events.command({ command = '/xr pet on', blocked = false })
game.pet = 1800
before = imgui_calls
frame()
check(imgui_calls > before, 'panel: drawn with height, abilities and a pet')
-- the panel: where the settings say, kept for each character (not left to ImGui's own file); 0, 0: win_at for you
win_at = {}; frame()
local pp = win_at['xirange##xirange_panel']
check(pp ~= nil and pp[1] == 1600 and pp[2] == 650, 'panel: win_at for you at first (got ' .. tostring(pp and pp[1]) .. ', ' .. tostring(pp and pp[2]) .. ')')
events.command({ command = '/xr set panel_x 5', blocked = false })
events.command({ command = '/xr set panel_y 40', blocked = false })
win_at = {}; frame()
pp = win_at['xirange##xirange_panel']
check(loaded_s.panel_x == 5 and pp ~= nil and pp[1] == 5 and pp[2] == 40, 'panel: /xr set panel_x, panel_y on Ashita too: it goes there')
-- dragged: not put back while held; kept and saved once let go
local saves0 = saved
imgui_ret.IsWindowFocused = function () return true end
imgui_ret.IsMouseDown = function () return true end
imgui_ret.GetWindowPos = function () return 300.4, 200.6 end
win_at = {}; frame(); frame()
check(win_at['xirange##xirange_panel'] == nil and loaded_s.panel_x == 300 and loaded_s.panel_y == 201, 'panel: dragged, followed (got ' .. loaded_s.panel_x .. ', ' .. loaded_s.panel_y .. ')')
imgui_ret = {}
frame()
check(saved > saves0, 'panel: let go, saved')
win_at = {}; frame()
pp = win_at['xirange##xirange_panel']
check(pp ~= nil and pp[1] == 300 and pp[2] == 201 and saved == saves0 + 1, 'panel: stays where it was left, saved once')
events.command({ command = '/xr reset panel_x', blocked = false })
events.command({ command = '/xr reset panel_y', blocked = false })

-- every command says what it did, or what it takes
local function reply(cmd) said = {}; events.command({ command = cmd, blocked = false }); return table.concat(said, '\n') end
check(reply('/xr height off'):find('Height: hidden') ~= nil, '/xr height off: confirmed')
check(reply('/xr height x'):find('takes on, off or toggle %(now off%)') ~= nil, '/xr height x: says what it takes, unchanged')
check(reply('/xr pet'):find("Pet's distance: shown") ~= nil, '/xr pet: says the state')
check(reply('/xr pet'):find("Pet's distance: shown") ~= nil, '/xr pet: the state left as it was')
check(reply('/xr pet toggle'):find("Pet's distance: hidden") ~= nil, '/xr pet toggle: switched')
check(reply('/xr decimals 3'):find('Digits after the point: 3%.') ~= nil, '/xr decimals 3: confirmed')
check(reply('/xr decimals -1'):find('Digits after the point: 3%. /xr decimals takes') ~= nil, '/xr decimals -1: refused, current shown')
check(reply('/xr decimals x'):find('takes a whole number') ~= nil, '/xr decimals x: says what it takes')
check(reply('/xr mode'):find('Colours: Magic%. /xr mode takes auto') ~= nil, '/xr mode: the current mode and the choices')
check(reply('/xr auto'):find('Colours: From the job %(now ') ~= nil, '/xr auto: confirmed with the mode in use')
check(reply('/xr mode x'):find('/xr mode takes') ~= nil, '/xr mode x: says what it takes')
events.command({ command = '/xr magic', blocked = false })
events.command({ command = '/xr decimals 12', blocked = false })
events.command({ command = '/xr height on', blocked = false })
events.command({ command = '/xr pet on', blocked = false })
frame()

-- a target let go, still there: noted for /xr status
game.target = 0
frame()
said = {}
events.command({ command = '/xr status all', blocked = false })
check(table.concat(said, '\n'):find('let go at %(largest first%): 5%.00') ~= nil, 'a target let go: its distance noted')
-- not noted: one that died, one whose index went to another entity, one in a zone left behind
local function let_go(change)
    game.target = 300; frame(); change(); game.target = 0; frame()
    game.hpp[300], game.sid[300], game.zone = 100, nil, 102
    said = {}; events.command({ command = '/xr status all', blocked = false })
    return select(2, table.concat(said, '\n'):gsub('5%.00', ''))
end
check(let_go(function () game.hpp[300] = 0 end) == 1, 'a target that died: not noted')
check(let_go(function () game.sid[300] = 0x01000999 end) == 1, 'an index taken by another: not noted')
check(let_go(function () game.zone = 103 end) == 1, 'another zone: not noted')
check(let_go(function () end) == 2, 'the same one, alive, here: noted again')

-- the suite's bug report (xireport): written beside the addon with the status and settings, the target's name left out
game.target = 300; frame()
said = {}
events.command({ command = '/xr report', blocked = false })
local rp = addon.path .. '\\report.txt'
local rf = io.open(rp, 'r') or io.open(addon.path .. '/report.txt', 'r')   -- (WSL's view of the Windows folder)
local rtext = rf and rf:read('*a') or ''
if (rf) then rf:close() end
os.remove(rp); os.remove(addon.path .. '/report.txt')
check(rtext:find('^xirange ') ~= nil and table.concat(said, '\n'):find('issues', 1, true) ~= nil, '/xr report: written, and said where to paste it')
check(rtext:find('target: ', 1, true) ~= nil and rtext:find('Treant', 1, true) == nil and rtext:find('server id', 1, true) == nil
      and rtext:find('setting decimals = ', 1, true) ~= nil, '... the status and settings in it, not the target\'s name or id')
check(rtext:find('Target: 5.00 yalms.', 1, true) ~= nil and rtext:find('indexes: ', 1, true) ~= nil and rtext:find('abilities: ', 1, true) ~= nil,
      '... all of the status: the short lines and the rest')
said = {}; events.command({ command = '/xr status', blocked = false })
check(table.concat(said, '\n'):find('Treant', 1, true) ~= nil, '/xr status still names the target')
game.target = 0; frame()

-- help, and an unknown word: one line of the main commands and where every one is
said = {}; events.command({ command = '/xr help', blocked = false })
check(#said == 1 and said[1]:find('status', 1, true) and said[1]:find("README's Commands", 1, true), '/xr help: one line (' .. tostring(said[1]) .. ')')
said = {}; events.command({ command = '/xr bogus', blocked = false })
check(#said == 1 and said[1]:find('No command bogus.', 1, true) and said[1]:find("README's Commands", 1, true), '/xr bogus: said so, with the help (' .. tostring(said[1]) .. ')')

-- the update check (xiupdate): its command answered, the switch kept; no network in a test (it is off)
said = {}
events.command({ command = '/xr update off', blocked = false })
check(table.concat(said, '\n'):find('Update check off') ~= nil, '/xr update off: answered by xiupdate')
frame()

-- an index outside the game's table (0x900 entities): never asked of Ashita, which would read past it
do
    local asked, pet, target, dist = 0, game.pet, game.target, entity.GetDistance
    entity.GetDistance = function (e, k) if k >= 0x900 then asked = asked + 1 end return dist(e, k) end
    game.pet, game.target = 0xFFFF, 0x10000
    frame()
    check(asked == 0 and shared.t.index == 0, 'a pet or target index past the table: none')
    entity.GetDistance, game.pet, game.target = dist, pet, target
end

-- colours only for what the mode acts on: gun at a monster coloured, at an NPC or a player white; magic at a player
-- coloured; the setting off, every target coloured
do
    local function later() frame(300) end   -- (a target's kind, HP and claim: read 4 times a second)
    events.command({ command = '/xr gun', blocked = false })
    game.target = 300; game.dist[300] = 25.0
    frame()
    check(shared.t.argb == 0xFF5AA0FF, 'gun at a monster: coloured')
    game.flags[300] = 0x02; later()
    check(shared.t.argb == 0xFFFFFFFF, 'gun at an NPC: white')
    game.flags[300] = 0x01; later()
    check(shared.t.argb == 0xFFFFFFFF, 'gun at a player: white')
    events.command({ command = '/xr magic', blocked = false }); later()
    check(shared.t.argb == 0xFF50E050, 'magic at a player: coloured')
    game.flags[300] = 0x02; later()
    check(shared.t.argb == 0xFFFFFFFF, 'magic at an NPC: white')
    loaded_s.by_kind = false; later()
    check(shared.t.argb == 0xFF50E050, 'setting off: an NPC coloured too')
    loaded_s.by_kind = true; game.flags[300] = nil; later()
    check(shared.t.argb == 0xFF50E050, 'magic at a monster: coloured')
    game.claim[300] = 0x01009999; later()
    check(shared.t.argb == 0xFFFFFFFF, "another party's claimed monster: white")
    game.claim[300] = 0x0100ABCD; later()
    check(shared.t.argb == 0xFF50E050, 'claimed by you: coloured')
    game.hpp[300] = 0; later()
    check(shared.t.argb == 0xFFFFFFFF, 'a dead monster: white')
    game.flags[300] = 0x01; later()
    check(shared.t.argb == 0xFF50E050, 'magic at a dead player: coloured (Raise)')
    game.flags[300], game.claim[300], game.hpp[300] = nil, nil, 100
    -- the Abilities list: Provoke (an enemy's) green on a monster in reach, white on an NPC
    events.command({ command = '/xr abilities on', blocked = false })
    texts = {}; later()
    check(texts.Provoke ~= nil and texts.Provoke[2] > 0.8 and texts.Provoke[1] < 0.5, 'Provoke on a monster in reach: green')
    game.flags[300] = 0x02; texts = {}; later()
    check(texts.Provoke ~= nil and texts.Provoke[1] > 0.9 and texts.Provoke[2] > 0.9 and texts.Provoke[3] > 0.9, 'Provoke on an NPC: white')
    game.flags[300] = nil
end

-- choosing a sub-target (a cure on <stpc>, the cursor on a party member 10 yalms off, your target a monster 5 off):
-- the sub-target's distance, as on Windower, whichever of Ashita's two slots holds it (not yet seen in the game)
do
    local was = game.target
    game.dist[400] = 100.0
    game.target, game.sub_active, game.slots = 300, 0, nil; frame()
    game.sub_active = 1
    for _, sl in ipairs({ { [0] = 400, [1] = 300 }, { [0] = 300, [1] = 400 } }) do
        game.slots = sl; frame()
        check(shared.t.index == 400 and math.abs(shared.t.dist - 10) < 1e-9, ('choosing a sub-target: its distance, slots %d and %d (got %d, %s)'):format(sl[0], sl[1], shared.t.index, shared.t.text))
    end
    game.slots = { [0] = 300, [1] = 300 }; frame()
    check(shared.t.index == 300, 'the cursor on the target itself: the target (got ' .. shared.t.index .. ')')
    game.slots = { [0] = 300, [1] = 0 }; frame()
    check(shared.t.index == 300, '... with one slot empty (got ' .. shared.t.index .. ')')
    -- no target before choosing: the one under the cursor
    game.sub_active, game.slots, game.target = 0, nil, 0; frame()
    game.sub_active, game.slots = 1, { [0] = 0, [1] = 400 }; frame()
    check(shared.t.index == 400, 'no target, choosing a sub-target: its distance (got ' .. shared.t.index .. ')')
    game.sub_active, game.slots = 1, { [0] = 0, [1] = 0 }; frame()
    check(shared.t.index == 0, 'choosing, nothing under the cursor: none (got ' .. shared.t.index .. ')')
    game.sub_active, game.slots, game.target = 0, nil, 300; frame()
    check(shared.t.index == 300, 'done choosing: the target again')
    game.target = was; frame()
end

-- what a frame asks of the game: the target, not your job, party and pet (those 4 times a second)
do
    local mm, n = AshitaCore.GetMemoryManager, { party = 0, player = 0, all = 0 }
    AshitaCore.GetMemoryManager = function ()
        local m = mm()
        n.all = n.all + 1
        local gp, gpl = m.GetParty, m.GetPlayer
        m.GetParty = function (...) n.party = n.party + 1; return gp(...) end
        m.GetPlayer = function (...) n.player = n.player + 1; return gpl(...) end
        return m
    end
    local was = game.target
    game.target = 300; frame(300)
    n.party, n.player, n.all = 0, 0, 0
    for _ = 1, 10 do frame(16) end   -- (160 ms: inside one quarter second)
    check(n.player <= 2 and n.party <= 2 and n.all <= 50, ('job and party not read each frame (in 10 frames: player %d, party %d, all %d)'):format(n.player, n.party, n.all))
    AshitaCore.GetMemoryManager = mm
    game.target = was; frame()
end

-- every setting by name, on Ashita too (xr_settings.lua): the window's settings and the commands' are one list
said = {}
events.command({ command = '/xr set font Segoe UI', blocked = false })
check(loaded_s.font.font_family == 'Segoe UI', '/xr set font: a name with a space (got ' .. tostring(loaded_s.font.font_family) .. ')')
events.command({ command = '/xr set font "Segoe UI"', blocked = false })
check(loaded_s.font.font_family == 'Segoe UI', '/xr set font "Segoe UI": the quotes taken off (got ' .. tostring(loaded_s.font.font_family) .. ')')
events.command({ command = '/xr set font ""', blocked = false })
check(loaded_s.font.font_family == 'Segoe UI', '/xr set font "": refused, the name kept')
events.command({ command = '/xr set by_xihdui off', blocked = false })
check(loaded_s.by_xihdui == false, '/xr set by_xihdui off: an Ashita setting')
events.command({ command = '/xr set gun.sq_hi 7.5', blocked = false })
check(loaded_s.bands.gun and loaded_s.bands.gun.sq_hi == 7.5, '/xr set gun.sq_hi: the band kept as the window keeps it')
events.command({ command = '/xr reset gun.sq_hi', blocked = false })
check(loaded_s.bands.gun == nil, '/xr reset gun.sq_hi: back to the defaults, none kept')
said = {}
-- (each setting the window sets is one the list has)
local S = require('xr_settings')
local uf = real_open('../addon/xirange/xr_ui.lua', 'rb'); local uitext = uf:read('*a'); uf:close()
local seen = 0
for key in uitext:gmatch('[^%w_]s%.([%a_]+)%s*=[^=]') do
    seen = seen + 1
    -- (by where it is kept: a setting's name and its place can differ, outline and ov_outline)
    local found = false
    for _, e in ipairs(S.entries('ashita')) do if #e.path == 1 and e.path[1] == key then found = true end end
    check(found, 'the window\'s setting ' .. key .. ' is on the list')
end
for key in uitext:gmatch('s%.font%.([%a_]+)%s*=[^=]') do
    local found = false
    for _, e in ipairs(S.list) do if e.path[1] == 'font' and e.path[2] == key then found = true end end
    check(found, 'the window\'s font setting ' .. key .. ' is on the list')
end
check(seen >= 10, 'the window\'s settings found to compare (' .. seen .. ')')

-- the black box behind the on-screen number (on by default; not when xihdui shows it)
if have_game then
    events.command({ command = '/xr set by_xihdui off', blocked = false }); frame()
    local b = bg_prim()
    check(b ~= nil and b.visible and b.color == math.floor(255 * 0.7 + 0.5) * 0x1000000, 'the box behind the number: shown, black at 0.7 (got ' .. tostring(b and b.color) .. ')')
    check(b.width > 0 and b.height > 0 and b.position_x < loaded_s.ov_x, 'the box: round the number, its right end at ov_x')
    events.command({ command = '/xr set ov_bg off', blocked = false }); frame()
    check(not b.visible, 'ov_bg off: no box')
    events.command({ command = '/xr set ov_bg on', blocked = false })
    events.command({ command = '/xr set by_xihdui on', blocked = false }); frame()
    check(not b.visible, 'xihdui showing it in the Target window: no box')
end

-- an error each frame: /xr status says so in a line, status all says which; the Status tab shows it with its %
-- doubled (ImGui reads its text as a printf format)
do
    local dist = entity.GetDistance
    entity.GetDistance = function () error('50% of nothing', 0) end
    game.target = 300
    package.loaded.xr_ui.open[1] = true; notes = {}; frame()
    local shown = false
    for _, t in ipairs(notes) do if t:find('50%% of nothing', 1, true) then shown = true end end
    check(shown, 'the Status tab: an error\'s % doubled for ImGui')
    said = {}; events.command({ command = '/xr status', blocked = false })
    check(#said <= 6 and table.concat(said, '\n'):find('Number: an error each frame. Type /xr status all for which.', 1, true) and not table.concat(said, '\n'):find('50%', 1, true),
          '/xr status: an error each frame said in a plain line (' .. table.concat(said, ' | ') .. ')')
    said = {}; events.command({ command = '/xr status all', blocked = false })
    check(table.concat(said, '\n'):find('last error: 50% of nothing', 1, true), '/xr status all: which error')
    entity.GetDistance = dist; package.loaded.xr_ui.open[1] = false; frame()
end

check(made_off == 0, 'fonts and primitives made only on the drawing thread (got ' .. made_off .. ' made off it)')
events.unload()
check(share_closed and font_obj.destroyed and (not have_game or (prims[1].destroyed and prims[2].destroyed)), 'unload: the block let go, the overlay destroyed')

print = real_print
print(fails == 0 and ('test_addon.lua: %d checks passed%s'):format(n, have_game and '' or ' (no game files: the game\'s letters not tested)')
      or ('test_addon.lua: %d of %d FAILED'):format(fails, n))
os.exit(fails == 0 and 0 or 1)
