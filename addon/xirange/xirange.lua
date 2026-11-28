--[[
* xirange - the distance to your target, coloured for what you can do from there: a bow's, crossbow's or gun's True
* Shot and Square Shot, magic's and ninjutsu's casting range. Also your pet's distance, the height between you and
* the target, and which of your abilities reach it. Does what Windower's DistancePlus (Sammeh) does, for Ashita; its
* numbers are DistancePlus's and the game's (see TECHNICAL.md).
* xirange measures; it shares what it measures with other addons (xr_share.lua): xihdui can draw it in the game's
* Target window, ximap beside the entity it tracks. On its own it draws it on screen, in the game's own letters (read
* from your game's files) or a system font.
*
*   /xr                         opens the settings window
*   /xr status                  what xirange sees: the target, sizes, mode, where it draws
*   /xr report                  what a bug report needs (no paths or names), on the clipboard and in report.txt
*   /xr mode <auto | bow | xbow | gun | magic | ninjutsu | plain>   the colour mode (auto: from your job)
*   /xr pet | height | abilities   the pet's distance, the height, the ability list on or off
*   /xr decimals <0..12>        digits after the point (12: the test mode)
*   /xr learn                   what your ranged hits said at which distances (the calibration log)
*
* Files: xirange.lua, xr_core.lua (the rules), xr_ui.lua (the window), xr_share.lua (the shared block), xr_hdui.lua
* (whether xihdui shows it), xr_overlay.lua and xr_gamefont.lua (the on-screen number). In Ashita's config folder
* (config\addons\xirange): calib.csv (the calibration log) and gamefont.png (the game's letters, read from its files).
--]]

addon.name      = 'xirange';
addon.author    = 'petreman';
addon.version   = '0.2.18';
addon.desc      = 'The distance to your target, coloured for ranged attacks, magic and abilities; shared with xihdui and ximap.';
addon.link      = 'https://github.com/petreman/xirange';

require 'common';
local chat     = require 'chat';
local fonts    = require 'fonts';
local prims    = require 'primitives';
local settings = require 'settings';
local imgui    = require 'imgui';
local core     = require 'xr_core';
local ui       = require 'xr_ui';
local hd       = require 'xr_hdui';
local share    = require 'xr_share';
local ov       = require 'xr_overlay';
local gf       = require 'xr_gamefont';
local xiupd    = require 'xiupdate';
local report   = require 'xireport';   -- (the suite's /xr report: what an issue needs, on the clipboard)

local defaults = T{
    mode = 'auto',              -- or a mode of core.MODES
    decimals = 2,
    by_kind = true,             -- colours only for what the mode acts on (a monster; a player too for magic)
    by_xihdui = true,           -- "Controlled by xihdui": while xihdui shows it in the Target window, no overlay
    ov_font = 'game',           -- the overlay's letters: 'game' (the game's own) or 'system' (font below)
    ov_x = 0, ov_y = 0,         -- the overlay's right end and top, in screen pixels (0: placed on first load)
    ov_size = 1.5,              -- the game's letters' size (1: as big as the game's names in its menus)
    show_pet = true, show_height = false, show_abilities = false,
    log_hits = true,            -- the calibration log
    bands = T{},                -- calibrated ranged bands, by weapon kind (empty: DistancePlus's)
    font = T{ visible = false, font_family = 'Arial', font_height = 32, bold = true, color = 0xFFFFFFFF, color_outline = 0xFF000000,
              can_focus = false, locked = true },
};

local s = settings.load(defaults);
local function say(msg) print(chat.header(addon.name):append(chat.message(msg))); end
local function warn(msg) print(chat.header(addon.name):append(chat.error(msg))); report.note(msg); end
local function save() settings.save(); end

-- what is known of you and your target, kept each frame (also for the window and /xr status)
local st = { mode = 'plain', job = 0, sub = 0, level = 0, xihdui = false, d = 0, abilities = {}, scan_at = nil, pet_idx = 0,
             drops = {}, last_t = 0, last_d = 0, track = nil };

local mm = function () return AshitaCore:GetMemoryManager(); end
local function clock() return ashita.time.clock().ms / 1000; end   -- (seconds, the wall clock)

-- the game's window, in screen pixels (Ashita's scaling library), 1920 by 1080 without it
local function window_size()
    local ok, scaling = pcall(require, 'scaling');
    if (ok and type(scaling) == 'table' and scaling.window and scaling.window.w > 0) then return scaling.window.w, scaling.window.h; end
    return 1920, 1080;
end

-- xirange's folder in Ashita's config folder (config\addons\xirange), made if not there
local function config_dir()
    local dir = ('%s\\config\\addons\\xirange'):fmt(AshitaCore:GetInstallPath():gsub('[\\/]+$', ''));
    if (not ashita.fs.exists(dir)) then ashita.fs.create_directory(dir); end
    return dir;
end

-- the ranged weapon's skill and the ammunition's name (for RNG's mode)
local function equipped(slot)
    local inv = mm():GetInventory();
    local e = inv and inv:GetEquippedItem(slot);
    if (e == nil or e.Index == 0) then return nil; end
    local it = inv:GetContainerItem(bit.rshift(bit.band(e.Index, 0xFF00), 8), bit.band(e.Index, 0xFF));
    if (it == nil or it.Id == 0 or it.Id == 65535) then return nil; end
    return AshitaCore:GetResourceManager():GetItemById(it.Id), it.Id;
end

-- the mode now: only RNG's (main, or support under a job with no mode) goes by its gear, looked at twice a second
local function resolve_mode(now)
    if (s.mode ~= 'auto') then return s.mode; end
    if (not core.auto_needs_gear(st.job, st.sub)) then return core.auto_mode(st.job, 0, nil, st.sub); end
    if (st.gear_at == nil or now >= st.gear_at) then
        local rw, ammo = equipped(2), equipped(3);
        st.rw_skill, st.ammo, st.gear_at = rw and rw.Skill or 0, ammo and ammo.Name and ammo.Name[1] or nil, now + 0.5;
    end
    return core.auto_mode(st.job, st.rw_skill, st.ammo, st.sub);
end

-- Your abilities that act on a target (not on yourself alone): job abilities, pet commands, Blood Pacts, Steps.
-- Their ranges are the game's own (Ashita's resource manager reads them from the game's tables).
local function scan_abilities()
    local p, res = mm():GetPlayer(), AshitaCore:GetResourceManager();
    local list = {};
    for id = 0x200, 0x5FF do
        local a = res:GetAbilityById(id);
        if (a ~= nil and a.Name ~= nil and a.Name[1] ~= nil and a.Name[1] ~= '' and a.Targets ~= 0 and bit.band(a.Targets, 1) == 0 and
            (p:HasAbility(a.Id) or (p.HasPetCommand ~= nil and p:HasPetCommand(a.Id)))) then
            list[#list + 1] = { name = a.Name[1], range = res:GetAbilityRange(a.Id, false), targets = a.Targets };
        end
    end
    table.sort(list, function (x, y) return x.name < y.name; end);
    st.abilities = list;
end

-- the target: the main one (index 1 while choosing a sub-target, else 0)
local function target_index()
    local t = mm():GetTarget();
    if (t:GetIsSubTargetActive() ~= 0 and t:GetTargetIndex(1) ~= 0) then return t:GetTargetIndex(1); end
    return t:GetTargetIndex(0);
end

-- an entity index the game's table has, with an entity there. The number is checked first: Ashita reads past the
-- table for a larger one, a crash pcall does not catch (it stops the addon).
local function here(i) return i > 0 and i < 0x900 and GetEntity(i) ~= nil; end

-- each frame: what is known, refreshed
local function update(now)
    local party, p, ent = mm():GetParty(), mm():GetPlayer(), mm():GetEntity();
    local job, sub, lv = p:GetMainJob(), p:GetSubJob(), p:GetMainJobLevel();
    if (job ~= st.job or sub ~= st.sub or lv ~= st.level) then
        st.job, st.sub, st.level = job, sub, lv;
        st.scan_at = now + 2;                   -- (the game sends the new job's abilities a little after the job)
        st.gear_at = nil;
    end
    st.mode = resolve_mode(now);
    st.me = party:GetMemberTargetIndex(0);
    st.raw_me = st.me;
    if (st.me >= 0x900) then st.me = 0; end
    st.my_size = st.me ~= 0 and ent:GetModelHitboxSize(st.me) or 0;
    -- the pet (none for DRG's wyvern, as in DistancePlus); pet commands change with it
    local pet = st.me ~= 0 and ent:GetPetTargetIndex(st.me) or 0;
    st.raw_pet = pet;
    if (not here(pet)) then pet = 0; end
    if (pet ~= st.pet_idx) then st.pet_idx = pet; st.scan_at = st.scan_at or now + 1; end
    st.pet_d = pet ~= 0 and job ~= 14 and math.sqrt(ent:GetDistance(pet)) or nil;
    st.pet_size = pet ~= 0 and ent:GetModelHitboxSize(pet) or 0;
    if (st.scan_at ~= nil and now >= st.scan_at) then
        st.scan_at = nil;
        if (not pcall(scan_abilities)) then st.scan_at = now + 5; end   -- (failed: tried again a little later)
    end
    -- the entity ximap tracks (it asks through the shared block): its distance, white (no mode applies to it)
    local k = share.track_request();
    st.track = here(k) and { index = k, dist = math.sqrt(ent:GetDistance(k)) } or nil;
    local t = target_index();
    st.raw_t = t;
    if (t >= 0x900) then st.bad_t = t; end
    if (not here(t)) then t = 0; end
    -- a target let go, still there: how far it was (the largest of these: one the game let go of itself, out of
    -- reach; see /xr status). The same one (its index not taken by another), alive, in the same zone: not one that
    -- died, despawned or was left behind.
    local zone = party:GetMemberZone(0);
    if (t == 0 and st.last_t ~= 0 and GetEntity(st.last_t) ~= nil and ent:GetServerId(st.last_t) == st.last_server and
        ent:GetHPPercent(st.last_t) > 0 and zone == st.last_zone) then
        table.insert(st.drops, 1, st.last_d);
        if (#st.drops > 20) then table.remove(st.drops); end
    end
    st.t = t;
    if (t == 0) then st.d, st.last_t, st.target = 0, 0, nil; return; end
    st.d = math.sqrt(ent:GetDistance(t));
    st.t_size = ent:GetModelHitboxSize(t);
    st.t_name = ent:GetName(t);
    st.t_server = ent:GetServerId(t);
    local in_party, ids = false, {};
    for i = 0, 17 do
        if (party:GetMemberIsActive(i) == 1) then
            if (party:GetMemberTargetIndex(i) == t) then in_party = true; end
            ids[#ids + 1] = party:GetMemberServerId(i);
        end
    end
    local kind = core.kind(ent:GetSpawnFlags(t), in_party, t);
    st.target = { kind = kind, dead = ent:GetHPPercent(t) == 0,
                  foreign = kind == 'mob' and core.foreign_claim(ent:GetClaimStatus(t), ids) };
    st.t_kind = kind;
    -- the height: Ashita's Z runs down (the game's), so above you is less
    st.dh = st.me ~= 0 and (ent:GetLocalPositionZ(st.me) - ent:GetLocalPositionZ(t)) or 0;
    st.last_t, st.last_d, st.last_server, st.last_zone = t, st.d, st.t_server, zone;
end

-- this frame's numbers: shared with other addons; on screen unless xihdui shows them in the Target window
local function draw(now)
    local c = (not s.by_kind or (st.target ~= nil and core.applies(st.mode, st.target))) and core.color(st.mode, st.d, st.my_size or 0, st.t_size or 0, s.bands)
        or core.COLORS.white;
    st.color = c;
    local text = st.t ~= 0 and core.text(st.d, s.decimals) or '';
    local k = st.track;
    if (k ~= nil) then k.argb, k.text = core.COLORS.white, core.text(k.dist, s.decimals); end
    share.write({ index = st.t, dist = st.d, argb = c, text = text }, k, s.by_xihdui and 1 or 0);
    st.xihdui = s.by_xihdui and hd.showing(now);
    -- xihdui showing the distance at all ("Controlled by xihdui", and xihdui says it shows it): none of xirange's own,
    -- ever, whatever window is on screen (an xihdui before 0.14.14 cannot say: then as below, by what it drew)
    local ctl = s.by_xihdui and hd.controls(now);
    st.ctl = ctl == true;
    -- (xihdui draws a new target's from the frame after: the overlay waits a moment before standing in)
    if (st.xihdui or st.t == 0) then st.undrawn = nil; elseif (st.undrawn == nil) then st.undrawn = now; end
    local own = st.t ~= 0 and ctl ~= true and (not s.by_xihdui or #hd.names == 0 or ctl == false or
                                               (st.undrawn ~= nil and now - st.undrawn > 0.3));
    ov.draw(own and text or '', c, s);
    st.overlay = own;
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
    local lines = {};
    if (s.show_pet and st.pet_d ~= nil) then
        local c = (st.job == 9 or st.job == 15) and core.pet_color(st.pet_d, st.my_size, st.pet_size) or core.COLORS.white;
        lines[#lines + 1] = { ('Pet  %s'):fmt(core.text(st.pet_d, s.decimals)), c };
    end
    if (s.show_height and st.t ~= 0) then lines[#lines + 1] = { ('Height  %+.2f'):fmt(st.dh), core.height_color(st.dh) }; end
    if (s.show_abilities and st.t ~= 0) then
        for _, a in ipairs(st.abilities) do
            local in_range = core.ability_in_range(st.d, a.range, st.my_size, st.t_size) and
                             (not s.by_kind or st.target == nil or core.ability_applies(a.targets or 0, st.target));
            lines[#lines + 1] = { a.name, in_range and core.COLORS.green or core.COLORS.white };
        end
    end
    if (#lines == 0) then return; end
    imgui.SetNextWindowBgAlpha(0.35);
    local flags = bit.bor(ImGuiWindowFlags_NoTitleBar, ImGuiWindowFlags_AlwaysAutoResize, ImGuiWindowFlags_NoFocusOnAppearing, ImGuiWindowFlags_NoNav);
    -- (first at 1600, 650, inside a smaller window; then where it is dragged: ImGui keeps it)
    local sw, sh = window_size();
    imgui.SetNextWindowPos({ math.max(0, math.min(1600, sw - 300)), math.max(0, math.min(650, sh - 200)) }, ImGuiCond_FirstUseEver);
    if (imgui.Begin('xirange##xirange_panel', nil, flags)) then
        for _, l in ipairs(lines) do imgui.TextColored(core.rgba(l[2]), l[1]); end
    end
    imgui.End();
end

-- the calibration log: a line for each ranged hit of yours (packet 0x28, category 2: a ranged attack finished)
local calib_path = nil;
local function calib_file()
    if (calib_path == nil) then calib_path = config_dir() .. '\\calib.csv'; end
    return calib_path;
end
local function log_hit(a)
    -- (every message, not only the three the bands come from: a critical or a kill may say another; /xr learn reads the three)
    if (not s.log_hits) then return; end
    local kind = core.RANGED[st.mode] and st.mode or nil;
    if (kind == nil) then return; end
    -- the target's distance now (the hit's target: the current target, as a rule)
    local ent = mm():GetEntity();
    if (st.t == 0 or ent:GetServerId(st.t) ~= a.target) then return; end
    local _, item = equipped(2);
    local f = io.open(calib_file(), 'a');
    if (f == nil) then return; end
    f:write(core.calib_line(kind, item, a.message, math.sqrt(ent:GetDistance(st.t)), st.my_size, ent:GetModelHitboxSize(st.t)), '\n');
    f:close();
end

local function learn()
    local f = io.open(calib_file(), 'r');
    if (f == nil) then say('No ranged hits logged yet. Shoot a few at different distances, then try again.'); return; end
    local lines = {};
    for l in f:lines() do lines[#lines + 1] = l; end
    f:close();
    local r = core.calib_read(lines);
    for _, kind in ipairs({ 'bow', 'xbow', 'gun' }) do
        local k = r[kind];
        if (k) then
            local b = core.bands(kind, s.bands);
            say(('%s: %d hits (less both sizes). Bands now: true %.2f-%.2f, square %.2f-%.2f.'):fmt(core.MODE_NAMES[kind], k.n, b.true_lo, b.true_hi, b.sq_lo, b.sq_hi));
            for _, cls in ipairs({ 'true', 'square', 'normal' }) do
                local c = k[cls];
                if (c) then say(('  %s: %d hits, %.2f to %.2f'):fmt(cls, c.n, c.lo, c.hi)); end
            end
        end
    end
end

-- where the number shows now (/xr status, the Status tab)
local function where()
    if (st.xihdui) then return 'In the Target window, drawn by xihdui.'; end
    if (st.ctl) then return 'Shown by xihdui (its Target window or Network window: none of xirange\'s own).'; end
    if (not s.by_xihdui) then return 'On screen ("Controlled by xihdui" is off).'; end
    return #hd.names > 0 and 'On screen (xihdui loaded, not showing it).' or 'On screen (xihdui not loaded).';
end

-- (out: where each line goes, the chat by default; private: the target's name left out, for /xr report)
local function status(out, private)
    local say = out or say;
    say(('mode %s (%s), job %d/%d, your size %.2f.'):fmt(st.mode, s.mode, st.job, st.sub, st.my_size or 0));
    if (st.t ~= 0) then
        say(('target%s: %.4f yalms, size %.2f, height %+.2f%s.'):fmt(private and '' or (' ' .. (st.t_name or '?')), st.d, st.t_size or 0, st.dh or 0,
            private and '' or (', server id %d'):fmt(st.t_server or 0)));
    else say('no target.'); end
    say(where());
    if (st.target ~= nil) then
        say(('the target is %s%s%s, claim %s.'):fmt(st.target.kind, st.target.dead and ', dead' or '', st.target.foreign and ', claimed by another party' or '',
            ('0x%08X'):fmt(st.t ~= 0 and mm():GetEntity():GetClaimStatus(st.t) or 0)));
    end
    -- (as Ashita gives them, before they are checked: what is wrong when a target is there and none is seen)
    local ok, raw = pcall(function ()
        local t = mm():GetTarget();
        return ('sub-target %s, targets %s and %s'):fmt(tostring(t:GetIsSubTargetActive()), tostring(t:GetTargetIndex(0)), tostring(t:GetTargetIndex(1)));
    end);
    say(('indexes: you %s, pet %s, target %s; %s%s.'):fmt(tostring(st.raw_me), tostring(st.raw_pet), tostring(st.raw_t), tostring(raw),
        st.bad_t ~= nil and ('; last outside the table: %s'):fmt(tostring(st.bad_t)) or ''));
    if (st.err ~= nil) then say(('last error: %s'):fmt((tostring(st.err):gsub('^.*[\\/]', '')))); end
    if (ov.why ~= nil) then say(('the game\'s letters could not be read (%s): the system font stands in.'):fmt(ov.why)); end
    if (st.track ~= nil) then say(('tracked for ximap: entity %d, %.2f yalms.'):fmt(st.track.index, st.track.dist)); end
    say(('%d abilities on the list.'):fmt(#st.abilities));
    if (#st.drops > 0) then
        local d = {};
        for i, v in ipairs(st.drops) do d[i] = v; end
        table.sort(d, function (a, b) return a > b; end);
        local top = {};
        for i = 1, math.min(5, #d) do top[i] = ('%.2f'):fmt(d[i]); end
        say(('targets let go at (largest first): %s'):fmt(table.concat(top, ', ')));
    end
end

-- the game's ROM\119\51.DAT (the letters' sheet), from where Ashita finds the game's files; nil if not found
local function font_dat()
    local res = AshitaCore:GetResourceManager();
    for _, id in ipairs({ 0, 1, 2, 3, 100, 1000 }) do
        local ok, p = pcall(res.GetFilePath, res, id);
        local root = ok and type(p) == 'string' and p:match('^(.*[\\/])[Rr][Oo][Mm][\\/]') or nil;
        if (root ~= nil) then return root .. 'ROM\\119\\51.DAT'; end
    end
    return nil;
end

-- the overlay's first place, while the settings have none (0, 0: a first load, or a character's first login): right
-- of the middle, a third of the way down
local function place()
    if (s.ov_x ~= 0 or s.ov_y ~= 0) then return; end
    local w, h = window_size();
    s.ov_x, s.ov_y = math.floor(w * 0.62), math.floor(h * 0.30);
end

ashita.events.register('load', 'xr_load', function ()
    xiupd.start('petreman/xirange');
    ov.init(gf, font_dat(), config_dir() .. '\\gamefont.png', s.font, prims, fonts);
    place();
    settings.register('settings', 'xr_settings_update', function (n) if (n ~= nil) then s = n; place(); end end);
    say(('xirange %s is on. Type /xr for its settings.'):fmt(addon.version));
    if (ov.why ~= nil) then warn(('The game\'s letters could not be read (%s): a system font shows the number.'):fmt(ov.why)); end
end);

ashita.events.register('unload', 'xr_unload', function ()
    -- (each on its own: one that fails does not keep the others from running)
    for _, f in ipairs({ save, ov.destroy, share.close }) do
        local ok, e = pcall(f);
        if (not ok) then warn(('Unloading: %s'):fmt(tostring(e))); end
    end
end);

ashita.events.register('d3d_present', 'xr_present', function ()
    xiupd.step();
    local now = clock();
    local ok, err = pcall(update, now);
    if (not ok) then st.t, st.d, st.track = 0, 0, nil; end
    local ok2, err2 = pcall(draw, now);
    -- (the first error of a run of them, for the Status tab; gone once a frame goes through)
    local e = (not ok and err) or (not ok2 and err2) or nil;
    st.err = e ~= nil and (st.err or e) or nil;
    panel();
    if (ui.open[1]) then
        if (st.overlay) then drag_handle(); end
        ui.draw({ s = s, st = st, save = save, version = addon.version, core = core, learn = learn, where = where, ov = ov });
    end
end);

ashita.events.register('packet_in', 'xr_packet_in', function (e)
    if (e.id ~= 0x28 or not s.log_hits) then return; end
    local a = core.action(e.data);
    if (a == nil or a.category ~= 2) then return; end
    local p = mm():GetParty();
    if (a.actor ~= p:GetMemberServerId(0)) then return; end
    log_hit(a);
end);

local MODES = 'auto, bow, xbow, gun, magic, ninjutsu or plain';
local function mode_now()
    return s.mode == 'auto' and ('From the job (now %s)'):fmt(core.MODE_NAMES[st.mode] or core.MODE_NAMES.plain) or core.MODE_NAMES[s.mode];
end
local function set_mode(m) s.mode = m; save(); st.mode = resolve_mode(clock()); say(('Colours: %s.'):fmt(mode_now())); end

-- a shown-or-hidden line: 'on', 'off' or 'toggle' set it; nothing shows it (as the rest of the suite does);
-- anything else is answered with what it takes
local function switch(key, name, v)
    if (v == nil) then say(('%s: %s.'):fmt(name, s[key] and 'shown' or 'hidden')); return; end
    if (v ~= 'on' and v ~= 'off' and v ~= 'toggle') then
        say(('%s takes on, off or toggle (now %s).'):fmt(name, s[key] and 'on' or 'off')); return;
    end
    if (v == 'toggle') then s[key] = not s[key]; else s[key] = (v == 'on'); end
    save();
    say(('%s: %s.'):fmt(name, s[key] and 'shown' or 'hidden'));
end

local function set_decimals(n)
    s.decimals = n; save();
    say(('Digits after the point: %d.'):fmt(n));
end

ashita.events.register('command', 'xr_command', function (e)
    local args = e.command:args();
    local name = #args > 0 and args[1]:lower() or '';
    if (name ~= '/xr' and name ~= '/xirange') then return; end
    e.blocked = true;
    local c, v = args[2] and args[2]:lower(), args[3] and args[3]:lower();
    if (xiupd.command({ c, v }, say)) then return; end
    if (c == nil) then ui.open[1] = not ui.open[1];
    elseif (c == 'status') then status();
    elseif (c == 'report') then
        local lines = {};
        status(function (l) lines[#lines + 1] = l; end, true);
        for _, l in ipairs(report.settings(s)) do lines[#lines + 1] = 'setting ' .. l; end
        say(report.run({ name = 'xirange', version = addon.version, dir = addon.path, lines = lines }));
    elseif (c == 'mode') then
        if (v ~= nil and core.MODE_NAMES[v]) then set_mode(v);
        else say(('Colours: %s. /xr mode takes %s.'):fmt(mode_now(), MODES)); end
    elseif (core.MODE_NAMES[c]) then set_mode(c);
    elseif (c == 'pet') then switch('show_pet', "Pet's distance", v);
    elseif (c == 'height') then switch('show_height', 'Height', v);
    elseif (c == 'abilities' or c == 'ja') then switch('show_abilities', 'Abilities', v);
    elseif (c == 'decimals') then
        local n = tonumber(v);
        if (n ~= nil and n == math.floor(n) and n >= 0 and n <= 12) then set_decimals(n);
        else say(('Digits after the point: %d. /xr decimals takes a whole number from 0 to 12.'):fmt(s.decimals)); end
    elseif (c == 'maxdecimal') then set_decimals(s.decimals == 12 and 2 or 12);
    elseif (c == 'learn') then learn();
    else
        say('/xr | status | report | mode <auto|bow|xbow|gun|magic|ninjutsu|plain> | pet | height | abilities | decimals <n> | learn | update [on|off|now]');
    end
end);
