--[[
* xirange for Windower 4 - the distance to your target, coloured for what you can do from there: a bow's, crossbow's
* or gun's True Shot and Square Shot, magic's and ninjutsu's casting range. Also your pet's distance, the height
* between you and the target, and which of your abilities reach it. The same addon as on Ashita (xr_app.lua); this
* file is Windower's: its events, commands, settings file and drawing. Windower has no settings window: every
* setting has a command (//xr list), and data\settings.xml holds them (per character, as Windower's addons do).
*
*   //xr, //xr help             the main commands
*   //xr status [all]           the build, the target and its distance, where the number shows (all: the rest)
*   //xr list [group] | get <name> | set <name> <value> | reset <name|all>   every setting, by name
*   //xr mode <auto | bow | xbow | gun | magic | ninjutsu | plain>   the colour mode (auto: from your job)
*   //xr pet | height | abilities   the pet's distance, the height, the ability list on or off
*   //xr decimals <0..12>       digits after the point (12: the test mode)
*   //xr learn                  what your ranged hits said at which distances (the calibration log)
*   //xr report                 what a bug report needs (no names), in data\report.txt
*
* Files beside it: xr_app.lua, xr_core.lua, xr_settings.lua, xr_gamefont.lua (the same as Ashita's),
* xr_host_windower.lua (the game, through Windower), xr_draw_windower.lua (drawing). In data\: settings.xml, calib.csv
* (the calibration log), gamefont.png and the number's letters (read from your game's files each load).
--]]

_addon.name     = 'xirange';
_addon.author   = 'xirefined';
_addon.version  = '0.4.0';
_addon.commands = { 'xirange', 'xr' };

-- (the files beside this one first: xr_core.lua and the rest)
package.path = windower.addon_path .. '?.lua;' .. package.path;

require('tables');
require('strings');
local config = require('config');
local core   = require('xr_core');
local S      = require('xr_settings');
local gf     = require('xr_gamefont');
local host   = require('xr_host_windower');
local draw   = require('xr_draw_windower');
local xapp   = require('xr_app');
local hd     = require('xr_xihdui');

local s = config.load(S.defaults('windower'));
local function say(msg) windower.add_to_chat(207, '[xirange] ' .. msg); end
local function save() config.save(s); end
host.say, host.save, host.version = say, save, _addon.version;
-- xirange's DLL: the shared block xihdui reads (the distance in its Target window) and finding xihdui; without it,
-- xirange draws the number itself, as before
local native, native_why = host.native(_addon.version);
if (native ~= nil) then host.attach(native, hd); end
local A = xapp.new(host, s);
local st = A.st;

-- the number's and the panel's first places, while the settings have none (0, 0): the number where DistancePlus puts
-- its own (players moving from it find it where they had it); the panel just under it, as DistancePlus's pet and
-- ability lines are
local function place()
    -- (Windower's config reads the settings again as the addon loads, before its load event: nothing placed until the
    -- drawing is made, which knows Windower's UI scale; it placed DistancePlus's spot in units, not pixels)
    if (not draw.ready) then return; end
    local x, y = draw.distanceplus_place();
    if (s.ov_x == 0 and s.ov_y == 0) then s.ov_x, s.ov_y = x, y; end
    -- (its left edge 150 units left of the number's right end, its top 45 units down: DistancePlus's pet line's)
    if (s.panel_x == 0 and s.panel_y == 0) then s.panel_x, s.panel_y = math.max(0, x - math.floor(150 * draw.ui)), math.floor(45 * draw.ui + 0.5); end
    draw.panel_at(s.panel_x, s.panel_y);
end

-- the number dragged with the mouse (as Windower's text boxes are): kept when let go
windower.register_event('mouse', function (kind, x, y, delta, blocked)
    if (blocked) then return; end
    return draw.mouse(kind, x, y, s, function (nx, ny) s.ov_x, s.ov_y = nx, ny; end, save);
end);

-- //xr status's own lines: what isn't working (all false), and why, and what is drawn (all true: //xr status all and
-- the report)
local NO_DLL = ("Couldn't load xirange-%s-windower.dll, so xihdui can't show the distance. Extract the whole zip again."):format(_addon.version);
local LETTERS = "Couldn't read the game's letters, so a system font shows the number. //xr status all says why.";
local function why_line(out, all)
    if (not all) then
        if (native == nil) then out(NO_DLL); end
        if (draw.why ~= nil) then out(LETTERS); end
        return;
    end
    if (native == nil) then out(('xirange\'s DLL did not load (%s): nothing shared with xihdui.'):format(tostring(native_why))); end
    if (draw.why ~= nil) then out(('the game\'s letters could not be read (%s): the system font stands in.'):format(draw.why)); end
    local ok, d = pcall(draw.describe);
    out(ok and d or ('drawn: (could not say: %s)'):format(tostring(d)));
end

-- a setting changed by a command: the panel goes where it says
-- (and both of a place at 0, as //xr reset leaves them: placed again, DistancePlus's spot)
A.changed = function (e)
    if (e.key == 'ov_x' or e.key == 'ov_y' or e.key == 'panel_x' or e.key == 'panel_y') then place(); end
end;

windower.register_event('load', function ()
    A.load();
    draw.init(gf, host.font_dat(), host.config_dir(), s);
    place();
    -- (one line; one more for each thing that is wrong)
    say(('%s on. //xr list for settings.'):format(_addon.version));
    if (native == nil) then say(NO_DLL); end
    if (draw.why ~= nil) then say(LETTERS); end
end);

-- (another character's settings, read again by Windower's config: placed as on load)
config.register(s, function () place(); end);

windower.register_event('unload', function ()
    for _, f in ipairs({ draw.destroy, host.share and host.share.close or nil }) do
        local ok, e = pcall(f);
        if (not ok) then say(("Couldn't unload cleanly: %s"):format(tostring(e))); end
    end
end);

local moved_at = nil;
local NONE = {};
-- (made once, not a new function each frame)
local function draw_number(now) draw.rescale(now, s); local text, c = A.decide(now); draw.draw(text, c, s); end
windower.register_event('prerender', function ()
    if (not windower.ffxi.get_info().logged_in) then draw.draw('', 0, s); draw.panel(NONE, s); return; end
    local now = host.clock();
    local ok, err = pcall(A.update, now);
    if (not ok) then st.t, st.d = 0, 0; end
    local ok2, err2 = pcall(draw_number, now);
    local e = (not ok and err) or (not ok2 and err2) or nil;
    st.err = e ~= nil and (st.err or e) or nil;
    -- the panel, and where it was dragged to: kept once it has stayed there a second
    local x, y = draw.panel(A.panel_lines(), s);
    if (x ~= nil) then
        if (moved_at == nil or x ~= st.drag_x or y ~= st.drag_y) then moved_at, st.drag_x, st.drag_y = now, x, y;
        elseif (now - moved_at > 1) then s.panel_x, s.panel_y, moved_at = x, y, nil; save(); end
    end
end);

windower.register_event('incoming chunk', function (id, original) A.packet(id, original); end);

-- the main commands, and where every one is
local HELP = "//xr status, mode, pet, height, abilities, list, set, report. Every command: the README's Commands.";
windower.register_event('addon command', function (...)
    local args = { ... };
    local c, v = args[1] and args[1]:lower(), args[2] and args[2]:lower();
    local rest = table.concat(args, ' ', 2);
    if (c == nil or c == 'help') then say(HELP);
    elseif (c == 'status') then
        if (v ~= nil and v ~= 'all') then say('//xr status takes all, or nothing.'); return; end
        A.status(nil, false, why_line, v == 'all');
    elseif (c == 'report') then
        local f = io.open(host.config_dir() .. '/report.txt', 'w');
        if (f == nil) then say("Couldn't write addons\\xirange\\data\\report.txt."); return; end
        f:write(('xirange %s on Windower 4\n'):format(_addon.version));
        -- (every line with its paths cut to file names: a caught error starts with its file's, and a DLL that did not
        -- load is named by its path; either can hold the Windows user's name)
        A.status(function (l) f:write(xapp.scrub(l), '\n'); end, true, why_line, true);   -- (all of it)
        for _, e in ipairs(S.entries('windower')) do f:write(xapp.scrub(('setting %s = %s'):format(e.key, S.show(e, S.get(s, e)))), '\n'); end
        f:close();
        say('Report saved to addons\\xirange\\data\\report.txt, with no paths or names. Attach it to a new issue.');
    elseif (not A.command(c, v, rest)) then
        say(('No command %s. %s'):format(c, HELP));
    end
end);
