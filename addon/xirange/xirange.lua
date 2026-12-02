--[[
* xirange - the distance to your target, coloured for what you can do from there: a bow's, crossbow's or gun's True
* Shot and Square Shot, magic's and ninjutsu's casting range. Also your pet's distance, the height between you and
* the target, and which of your abilities reach it. Does what Windower's DistancePlus (Sammeh) does, for Ashita; its
* numbers are DistancePlus's and the game's (see TECHNICAL.md).
* xirange measures; it shares what it measures with other addons (xr_share.lua): xihdui can draw it in the game's
* Target window. On its own it draws it on screen, in the game's own letters (read
* from your game's files) or a system font.
*
*   /xr                         opens the settings window
*   /xr status [all]            the build, the target and its distance, where the number shows (all: the rest)
*   /xr report                  what a bug report needs (no paths or names), on the clipboard and in report.txt
*   /xr help                    the main commands
*   /xr mode <auto | bow | xbow | gun | magic | ninjutsu | plain>   the colour mode (auto: from your job)
*   /xr pet | height | abilities   the pet's distance, the height, the ability list on or off
*   /xr decimals <0..12>        digits after the point (12: the test mode)
*   /xr learn                   what your ranged hits said at which distances (the calibration log)
*   /xr list [group] | get <name> | set <name> <value> | reset <name|all>   every setting, by name
*
* This file is Ashita's: its events, the settings window, drawing. The addon itself is xr_app.lua (the same on
* Windower), reading the game through xr_host_ashita.lua; its settings are listed in xr_settings.lua. Also
* xr_core.lua (the rules), xr_ui.lua (the window), xr_share.lua (the shared block), xr_xihdui.lua (whether xihdui shows
* it), xr_overlay.lua and xr_gamefont.lua (the on-screen number). In Ashita's config folder (config\addons\xirange):
* calib.csv (the calibration log) and gamefont.png (the game's letters, read from its files).
--]]

addon.name      = 'xirange';
addon.author    = 'xirefined';
addon.version   = '0.4.0';
addon.desc      = 'The distance to your target, coloured for ranged attacks, magic and abilities; shared with xihdui.';
addon.link      = 'https://github.com/xirefined/xirange';

require 'common';
local chat     = require 'chat';
local fonts    = require 'fonts';
local prims    = require 'primitives';
local settings = require 'settings';
local imgui    = require 'imgui';
local core     = require 'xr_core';
local S        = require 'xr_settings';
local ui       = require 'xr_ui';
local hd       = require 'xr_xihdui';
hd.use(require 'xr_xihdui_ffi');
local share    = require 'xr_share';
local ov       = require 'xr_overlay';
local gf       = require 'xr_gamefont';
local host     = require 'xr_host_ashita';
local xapp     = require 'xr_app';
local xiupd    = require 'xiupdate';
local report   = require 'xireport';   -- (the suite's /xr report: what an issue needs, on the clipboard)

-- the settings (xr_settings.lua's), and what Ashita's fonts take besides
local function tables(t) for k, v in pairs(t) do if (type(v) == 'table') then t[k] = tables(v); end end return T(t); end
local defaults = tables(S.defaults('ashita'));
for k, v in pairs({ visible = false, color = 0xFFFFFFFF, color_outline = 0xFF000000, can_focus = false, locked = true }) do defaults.font[k] = v; end

local s = settings.load(defaults);
local function say(msg) print(chat.header(addon.name):append(chat.message(msg))); end
local function warn(msg) print(chat.header(addon.name):append(chat.error(msg))); report.note(msg); end
local function save() settings.save(); end

host.say, host.save = say, save;
host.share, host.hd = share, hd;
host.version = addon.version;
local A = xapp.new(host, s);
local st = A.st;

-- the game's window, in screen pixels (Ashita's scaling library), 1920 by 1080 without it
local function window_size()
    local ok, scaling = pcall(require, 'scaling');
    if (ok and type(scaling) == 'table' and scaling.window and scaling.window.w > 0) then return scaling.window.w, scaling.window.h; end
    return 1920, 1080;
end

-- while the settings window is open: a handle over the overlay to drag it by
local function drag_handle()
    local w, h = math.max(ov.w, 40), math.max(ov.h, 20);
    -- (ImGui's smallest window, on a scaled ImGui (imguiscale) larger than the number: none here)
    imgui.PushStyleVar(ImGuiStyleVar_WindowMinSize, { 1, 1 });
    local flags = bit.bor(ImGuiWindowFlags_NoTitleBar, ImGuiWindowFlags_NoResize, ImGuiWindowFlags_NoScrollbar, ImGuiWindowFlags_NoNav,
                          ImGuiWindowFlags_NoFocusOnAppearing, ImGuiWindowFlags_NoSavedSettings);
    if (not st.dragging) then imgui.SetNextWindowPos({ s.ov_x - w, s.ov_y }, ImGuiCond_Always); end
    imgui.SetNextWindowSize({ w, h }, ImGuiCond_Always);
    imgui.SetNextWindowBgAlpha(0.25);
    if (imgui.Begin('##xr_drag', nil, flags)) then
        st.dragging = imgui.IsWindowFocused() and imgui.IsMouseDown(0);
        local x, y = imgui.GetWindowPos();
        if (type(x) == 'table') then x, y = x[1], x[2]; end
        if (st.dragging and x ~= nil) then
            local nx, ny = math.floor(x + w + 0.5), math.floor(y + 0.5);
            if (nx ~= s.ov_x or ny ~= s.ov_y) then s.ov_x, s.ov_y = nx, ny; st.moved = true; end
        elseif (st.moved) then st.moved = false; save(); end
    end
    imgui.End();
    imgui.PopStyleVar(1);
end

-- the small panel beside the screen's edge: pet, height, abilities (each when on)
local function panel()
    local lines = A.panel_lines();
    if (#lines == 0) then return; end
    imgui.SetNextWindowBgAlpha(0.35);
    local flags = bit.bor(ImGuiWindowFlags_NoTitleBar, ImGuiWindowFlags_AlwaysAutoResize, ImGuiWindowFlags_NoFocusOnAppearing, ImGuiWindowFlags_NoNav,
                          ImGuiWindowFlags_NoSavedSettings);
    -- (where the settings say, panel_x and panel_y, kept for each character as on Windower: not left to ImGui's own
    -- file, which may not be saved. 0, 0: at 1600, 650, inside a smaller window. Dragged: kept once let go)
    if (not st.panel_dragging) then
        local x, y = s.panel_x or 0, s.panel_y or 0;
        if (x == 0 and y == 0) then
            local sw, sh = window_size();
            x, y = math.max(0, math.min(1600, sw - 300)), math.max(0, math.min(650, sh - 200));
        end
        imgui.SetNextWindowPos({ x, y }, ImGuiCond_Always);
    end
    if (imgui.Begin('xirange##xirange_panel', nil, flags)) then
        for _, l in ipairs(lines) do imgui.TextColored(core.rgba(l[2]), l[1]); end
        st.panel_dragging = imgui.IsWindowFocused() and imgui.IsMouseDown(0);
        local x, y = imgui.GetWindowPos();
        if (type(x) == 'table') then x, y = x[1], x[2]; end
        if (st.panel_dragging and type(x) == 'number') then
            local nx, ny = math.max(0, math.floor(x + 0.5)), math.max(0, math.floor(y + 0.5));
            if (nx == 0 and ny == 0) then nx = 1; end   -- (0, 0 is "placed for you")
            if (nx ~= s.panel_x or ny ~= s.panel_y) then s.panel_x, s.panel_y = nx, ny; st.panel_moved = true; end
        elseif (st.panel_moved) then st.panel_moved = false; save(); end
    end
    imgui.End();
end

-- the overlay's first place, while the settings have none (0, 0: a first load, or a character's first login): right
-- of the middle, a third of the way down
local function place()
    if (s.ov_x ~= 0 or s.ov_y ~= 0) then return; end
    local w, h = window_size();
    s.ov_x, s.ov_y = math.floor(w * 0.62), math.floor(h * 0.30);
end

-- /xr status's own lines: what isn't working (all false), and why (all true: /xr status all and the report)
local LETTERS = "Couldn't read the game's letters, so a system font shows the number. /xr status all says why.";
local function why_line(out, all)
    if (ov.why == nil) then return; end
    if (not all) then out(LETTERS);
    else out(('the game\'s letters could not be read (%s): the system font stands in.'):format(ov.why)); end
end

ashita.events.register('load', 'xr_load', function ()
    A.load();
    xiupd.start('xirefined/xirange');
    ov.init(gf, host.font_dat(), host.config_dir() .. '\\gamefont.png', s.font, prims, fonts);
    place();
    settings.register('settings', 'xr_settings_update', function (n) if (n ~= nil) then s = n; A.s = n; place(); end end);
    -- (one line; a second only when something is wrong)
    say(('%s on. /xr for settings.'):format(addon.version));
    if (ov.why ~= nil) then warn(LETTERS); end
end);

ashita.events.register('unload', 'xr_unload', function ()
    -- (each on its own: one that fails does not keep the others from running)
    for _, f in ipairs({ save, ov.destroy, share.close }) do
        local ok, e = pcall(f);
        if (not ok) then warn(("Couldn't unload cleanly: %s"):format(tostring(e))); end
    end
end);

-- (made once, not a new function each frame; the overlay's objects made at the first frame, on the drawing thread)
local function draw_number(now) ov.make(); ov.rescale(now); local text, c = A.decide(now); ov.draw(text, c, s); end

ashita.events.register('d3d_present', 'xr_present', function ()
    xiupd.step();
    local now = host.clock();
    local ok, err = pcall(A.update, now);
    if (not ok) then st.t, st.d = 0, 0; end
    local ok2, err2 = pcall(draw_number, now);
    -- (the first error of a run of them, for the Status tab; gone once a frame goes through)
    local e = (not ok and err) or (not ok2 and err2) or nil;
    st.err = e ~= nil and (st.err or e) or nil;
    panel();
    if (ui.open[1]) then
        if (st.overlay) then drag_handle(); end
        ui.draw({ s = s, st = st, save = save, version = addon.version, core = core, learn = A.learn, where = A.where, ov = ov });
    end
end);

ashita.events.register('packet_in', 'xr_packet_in', function (e) A.packet(e.id, e.data); end);

-- the main commands, and where every one is
local HELP = "/xr opens the settings. Also: status, mode, pet, height, abilities, list, set, report. Every command: the README's Commands.";
ashita.events.register('command', 'xr_command', function (e)
    local args = e.command:args();
    local name = #args > 0 and args[1]:lower() or '';
    if (name ~= '/xr' and name ~= '/xirange') then return; end
    e.blocked = true;
    local c, v = args[2] and args[2]:lower(), args[3] and args[3]:lower();
    if (xiupd.command({ c, v }, say)) then return; end
    if (c == nil) then ui.open[1] = not ui.open[1];
    elseif (c == 'status') then
        if (v ~= nil and v ~= 'all') then say('/xr status takes all, or nothing.'); return; end
        A.status(nil, false, why_line, v == 'all');
    elseif (c == 'report') then
        local lines = {};
        A.status(function (l) lines[#lines + 1] = l; end, true, why_line, true);   -- (all of it)
        for _, l in ipairs(report.settings(s)) do lines[#lines + 1] = 'setting ' .. l; end
        say(report.run({ name = 'xirange', version = addon.version, dir = addon.path, lines = lines }));
    elseif (c == 'help') then say(HELP);
    elseif (not A.command(c, v, e.command:match('^%S+%s+%S+%s*(.-)%s*$'))) then
        say(('No command %s. %s'):format(c, HELP));
    end
end);
