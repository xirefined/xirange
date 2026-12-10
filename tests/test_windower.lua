-- xirange's Windower 4 build run with a stand-in Windower (no game): load, frames with and without a target, the
-- colours, the overlay (the game's letters from your game's files when this PC has them, else the system font), the
-- pet, height and ability lines and dragging them, a job change, an action packet, every setting by command, the
-- report, unload. ffi is taken away first, as Windower's Lua has none. Run: luajit test_windower.lua (from tests\).
package.loaded.ffi, package.preload.ffi = nil, function () error('no ffi on Windower') end
package.path = '../windower/xirange/?.lua;../addon/xirange/?.lua;' .. package.path
local tmp = os.getenv('TMPDIR') or '/tmp'
local addon_path = tmp .. '/xr_test_windower/'
os.execute(('rm -rf %s && mkdir -p %s'):format(addon_path, addon_path))
local real_open = io.open
io.open = function (p, m) return real_open((p:gsub('\\', '/')), m) end   -- (Windows paths, run on Linux)
local GAME = require('localenv').GAME   -- (local.env: this PC's game folder)
local f0 = real_open(GAME .. 'ROM/119/51.DAT', 'rb')
local have_game = f0 ~= nil
if f0 then f0:close() end

local fails, n = 0, 0
local function check(c, msg) n = n + 1; if not c then fails = fails + 1; io.write('FAIL  ', msg, '\n') end end

-- Windower's libraries the addon uses
package.loaded.tables, package.loaded.strings = true, true
local saved, conf_fns = 0, {}
package.loaded.config = {
    load = function (d) local function copy(t) local o = {} for k, v in pairs(t) do o[k] = type(v) == 'table' and copy(v) or v end return o end return copy(d) end,
    save = function () saved = saved + 1 end,
    register = function (_, fn) conf_fns[#conf_fns + 1] = fn end,
}
local made = { images = {}, texts = {} }
local function obj(kind)
    local o = { shown = false, x = 0, y = 0 }
    function o:show() self.shown = true end
    function o:hide() self.shown = false end
    function o:visible() return self.shown end
    function o:pos(x, y) if x == nil then return self.x, self.y end self.x, self.y = x, y end
    function o:destroy() self.destroyed = true end
    function o:color(r, g, b) self.rgb = { r, g, b } end
    function o:alpha(a) self.a = a end
    function o:path(p) self.file = p end
    function o:size(w, h) if kind == 'images' then self.w, self.h = w, h else self.fsize = w end end
    function o:text(t) self.t = t end
    function o:font(f) self.family = f end
    function o:bold(b) self.isbold = b end
    function o:extents() return #(self.t or '') * 10, 20 end
    function o:bg_visible(v) self.bg = v end
    function o:italic(v) self.isitalic = v end
    function o:stroke_width(w) self.stroke = w end
    function o:stroke_color(r, g, b) self.stroke_rgb = { r, g, b } end
    function o:stroke_alpha() end
    function o:bg_color(r, g, b) self.bgc = { r, g, b } end
    function o:bg_alpha(a) self.bga = a end
    function o:pad() end
    made[kind][#made[kind] + 1] = o
    return o
end
package.loaded.images = { new = function (st) local o = obj('images'); o.file = st and st.texture and st.texture.path; return o end }
package.loaded.texts = { new = function (_, st) local o = obj('texts'); if st and st.pos then o.x, o.y = st.pos.x, st.pos.y end return o end }
package.loaded.resources = {
    items = { [17188] = { en = 'Rapid Bow', skill = 25 }, [17320] = { en = 'Iron Arrow' }, [17326] = { en = 'Bronze Bolt' } },
    job_abilities = {
        [35] = { en = 'Provoke', type = 'JobAbility', range = 9, targets = { Enemy = true } },
        [36] = { en = 'Berserk', type = 'JobAbility', range = 0, targets = { Self = true } },   -- (self only: left out)
        [60] = { en = 'Curing Waltz', type = 'Waltz', range = 9, targets = { Party = true } },  -- (not a type listed: left out)
        [96] = { en = 'Shadowbind', type = 'JobAbility', range = 9, targets = { Enemy = true } },
    },
}
bit = require('bit')

-- the game: you (index 1, size 0.6), a target (index 300), a pet (index 1800)
local game = { logged_in = true, job = 17, sub = 13, level = 99, target = 0, sub_target = 0,
               mobs = { [1] = { index = 1, id = 0x0100ABCD, name = 'Me', distance = 0, model_size = 0.6, z = 0, hpp = 100, is_npc = false, spawn_type = 13, pet_index = nil, valid_target = true },
                        [300] = { index = 300, id = 0x01000300, name = 'Olden Treant', distance = 25.0, model_size = 1.0, z = -9, hpp = 100, is_npc = true, spawn_type = 16, claim_id = 0, valid_target = true },
                        [1800] = { index = 1800, id = 0x01000700, name = 'Pet', distance = 9.0, model_size = 1.7, z = 0, hpp = 100, is_npc = true, spawn_type = 16, valid_target = true } },
               equip = {}, bags = {}, abilities = { 35, 36, 60 } }
local events, said, chat_colours, prims = {}, {}, {}, {}
_addon = {}
-- (Windower's settings: the window and its interface, changed by a test to stand for a resize or a new UI scale)
local wset = { x_res = 3840, y_res = 2160, ui_x_res = 1280, ui_y_res = 720 }
windower = {
    addon_path = addon_path,
    ffxi_path = have_game and (GAME:gsub('/', '\\')) or nil,
    register_event = function (ev, fn) events[ev] = fn end,
    add_to_chat = function (c, m) said[#said + 1] = m; chat_colours[c] = true end,
    dir_exists = function () return false end,
    create_dir = function (d) os.execute('mkdir -p "' .. (d:gsub('\\', '/')) .. '"') return true end,
    get_windower_settings = function () return wset end,
    prim = { create = function (n) prims[n] = { shown = false } end, delete = function (n) prims[n].deleted = true end,
             set_color = function (n, a, r, g, b) prims[n].a, prims[n].rgb = a, { r, g, b } end,
             set_visibility = function (n, v) prims[n].shown = v end,
             set_position = function (n, x, y) prims[n].x, prims[n].y = x, y end,
             set_size = function (n, w, h) prims[n].w, prims[n].h = w, h end },
    ffxi = {
        get_info = function () return { logged_in = game.logged_in, zone = 102 } end,
        get_player = function () return game.logged_in and { index = 1, id = 0x0100ABCD, name = 'Me', main_job_id = game.job, sub_job_id = game.sub, main_job_level = game.level } or nil end,
        get_mob_by_index = function (i) return game.mobs[i] end,
        get_mob_by_target = function (k)
            local i = (k == 't' and game.target) or (k == 'st' and game.sub_target) or 0
            return i ~= 0 and game.mobs[i] or nil
        end,
        get_party = function () return { p0 = { id = 0x0100ABCD, mob = game.mobs[1] } } end,
        get_items = function (a, b)
            if a == 'equipment' then return game.equip end
            return game.bags[a .. ':' .. b]
        end,
        get_abilities = function () return { job_abilities = game.abilities } end,
    },
}
-- xirange's DLL (xirange-<version>-windower.dll), stood in for: what it wrote to the shared block, and the game's
-- modules (xihdui-0.17.2-windower.dll among them: its xh_distance_on and xh_targetrow)
local native = { writes = {}, closed = false, on = 0, row = 100, asked = nil }
local XH = {}
package.loadlib = function (path, fn)
    native.asked = path
    if fn ~= 'luaopen_xirange' then return nil, 'no ' .. fn end
    return function ()
        return {
            share_write = function (i, d, c, t, f) native.writes[#native.writes + 1] = { i = i, d = d, c = c, t = t, f = f }; return true end,
            share_close = function () native.closed = true end,
            count = function () return 3 end,
            modules = function () return { { name = 'pol.exe', h = 1 }, { name = 'LuaCore.dll', h = 2 }, { name = 'xihdui-0.17.2-windower.dll', h = XH } } end,
            proc = function (h, name)
                if h ~= XH then return nil end
                if name == 'xh_distance_on' then return 'on' elseif name == 'xh_targetrow' then return 'row' end
            end,
            -- (its export's name passed too, so the DLL can check its module is still the one that gives it)
            call = function (p, name)
                if (p == 'on' and name ~= 'xh_distance_on') or (p == 'row' and name ~= 'xh_targetrow') then native.misnamed = true end
                return p == 'on' and native.on or native.row
            end,
        }
    end
end
local real_clock = os.clock
local now = 100
os.clock = function () return now end

-- older builds' DLLs left in the folder by installing over them: deleted as it loads, not this one's, nor another's
local atext0 = (function () local f = real_open('../addon/xirange/xirange.lua', 'rb'); local t = f:read('*a'); f:close(); return t end)()
local this_dll = ('xirange-%s-windower.dll'):format(atext0:match("addon.version%s*=%s*'([^']+)'"))
for _, f in ipairs({ 'xirange-0.3.7-windower.dll', 'xirange-0.3.7.1-windower.dll', this_dll, 'xiwide-0.3.3-windower.dll' }) do
    local h = real_open(addon_path .. f, 'wb'); h:write('x'); h:close()
end
windower.get_dir = function (d)
    local t, p = {}, io.popen('ls "' .. (d:gsub('\\', '/')) .. '"')
    for l in p:lines() do t[#t + 1] = l end
    p:close()
    return t
end
dofile('../windower/xirange/xirange.lua')
local function exists(f) local h = real_open(addon_path .. f, 'rb'); if h then h:close() end return h ~= nil end
check(exists(this_dll) and exists('xiwide-0.3.3-windower.dll'), 'old DLLs: this version\'s kept, another addon\'s kept')
check(not exists('xirange-0.3.7-windower.dll') and (this_dll == 'xirange-0.3.7.1-windower.dll' or not exists('xirange-0.3.7.1-windower.dll')),
      'old DLLs: other versions\' deleted')
-- (Windower's config calls its refresh before the addon's load event: nothing placed yet)
for _, fn in ipairs(conf_fns) do fn() end
check(_addon.name == 'xirange' and _addon.commands[2] == 'xr', 'loads: name and the //xr command')
-- (one version: the Windower file says the Ashita file's)
local af = real_open('../addon/xirange/xirange.lua', 'rb'); local atext = af:read('*a'); af:close()
check(atext:match("addon.version%s*=%s*'([^']+)'") == _addon.version, 'the version is the Ashita file\'s (' .. _addon.version .. ')')
local real_date = os.date   -- (the clock as it loads: //xr status says when this build loaded, not when asked)
os.date = function (f, ...) if f == '%H:%M' then return '10:41' end return real_date(f, ...) end
events.load()
os.date = real_date
local function frame(dt) now = now + (dt or 0.016); events.prerender() end
local function said_has(p) for _, m in ipairs(said) do if m:find(p, 1, true) then return true end end return false end
local function cmd(...) said = {}; events['addon command'](...) end
local function shown_imgs() local k = 0 for _, i in ipairs(made.images) do if i.shown and not i.destroyed then k = k + 1 end end return k end
local font, panel = made.texts[1], made.texts[2]
check(font ~= nil and panel ~= nil, 'the system font and the panel made')
check(not have_game or #made.images == 16, 'the game\'s letters read from the game\'s files: 16 images made')
check(have_game or said_has("Letters: a system font, not the game's."), 'no game files: said so, the system font stands in')
-- the load: one line (the build, on, where the settings are), a second only for something wrong
check(said[1] == ('[xirange] %s on. //xr list for settings.'):format(_addon.version), 'load: one short line (' .. tostring(said[1]) .. ')')
check(#said == (have_game and 1 or 2), 'load: nothing more unless something is wrong (' .. #said .. ' lines)')
check(_addon.author == 'xirefined', 'by xirefined')
for _, m in ipairs(said) do check(m:sub(1, 10) == '[xirange] ', 'every line starts [xirange] (' .. m .. ')') end
check(chat_colours[207] and not next(chat_colours, 207) and next(chat_colours) == 207, 'in one colour, 207')
local s = package.loaded.config and nil
-- (the overlay placed: right of the middle, a third down)
-- (placed where DistancePlus puts its number: its right end 178 units from the right edge, 21 down; 3 pixels a unit)
cmd('get', 'ov_x')
check(said_has('ov_x: ' .. (1280 - 178) * 3), 'the number placed where DistancePlus puts it (' .. tostring(said[1]) .. ')')
cmd('get', 'ov_y')
check(said_has('ov_y: 63'), 'and 21 units down (' .. tostring(said[1]) .. ')')

-- no target: nothing on screen
frame()
check(shown_imgs() == 0 and not font.shown, 'no target: no overlay')

-- a target 5 yalms off (COR: gun mode): its number on screen, True Shot blue
game.target = 300
frame(); frame()
if have_game then
    check(shown_imgs() == 4, 'target: "5.00" in four letters (got ' .. shown_imgs() .. ')')
    for _, im in ipairs(made.images) do
        if im.shown then
            check(im.x >= 0 and im.x + im.w <= 1280 and im.y >= 0 and im.y + im.h <= 720,
                  ('a letter inside Windower\'s 1280 by 720 units (at %d,%d %dx%d)'):format(im.x, im.y, im.w, im.h))
        end
    end
    check(made.images[1].h == math.floor(made.images[1].file and 23 * 0.75 + 0.5 or 0), 'a digit at size 1.5: 23 texels at 0.75 units each')
    local i = made.images[1]
    check(i.rgb and i.rgb[1] == 0x5A and i.rgb[2] == 0xA0 and i.rgb[3] == 0xFF and i.a == 255, 'COR at 3.40 past the sizes: True Shot blue')
    check(i.file and i.file:find('5.png', 1, true), 'the first letter is 5.png')
    local b = prims.xirange_number_bg
    check(b and b.shown and b.a == math.floor(255 * 0.7 + 0.5) and b.rgb[1] == 0, 'the box behind the number: black at 0.7')
    check(b.x < i.x and b.x + b.w > made.images[4].x, 'the box round the four letters')
    local bx = b.x
    cmd('set', 'ov_bg_pad', '6'); cmd('set', 'ov_bg_color', '202040'); frame()
    check(b.x == bx - 4 and b.rgb[1] == 0x20 and b.rgb[3] == 0x40, 'ov_bg_pad 6 and ov_bg_color 202040: the box wider, blue')
    cmd('reset', 'ov_bg_pad'); cmd('reset', 'ov_bg_color'); frame()
    -- dragging the number: pressed on it, moved 50 units left and 10 down, let go: kept, in screen pixels
    local mx, my = made.images[2].x + 2, made.images[2].y + 2
    local before = saved
    check(events.mouse(1, mx, my) == true, 'pressed on the number: the mouse is the number\'s')
    events.mouse(0, mx - 50, my + 10)
    events.mouse(2, mx - 50, my + 10)
    check(saved > before, 'let go: saved')
    cmd('get', 'ov_x')
    check(said_has('ov_x: ' .. (1280 - 178 - 50) * 3), 'dragged 50 units left (' .. tostring(said[1]) .. ')')
    check(events.mouse(1, 5, 5) == false, 'pressed elsewhere: the game\'s')
    cmd('reset', 'ov_x'); cmd('set', 'ov_x', tostring((1280 - 178) * 3))
    frame()
    local d = made.images[2]
    check(d.file and d.file:find('dot.png', 1, true), 'then the period, dot.png')
    -- (the files there, as the images library loads them)
    local g5 = real_open((i.file:gsub('\\', '/')), 'rb')
    check(g5 ~= nil and g5:read(8) == '\137PNG\r\n\26\n', '5.png written, a PNG')
    if g5 then g5:close() end
else
    check(font.shown and font.t == '5.00', 'target: "5.00" in the system font')
end

-- the system font, by command; and back
cmd('set', 'ov_font', 'system')
frame()
check(font.shown and font.t == '5.00' and shown_imgs() == 0, 'ov_font system: the number in the system font')
check(font.bg == true and font.bga == math.floor(255 * 0.7 + 0.5), 'the system font: its own black background')
check(not have_game or not prims.xirange_number_bg.shown, 'the letters\' box hidden with them')
cmd('set', 'ov_bg', 'off'); frame()
check(font.bg == false, 'ov_bg off: no background')
cmd('set', 'ov_bg', 'on'); frame()
-- DistancePlus's font settings: italics, the outline and its colour, the box's colour and margin
check(font.stroke == 2 and font.stroke_rgb[1] == 0, 'the outline: 2 wide, black, by default')
cmd('set', 'italic', 'on'); cmd('set', 'outline', '4'); cmd('set', 'outline_color', '#ff8000'); frame()
check(font.isitalic == true and font.stroke == 4 and font.stroke_rgb[1] == 255 and font.stroke_rgb[2] == 128, 'italic, outline 4, outline_color FF8000')
cmd('set', 'outline_color', 'orange')
check(said_has('takes a colour as RRGGBB'), 'a colour not in RRGGBB: refused, with what it takes')
cmd('set', 'ov_bg_color', '202040'); frame()
check(font.bgc and font.bgc[1] == 0x20 and font.bgc[3] == 0x40, 'ov_bg_color 202040: the font\'s background')
cmd('reset', 'italic'); cmd('reset', 'outline'); cmd('reset', 'outline_color'); frame()
check(font.rgb and font.rgb[1] == 0x5A, 'and still True Shot blue')
-- (Windower's units: the 3840-wide window is 1280 of them, 3 pixels each; the text 40 units wide)
check(font.x == math.floor(((1280 - 178) * 3 - 120) / 3), 'its right end at ov_x, in Windower\'s units (got ' .. font.x .. ')')
check(font.fsize == math.floor(32 * 0.75 / 3 + 0.5), 'the font\'s height, 32 pixels, in points on Windower\'s units (got ' .. tostring(font.fsize) .. ')')
cmd('set', 'font', 'Segoe', 'UI')
frame()
check(font.family == 'Segoe UI', 'a font name with a space (got ' .. tostring(font.family) .. ')')
cmd('set', 'ov_font', 'game')
frame()
check(not have_game or (shown_imgs() == 4 and not font.shown), 'back to the game\'s letters')

-- nothing to act on: an NPC (not coloured, by_kind on), then by_kind off
game.mobs[300].spawn_type, game.mobs[300].is_npc = 2, true
cmd('set', 'ov_font', 'system'); frame()
check(font.rgb[1] == 255 and font.rgb[2] == 255, 'an NPC: white')
cmd('set', 'by_kind', 'off'); frame()
check(font.rgb[1] == 0x5A, 'by_kind off: coloured anyway')
cmd('set', 'by_kind', 'on')
game.mobs[300].spawn_type = 16
-- another party's claim: white
game.mobs[300].claim_id = 0x0100FFFF
frame()
check(font.rgb[1] == 255, 'claimed by another party: white')
game.mobs[300].claim_id = 0x0100ABCD
frame()
check(font.rgb[1] == 0x5A, 'claimed by you: coloured')

-- the pet, height and ability lines
cmd('height', 'on')
frame()
check(panel.shown and panel.t:find('Height  %+9.00') ~= nil, 'height: +9.00 (the game\'s z runs down: -9 is above) (got ' .. tostring(panel.t) .. ')')
check(panel.t:find('\\cs(80,224,80)', 1, true) ~= nil, 'far enough above: green')
check(panel.t:find('Pet') == nil, 'no pet yet')
game.mobs[1].pet_index = 1800
frame(0.3)   -- (a new pet is looked for 4 times a second, with the job and the party)
check(panel.t:find('Pet  3.00', 1, true) ~= nil, 'the pet: 3.00 (got ' .. tostring(panel.t) .. ')')
cmd('abilities', 'on')
now = now + 3; frame()
check(panel.t:find('Provoke', 1, true) ~= nil and panel.t:find('Berserk', 1, true) == nil and panel.t:find('Curing Waltz', 1, true) == nil,
      'abilities: Provoke listed; self-only and other types left out')
-- (Provoke: range step 9, 9 x 1.377778 = 12.4 yalms, plus both sizes: in reach at 5)
check(panel.t:find('\\cs(80,224,80)Provoke', 1, true) ~= nil, 'Provoke in reach: green')
-- dragged elsewhere: kept once it stays a second
panel.x, panel.y = 333, 133                      -- (in Windower's units)
frame(); local before = saved
frame(1.5)
check(saved > before, 'the panel dragged: saved')
cmd('get', 'panel_x')
check(said_has('panel_x: 999'), 'panel_x is where it was dragged, in screen pixels (' .. tostring(said[1]) .. ')')
cmd('set', 'panel_y', '500')
check(panel.y == 166, 'panel_y 500 set by command: the panel goes there (166 units)')
-- the interface scale changed while running (2 pixels a unit now, not 3): followed within a second, not at the next load
wset = { x_res = 3840, y_res = 2160, ui_x_res = 1920, ui_y_res = 1080 }
frame(1.1); frame()
check(panel.y == 250, 'a new interface scale: the panel at the same screen pixels (250 units, got ' .. tostring(panel.y) .. ')')
check(font.fsize == math.floor(32 * 0.75 / 2 + 0.5), 'a new interface scale: the font\'s size in the new units (got ' .. tostring(font.fsize) .. ')')
wset = { x_res = 3840, y_res = 2160, ui_x_res = 1280, ui_y_res = 720 }
frame(1.1); frame()
check(panel.y == 166 and font.fsize == math.floor(32 * 0.75 / 3 + 0.5), 'and back')
cmd('pet', 'off'); cmd('height', 'off'); cmd('abilities', 'off')
frame()
check(not panel.shown, 'all three off: no panel')

-- every setting by command
cmd('list')
check(said_has('distance: mode auto') and said_has('ranged:') and said_has('bow.true_lo 6.02'), 'list: every group, the bands\' defaults')
check(said_has('by_xihdui on'), 'list: "Controlled by xihdui" on Windower too, on')
cmd('set', 'decimals', '13')
check(said_has('takes a whole number from 0 to 12'), 'decimals 13 refused, with what it takes')
cmd('set', 'decimals', '3'); frame()
check(font.t == '5.000', 'decimals 3: "5.000"')
cmd('set', 'bow.true_lo', '20')
check(said_has('bow.true_lo: 9.52'), 'a band stops at its other end (9.52)')
cmd('reset', 'bow.true_lo')
cmd('get', 'bow.true_lo')
check(said_has('bow.true_lo: 6.02'), 'reset: the default again')
cmd('set', 'nonesuch', '1')
check(said_has('No setting named nonesuch'), 'an unknown setting: said so')
cmd('set', 'by_xihdui', 'off')
check(said_has('by_xihdui: off'), 'by_xihdui: set on Windower')
cmd('set', 'by_xihdui', 'on')
cmd('mode', 'magic'); frame()
check(font.rgb[1] == 0x50 and font.rgb[2] == 0xE0, 'mode magic: in casting range, green')
cmd('bogus')
check(#said == 1 and said_has('No command bogus.') and said_has("README's Commands"), 'an unknown command: said so, with the main ones')
cmd('help')
check(#said == 1 and said_has('//xr status') and said_has("Every command is in the README's Commands."), '//xr help: one line of the main commands')
cmd()
check(said[1] == ('[xirange] %s, loaded at 10:41.'):format(_addon.version), '//xr: the status (' .. tostring(said[1]) .. ')')

-- RNG: the mode from the ranged weapon
cmd('mode', 'auto')
game.job, game.sub = 11, 0
game.equip = { range = 1, range_bag = 0, ammo = 2, ammo_bag = 0 }
game.bags['0:1'] = { id = 17188 }; game.bags['0:2'] = { id = 17320 }
now = now + 1; frame()
cmd('status')
check(said[1] == ('[xirange] %s, loaded at 10:41.'):format(_addon.version),
      'status: starts with the build running and when it loaded (' .. tostring(said[1]) .. ')')
-- //xr status: short, for a player (at most 6 lines with the first); no "drawn:", indexes or mode details
check(#said <= 6 and said[2] == '[xirange] Target: Olden Treant, 5.00 yalms.' and not said_has('drawn:') and not said_has('indexes') and not said_has('mode: bow'),
      'status: short (' .. table.concat(said, ' | ') .. ')')
cmd('status', 'all')
do local long = 0; for _, l in ipairs(said) do if #l > long then long = #l end end
   check(long <= 110, 'status all: no line over 100 characters after the prefix (longest ' .. long .. ')') end
check(said_has('mode: bow (auto)'), 'RNG with a bow: bow mode (' .. tostring(said[1]) .. ')')
check(said_has('drawn: ') and said_has('indexes: '), 'status all: what is drawn ("drawn:", as the maintainer\'s tests read it) and the indexes')
cmd('status', 'bogus')
check(#said == 1 and said_has('takes all'), '//xr status bogus: says what it takes')

-- an action packet: a ranged hit of yours, logged for /xr learn
local core = require('xr_core')
local function action(actor, target, msg)
    -- (category 2; one target; one action with message msg) built as core.action reads it
    local bytes = {}
    local function put(pos, nbits, v) for b = 0, nbits - 1 do bytes[pos + b] = math.floor(v / 2 ^ b) % 2 end end
    for i = 0, 400 do bytes[i] = 0 end
    put(40, 32, actor); put(72, 10, 1); put(82, 4, 2); put(150, 32, target); put(182, 4, 1); put(230, 10, msg)
    local out = {}
    for i = 0, 49 do local v = 0 for b = 0, 7 do v = v + (bytes[i * 8 + b] or 0) * 2 ^ b end out[#out + 1] = string.char(v) end
    return table.concat(out)
end
local a = core.action(action(0x0100ABCD, 0x01000300, 577))
check(a ~= nil and a.category == 2 and a.actor == 0x0100ABCD and a.target == 0x01000300 and a.message == 577, 'the test packet reads back')
events['incoming chunk'](0x28, action(0x0100ABCD, 0x01000300, 577))
local cf = real_open(addon_path .. 'data/calib.csv', 'r')
check(cf ~= nil and cf:read('*a'):find('577', 1, true) ~= nil, 'a ranged hit of yours: logged in data\\calib.csv')
if cf then cf:close() end
cmd('learn')
check(said_has('Bow: 1 hits'), 'learn: the hit counted')

-- the report: no names
cmd('report')
local rf = real_open(addon_path .. 'data/report.txt', 'r')
local rtext = rf and rf:read('*a') or ''
if rf then rf:close() end
check(rtext:find('Windower 4', 1, true) and rtext:find('setting decimals = 3', 1, true), 'report: written, with the settings')
check(rtext:find('drawn: ', 1, true) and rtext:find('indexes: ', 1, true) and rtext:find('mode: bow (auto)', 1, true), 'report: all of the status')
check(not rtext:find('Olden Treant', 1, true), 'report: no target name')
-- ... and no path: the letters' reason names the game's file, which can hold the Windows user's name
do
    local dw = package.loaded.xr_draw_windower
    local why = dw.why
    dw.why = [[cannot open C:\Users\John Smith\PlayOnline\FINAL FANTASY XI\ROM\119\51.DAT]]
    cmd('report')
    local rf3 = real_open(addon_path .. 'data/report.txt', 'r'); local r3 = rf3 and rf3:read('*a') or ''; if rf3 then rf3:close() end
    check(r3:find('(cannot open 51.DAT)', 1, true) and not r3:find('John', 1, true) and not r3:find('Users', 1, true),
        'report: a path cut to its file\'s name: ' .. r3)
    dw.why = why
    local scrub = require('xr_app').scrub
    for _, c in ipairs({
        { [[...ers\John Smith\Windower\addons\xirange\xr_app.lua:51: boom]], 'xr_app.lua:51: boom' },   -- (Lua 5.1's cut-down path)
        { [[\\server\share\bob\x.lua:3: y]], 'x.lua:3: y' },
        { [[no file 'D:/Win dower/addons/x.lua'; no file 'E:\a\b\']], [[no file 'x.lua'; no file '<path>']] },
        { [[drawn: "5.00" in Arial at 10,20, Windower's units 3 pixels each]], [[drawn: "5.00" in Arial at 10,20, Windower's units 3 pixels each]] },
        { [[targets let go at (largest first): 24.90...]], [[targets let go at (largest first): 24.90...]] },
    }) do check(scrub(c[1]) == c[2], 'scrub: ' .. c[1] .. ' -> ' .. scrub(c[1])) end
end

-- a target past the game's update range (Windower still lists it, its distance frozen): no number, as on Ashita
game.logged_in, game.target = true, 300
frame(); frame()
check(font.shown or shown_imgs() > 0, 'a target: its number shown')
game.mobs[300].valid_target = false; frame(); frame()
check(shown_imgs() == 0 and not font.shown, 'past the update range (valid_target false): no number')
game.mobs[300].valid_target = true; game.target = 0; frame()

-- the shared block: this frame's target, as xihdui reads it; xihdui showing it: none of xirange's own
game.target = 300; native.writes = {}
frame(); frame()
local w = native.writes[#native.writes]
check(native.asked ~= nil and native.asked:find('xirange-' .. _addon.version .. '-windower.dll', 1, true) ~= nil, 'its DLL, by version (' .. tostring(native.asked) .. ')')
check(w ~= nil and w.i == 300 and w.t:match('^5%.00') ~= nil and w.f == 1, 'the shared block: the target, its text, "Controlled by xihdui" (got ' .. tostring(w and w.t) .. ')')
-- choosing a sub-target: its distance (as on Ashita), the target's again once chosen
game.sub_target = 1800; frame()
w = native.writes[#native.writes]
check(w.i == 1800 and w.t:match('^3%.00') ~= nil, 'choosing a sub-target: its distance (got ' .. tostring(w.i) .. ', ' .. tostring(w.t) .. ')')
game.sub_target = 0; frame()
w = native.writes[#native.writes]
check(w.i == 300, 'done choosing: the target\'s again')
check(font.shown or shown_imgs() > 0, 'xihdui loaded, not showing it: xirange\'s own number')
native.on, native.row = 1, 1; frame(); frame()
check(shown_imgs() == 0 and not font.shown, 'xihdui showing it in its Target window: none of xirange\'s own')
cmd('status')
check(said_has("Shown: in xihdui's Target window."), 'status: in the Target window, drawn by xihdui')
check(said[2] == '[xirange] Target: Olden Treant, 5.00 yalms.', 'status: the target and its distance (' .. tostring(said[2]) .. ')')
native.on, native.row = 0, 100; frame(); frame()
check(font.shown or shown_imgs() > 0, 'xihdui\'s setting off again: xirange\'s own number back')
cmd('status')
check(said_has("Shown: on screen. xihdui isn't showing it."), 'status: xihdui found, not showing it (not "loaded": an unloaded one\'s DLL stays)')
check(not native.misnamed, 'each export called with its own name')
-- xihdui's "never drawn" (0xFFFFFFFF, as the DLL now gives it: unsigned), its row off: not "drawn by xihdui"
native.on, native.row = 0, 4294967295; frame(); frame()
cmd('status', 'all')
check(said_has("Shown: on screen. xihdui isn't showing it.") and not said_has("xihdui's Target window"), 'status: "never drawn" is not "drawn by xihdui"')
-- its DLL gone (unloaded before it ever installed): the DLL's call gives nil; xirange's own number, no error
native.on, native.row = nil, nil; frame(); frame()
check(font.shown or shown_imgs() > 0, 'xihdui\'s DLL gone: xirange\'s own number')
native.on, native.row = 0, 100
check(said_has('abilities: ') and said_has(' on the list'), 'status all: the abilities counted')
game.target = 0; frame()

-- what a frame asks of Windower (each call makes a whole table): the target's mob once, the player, party and pet
-- 4 times a second, not each frame
do
    local f, calls = windower.ffxi, {}
    local real = {}
    for _, k in ipairs({ 'get_player', 'get_party', 'get_mob_by_index', 'get_mob_by_target' }) do
        real[k] = f[k]
        f[k] = function (...) calls[k] = (calls[k] or 0) + 1; return real[k](...) end
    end
    game.target = 300; frame(0.3)
    calls = {}
    for _ = 1, 10 do frame(0.016) end   -- (160 ms: inside one quarter second)
    check((calls.get_player or 0) <= 3 and (calls.get_party or 0) <= 1, 'player and party: not each frame (got ' .. (calls.get_player or 0) .. ', ' .. (calls.get_party or 0) .. ' in 10 frames)')
    check((calls.get_mob_by_index or 0) <= 3 and (calls.get_mob_by_target or 0) <= 20, 'the target\'s mob read once a frame (got ' .. (calls.get_mob_by_index or 0) .. ' by index, ' .. (calls.get_mob_by_target or 0) .. ' by target in 10 frames)')
    for k, fn in pairs(real) do f[k] = fn end
    game.target = 0; frame()
end

-- logged out: nothing drawn
game.logged_in = false
frame()
check(not font.shown and shown_imgs() == 0 and not panel.shown, 'logged out: nothing on screen')
game.logged_in = true
-- another character: Windower's config reads it again, placed
for _, fn in ipairs(conf_fns) do fn() end
check(#conf_fns == 1, 'settings: a refresh registered')

events.unload()
check(font.destroyed and panel.destroyed, 'unload: the texts destroyed')
check(native.closed, 'unload: the shared block let go')
check(not have_game or made.images[1].destroyed, 'unload: the images destroyed')

-- every setting back to its default at once
cmd('set', 'decimals', '5'); cmd('set', 'ov_bg', 'off'); cmd('set', 'bow.sq_hi', '13')
cmd('reset', 'all')
check(said_has('Every setting is back to its default'), 'reset all: said so')
cmd('report')
local rf2 = real_open(addon_path .. 'data/report.txt', 'r'); local r2 = rf2:read('*a'); rf2:close()
check(r2:find('setting decimals = 2', 1, true) and r2:find('setting ov_bg = on', 1, true) and r2:find('setting bow.sq_hi = 14.52', 1, true)
      and r2:find('setting ov_x = ' .. (1280 - 178) * 3, 1, true), 'reset all: the defaults, the number placed where DistancePlus puts it')

-- (docs/commands.md lists every setting by its name)
local S = require('xr_settings')
local df = real_open('../docs/commands.md', 'rb'); local doc = df:read('*a'); df:close()
for _, e in ipairs(S.list) do
    -- (the bands as a group: bow.true_lo and the rest, "the same for `xbow.` and `gun.`")
    local name = e.band and (e.band[1] == 'bow' and e.key or e.band[1] .. '.') or e.key
    check(doc:find('`' .. name .. (e.band and e.band[1] ~= 'bow' and '' or '`'), 1, true) ~= nil, 'docs/commands.md lists ' .. e.key)
end

os.clock = real_clock
io.write(('test_windower.lua: %d checks%s\n'):format(n, fails == 0 and ' passed' or (', %d FAILED'):format(fails)))
os.exit(fails == 0 and 0 or 1)
