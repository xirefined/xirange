--[[
* xirange - the addon itself, the same on Ashita and Windower: what is known each frame (you, your target, your pet),
* the colour, whether xirange draws the number or xihdui does, the pet, height and ability lines, /xr status, the
* calibration log, the commands. It reads the game through `host` (xr_host_ashita.lua, xr_host_windower.lua), which
* gives plain numbers; it draws nothing itself. No loader calls here.
*
* host: name ('ashita' or 'windower'); version (this build's: the entry's, which the installer stamps);
* say(msg); save(); clock() (seconds); config_dir() (made); player() (job, sub,
* level; nil when not in); me() (your index, 0 when none); zone(); my_id() (your server id); target() (the target's
* index; the sub-target's while you choose one, on both loaders: what you are about to use); valid(i) (an entity there, inside the game's
* table); ent(i) ({ dist, size, server, hpp, flags, claim, up }: up is the height, larger is higher; flags as
* the game's spawn flags, 0x10 a monster, 0x01 a player); ent_name(i); pet(me) (its index, 0); party() ({ index = true },
* { server ids }); gear() (the ranged weapon's skill, the ammunition's name, the weapon's item id); abilities() ({ name,
* range (yalms), targets (the game's bits) }); claim_text(i) (for status). Optional: share ({ write }:
* the block other addons read), hd ({ names, showing(now), controls(now) }: xihdui), frame() (called as each frame
* begins), dist(i) and up(i) (those of ent(i) alone, where that costs less). Each call into the loader costs a few microseconds, so a frame makes as few as it can: what changes seldom
* is looked at 4 times a second (slow, below).
--]]

local core = require 'xr_core';
local S    = require 'xr_settings';

local app = {};

-- A line with every path in it cut to its last part, a file's name ('xr_app.lua:118: ...'): a caught Lua error starts
-- with its file's path, which can hold the Windows user's name, and a DLL that did not load is named by its path. Lua
-- 5.1 cuts a long one from the front ('...me\addons\xirange\xr_app.lua'). Windower's report goes through this (plain
-- Lua 5.1); Ashita's through the suite's xireport.scrub. (xikeys' xk_app.scrub, the same.)
local HEADS = { '%a:[\\/]', '\\\\', '%.%.%.' };   -- (a drive, a share, Lua's cut-down path)
function app.scrub(s)
    s = tostring(s);
    local out, at = {}, 1;
    while true do
        local i, j;
        for _, h in ipairs(HEADS) do
            local a, b = s:find(h, at);
            if (a ~= nil and (i == nil or a < i)) then i, j = a, b; end
        end
        if (i == nil) then break; end
        -- (its folders, spaces allowed, up to what a path cannot hold; then its last part)
        local e, dirs = j, 0;
        while true do
            local _, n = s:find('^[^\\/:*?"<>|\'\n;,]*[\\/]', e + 1);
            if (n == nil) then break; end
            e, dirs = n, dirs + 1;
        end
        local _, n = s:find('^[^\\/:*?"<>|\'\n;,%s]*', e + 1);
        if (dirs == 0 and s:sub(i, j) == '...') then      -- (three dots, not a path)
            out[#out + 1] = s:sub(at, j); at = j + 1;
        else
            local last = s:sub(e + 1, n);
            out[#out + 1] = s:sub(at, i - 1) .. (last ~= '' and last or '<path>'); at = n + 1;
        end
    end
    out[#out + 1] = s:sub(at);
    return table.concat(out);
end

function app.new(host, s)
    local A = { host = host, s = s };
    local st = { mode = 'plain', job = 0, sub = 0, level = 0, xihdui = false, d = 0, abilities = {}, scan_at = nil, pet_idx = 0,
                 drops = {}, last_t = 0, last_d = 0 };
    A.st = st;
    local say = function (m) host.say(m); end
    local CMD = host.name == 'windower' and '//xr' or '/xr';   -- (the command as you type it there, in what xirange says)
    local hd = host.hd or { names = {}, showing = function () return false; end, controls = function () return nil; end };
    A.hd = hd;

    -- the mode now: only RNG's (main, or support under a job with no mode) goes by its gear, looked at twice a second
    local function resolve_mode(now)
        if (A.s.mode ~= 'auto') then return A.s.mode; end
        if (not core.auto_needs_gear(st.job, st.sub)) then return core.auto_mode(st.job, 0, nil, st.sub); end
        if (st.gear_at == nil or now >= st.gear_at) then
            local skill, ammo = host.gear();
            st.rw_skill, st.ammo, st.gear_at = skill or 0, ammo, now + 0.5;
        end
        return core.auto_mode(st.job, st.rw_skill, st.ammo, st.sub);
    end
    A.resolve_mode = resolve_mode;

    local function scan_abilities()
        local list = host.abilities();
        table.sort(list, function (x, y) return x.name < y.name; end);
        st.abilities = list;
    end

    -- the pet's distance and size (none for DRG's wyvern, as in DistancePlus)
    local function read_pet()
        local pe = st.pet_idx ~= 0 and host.valid(st.pet_idx) and host.ent(st.pet_idx) or nil;
        st.pet_d, st.pet_size = pe and st.job ~= 14 and pe.dist or nil, pe and pe.size or 0;
    end

    --[[ What changes seldom (your job, your index and size, your pet's index, the party): looked at 4 times a
    * second, not each frame. Each look is a call into the game's data (on Windower, a whole table made of it), and
    * these were most of xirange's work in a frame. --]]
    local SLOW = 0.25;
    local function slow(now)
        local p = host.player();
        local job, sub, lv = p and p.job or 0, p and p.sub or 0, p and p.level or 0;
        if (job ~= st.job or sub ~= st.sub or lv ~= st.level) then
            st.job, st.sub, st.level = job, sub, lv;
            st.scan_at = now + 2;                   -- (the game sends the new job's abilities a little after the job)
            st.gear_at = nil;
        end
        st.me = host.me();
        st.raw_me = st.me;
        if (st.me >= 0x900) then st.me = 0; end
        local me = st.me ~= 0 and host.valid(st.me) and host.ent(st.me) or nil;
        st.my_size, st.my_up = me and me.size or 0, me and me.up or nil;
        -- the pet; pet commands change with it
        local pet = st.me ~= 0 and host.pet(st.me) or 0;
        st.raw_pet = pet;
        if (not host.valid(pet)) then pet = 0; end
        if (pet ~= st.pet_idx) then st.pet_idx = pet; st.scan_at = st.scan_at or now + 1; end
        read_pet();
        st.members, st.ids = host.party();
    end

    local tgt, out = {}, {};                        -- (st.target and what is shared, refilled each frame)

    -- each frame: what is known, refreshed
    function A.update(now)
        if (host.frame) then host.frame(); end
        -- (a clock gone back, as after a reload of the loader's clock: at once)
        if (st.slow_at == nil or now >= st.slow_at or now < st.slow_at - SLOW) then st.slow_at = now + SLOW; slow(now);
        elseif (A.s.show_pet and st.pet_idx ~= 0) then read_pet(); end   -- (its line, each frame while it shows)
        st.mode = resolve_mode(now);
        if (st.scan_at ~= nil and now >= st.scan_at) then
            st.scan_at = nil;
            if (not pcall(scan_abilities)) then st.scan_at = now + 5; end   -- (failed: tried again a little later)
        end
        local t = host.target();
        st.raw_t = t;
        if (t >= 0x900) then st.bad_t = t; end
        if (not host.valid(t)) then t = 0; end
        -- a target let go, still there: how far it was (the largest of these: one the game let go of itself, out of
        -- reach; see /xr status). The same one (its index not taken by another), alive, in the same zone: not one that
        -- died, despawned or was left behind.
        if (t == 0 and st.last_t ~= 0 and host.valid(st.last_t)) then
            local o = host.ent(st.last_t);
            if (o.server == st.last_server and o.hpp > 0 and host.zone() == st.last_zone) then
                table.insert(st.drops, 1, st.last_d);
                if (#st.drops > 20) then table.remove(st.drops); end
            end
        end
        st.t = t;
        if (t == 0) then st.d, st.last_t, st.target = 0, 0, nil; return; end
        -- the target: its distance each frame; the rest (size, kind, HP, claim) when it is new and 4 times a second,
        -- where the host can read the distance alone (Ashita: a call into it for each)
        local height = A.s.show_height;
        if (host.dist == nil or t ~= st.last_t or st.t_at == nil or now >= st.t_at or now < st.t_at - SLOW) then
            st.t_at = now + SLOW;
            local e = host.ent(t);
            st.d, st.t_up = e.dist, e.up;
            st.t_size = e.size;
            st.t_server = e.server;
            local kind = core.kind(e.flags, st.members ~= nil and st.members[t] == true, t);
            tgt.kind, tgt.dead, tgt.foreign = kind, e.hpp == 0, kind == 'mob' and core.foreign_claim(e.claim, st.ids or {});
            st.t_kind = kind;
        else
            st.d = host.dist(t);
            if (height) then st.t_up = host.up(t); end
        end
        st.target = tgt;
        -- the height: yours read each frame only while its line shows (else as of the last slow look)
        local my_up = st.my_up;
        if (height and st.me ~= 0 and host.valid(st.me)) then my_up = host.up and host.up(st.me) or host.ent(st.me).up; end
        st.dh = my_up ~= nil and (st.t_up - my_up) or 0;
        -- a new target: its name and zone (looked at once, not each frame)
        if (t ~= st.last_t or st.t_server ~= st.last_server) then
            st.t_name = host.ent_name(t);
            st.last_zone = host.zone();
        end
        st.last_t, st.last_d, st.last_server = t, st.d, st.t_server;
    end

    --[[ This frame's number: the text, its colour and whether xirange draws it (false: xihdui does, or no target).
    * Shared with other addons as it is. --]]
    function A.decide(now)
        local s = A.s;
        local c = (not s.by_kind or (st.target ~= nil and core.applies(st.mode, st.target))) and core.color(st.mode, st.d, st.my_size or 0, st.t_size or 0, s.bands)
            or core.COLORS.white;
        st.color = c;
        local text = st.t ~= 0 and core.text(st.d, s.decimals) or '';
        if (host.share) then
            out.index, out.dist, out.argb, out.text = st.t, st.d, c, text;
            host.share.write(out, s.by_xihdui and 1 or 0);
        end
        -- xihdui asked each frame while there is a target; with none, nothing is drawn either way: once a second (for
        -- /xr status)
        if (not s.by_xihdui) then st.xihdui, st.ctl_v, st.hd_at = false, false, nil;
        elseif (st.t ~= 0 or st.hd_at == nil or now >= st.hd_at or now < st.hd_at - 1) then
            st.hd_at = now + 1;
            st.xihdui = hd.showing(now);
            -- xihdui showing the distance at all ("Controlled by xihdui", and xihdui says it shows it): none of
            -- xirange's own, ever, whatever window is on screen (an xihdui before 0.14.14 cannot say (nil): then as
            -- below, by what it drew)
            st.ctl_v = hd.controls(now);
        end
        local ctl = st.ctl_v;
        st.ctl = ctl == true;
        -- (xihdui draws a new target's from the frame after: the overlay waits a moment before standing in)
        if (st.xihdui or st.t == 0) then st.undrawn = nil; elseif (st.undrawn == nil) then st.undrawn = now; end
        local own = st.t ~= 0 and ctl ~= true and (not s.by_xihdui or #hd.names == 0 or ctl == false or
                                                   (st.undrawn ~= nil and now - st.undrawn > 0.3));
        st.overlay = own;
        return own and text or '', c;
    end

    -- the pet, height and ability lines (each when on): { text, argb }
    function A.panel_lines()
        local s, lines = A.s, {};
        if (s.show_pet and st.pet_d ~= nil) then
            local c = (st.job == 9 or st.job == 15) and core.pet_color(st.pet_d, st.my_size, st.pet_size) or core.COLORS.white;
            lines[#lines + 1] = { ('Pet  %s'):format(core.text(st.pet_d, s.decimals)), c };
        end
        if (s.show_height and st.t ~= 0) then lines[#lines + 1] = { 'Height  ' .. core.height_text(st.dh), core.height_color(st.dh) }; end
        if (s.show_abilities and st.t ~= 0) then
            for _, a in ipairs(st.abilities) do
                local in_range = core.ability_in_range(st.d, a.range, st.my_size, st.t_size) and
                                 (not s.by_kind or st.target == nil or core.ability_applies(a.targets or 0, st.target));
                lines[#lines + 1] = { a.name, in_range and core.COLORS.green or core.COLORS.white };
            end
        end
        return lines;
    end

    -- the calibration log: a line for each ranged hit of yours (packet 0x28, category 2: a ranged attack finished)
    local function calib_file() return host.config_dir() .. '/calib.csv'; end
    function A.packet(id, data)
        if (id ~= 0x28 or not A.s.log_hits) then return; end
        local a = core.action(data);
        if (a == nil or a.category ~= 2 or a.actor ~= host.my_id()) then return; end
        -- (every message, not only the three the bands come from: a critical or a kill may say another; /xr learn reads the three)
        local kind = core.RANGED[st.mode] and st.mode or nil;
        if (kind == nil or st.t == 0 or not host.valid(st.t)) then return; end
        -- the target's distance now (the hit's target: the current target, as a rule)
        local e = host.ent(st.t);
        if (e.server ~= a.target) then return; end
        local _, _, item = host.gear();
        local f = io.open(calib_file(), 'a');
        if (f == nil) then return; end
        f:write(core.calib_line(kind, item, a.message, e.dist, st.my_size, e.size), '\n');
        f:close();
    end

    function A.learn()
        local f = io.open(calib_file(), 'r');
        if (f == nil) then say('No ranged hits logged yet. Shoot a few at different distances, then try again.'); return; end
        local lines = {};
        for l in f:lines() do lines[#lines + 1] = l; end
        f:close();
        local r = core.calib_read(lines);
        for _, kind in ipairs({ 'bow', 'xbow', 'gun' }) do
            local k = r[kind];
            if (k) then
                local b = core.bands(kind, A.s.bands);
                say(('%s: %d hits (less both sizes). Bands now: true %.2f-%.2f, square %.2f-%.2f.'):format(core.MODE_NAMES[kind], k.n, b.true_lo, b.true_hi, b.sq_lo, b.sq_hi));
                for _, cls in ipairs({ 'true', 'square', 'normal' }) do
                    local c = k[cls];
                    if (c) then say(('  %s: %d hits, %.2f to %.2f'):format(cls, c.n, c.lo, c.hi)); end
                end
            end
        end
    end

    -- where the number shows now (/xr status, the Status tab)
    function A.where()
        if (st.xihdui) then return 'In the Target window, drawn by xihdui.'; end
        if (st.ctl) then return 'Shown by xihdui (its Target window or Network window: none of xirange\'s own).'; end
        if (not A.s.by_xihdui) then return 'On screen ("Controlled by xihdui" is off).'; end
        -- (an unloaded xihdui's DLL stays in the game, so "found" is all that can be said: off, or unloaded)
        return #hd.names > 0 and 'On screen (xihdui not showing it: its setting off, or unloaded).' or 'On screen (xihdui not found).';
    end

    -- (the loader's load event: when this build started, for /xr status)
    function A.load() st.loaded_at = os.date('%H:%M:%S'); end

    --[[ /xr status: the build line, then at most 5 short lines a player needs (the target and its distance, where the
    * number shows, what isn't working); with all (/xr status all, and the report) the rest after them, for a bug
    * report: sizes, claim, indexes, the abilities, targets let go. out: where each line goes, the chat by default;
    * private: the target's name and id left out (the report); extra(say, all): the loader's own lines, its short
    * ones without all, its details with all. --]]
    function A.status(out, private, extra, all)
        local say = out or say;
        -- (the build running, and since when: a picture or video of a fix is of the build that has it)
        say(('xirange %s running, loaded at %s.'):format(tostring(host.version or '?'), st.loaded_at or '?'));
        if (st.t ~= 0) then say(private and ('Target: %.2f yalms.'):format(st.d) or ('Target: %s, %.2f yalms.'):format(st.t_name or '?', st.d));
        else say('No target.'); end
        say(A.where());
        if (extra) then extra(say, false); end
        if (st.err ~= nil) then say(("Couldn't update the number: an error each frame. %s status all says which."):format(CMD)); end
        if (not all) then return; end
        say(('mode %s (%s), job %d/%d, your size %.2f.'):format(st.mode, A.s.mode, st.job, st.sub, st.my_size or 0));
        if (st.t ~= 0) then
            say(('target%s: %.4f yalms, size %.2f, height %s%s.'):format(private and '' or (' ' .. (st.t_name or '?')), st.d, st.t_size or 0, core.height_text(st.dh or 0),
                private and '' or (', server id %d'):format(st.t_server or 0)));
        else say('no target.'); end
        say(A.where());
        if (st.target ~= nil) then
            say(('the target is %s%s%s, claim %s.'):format(st.target.kind, st.target.dead and ', dead' or '', st.target.foreign and ', claimed by another party' or '',
                ('0x%08X'):format(st.t ~= 0 and host.valid(st.t) and host.ent(st.t).claim or 0)));
        end
        -- (as the loader gives them, before they are checked: what is wrong when a target is there and none is seen)
        local ok, raw = pcall(host.raw_target or function () return 'n/a'; end);
        say(('indexes: you %s, pet %s, target %s; %s%s.'):format(tostring(st.raw_me), tostring(st.raw_pet), tostring(st.raw_t), tostring(raw),
            st.bad_t ~= nil and ('; last outside the table: %s'):format(tostring(st.bad_t)) or ''));
        if (st.err ~= nil) then say(('last error: %s'):format((tostring(st.err):gsub('^.*[\\/]', '')))); end
        if (extra) then extra(say, true); end
        say(('%d %s on the list.'):format(#st.abilities, #st.abilities == 1 and 'ability' or 'abilities'));
        if (#st.drops > 0) then
            local d = {};
            for i, v in ipairs(st.drops) do d[i] = v; end
            table.sort(d, function (a, b) return a > b; end);
            local top = {};
            for i = 1, math.min(5, #d) do top[i] = ('%.2f'):format(d[i]); end
            say(('targets let go at (largest first): %s'):format(table.concat(top, ', ')));
        end
    end

    local MODES = 'auto, bow, xbow, gun, magic, ninjutsu or plain';
    local function mode_now()
        return A.s.mode == 'auto' and ('From the job (now %s)'):format(core.MODE_NAMES[st.mode] or core.MODE_NAMES.plain) or core.MODE_NAMES[A.s.mode];
    end
    local function set_mode(m) A.s.mode = m; host.save(); st.mode = resolve_mode(host.clock()); say(('Colours: %s.'):format(mode_now())); end

    -- a shown-or-hidden line: 'on', 'off' or 'toggle' set it; nothing shows it (as the rest of the suite does);
    -- anything else is answered with what it takes
    local function switch(key, name, v)
        local s = A.s;
        if (v == nil) then say(('%s: %s.'):format(name, s[key] and 'shown' or 'hidden')); return; end
        if (v ~= 'on' and v ~= 'off' and v ~= 'toggle') then
            say(('%s takes on, off or toggle (now %s).'):format(name, s[key] and 'on' or 'off')); return;
        end
        if (v == 'toggle') then s[key] = not s[key]; else s[key] = (v == 'on'); end
        host.save();
        say(('%s: %s.'):format(name, s[key] and 'shown' or 'hidden'));
    end

    local function set_decimals(n)
        A.s.decimals = n; host.save();
        say(('Digits after the point: %d.'):format(n));
    end

    -- /xr set, get, list, reset: every setting (xr_settings.lua), on either loader
    local function settings_cmd(c, key, rest)
        if (c == 'list') then
            local group = key;
            if (group ~= nil) then
                local ok = false;
                for _, g in ipairs(S.GROUPS) do if (g == group) then ok = true; end end
                if (not ok) then say(('%s list takes a group: %s, or nothing for all.'):format(CMD, table.concat(S.GROUPS, ', '))); return; end
            end
            for _, g in ipairs(S.GROUPS) do
                if (group == nil or group == g) then
                    local es = S.entries(host.name, g);
                    if (#es > 0) then
                        local parts = {};
                        for _, e in ipairs(es) do parts[#parts + 1] = ('%s %s'):format(e.key, S.show(e, S.get(A.s, e))); end
                        say(('%s: %s'):format(g, table.concat(parts, ', ')));
                    end
                end
            end
            say(('%s set <name> <value> sets one; %s get <name> says what it does and takes.'):format(CMD, CMD));
            return;
        end
        if (c == 'reset' and key == 'all') then        -- (every setting back to its default)
            for _, e in ipairs(S.entries(host.name)) do S.reset(A.s, e); end
            host.save();
            st.mode = resolve_mode(host.clock());
            if (A.changed) then for _, e in ipairs(S.entries(host.name)) do A.changed(e); end end
            say('Every setting is back to its default.');
            return;
        end
        local e = S.find(key, host.name);
        if (e == nil) then
            say(key == nil and ('%s %s takes a setting\'s name. %s list shows them.'):format(CMD, c, CMD)
                or ('No setting named %s. %s list shows them.'):format(key, CMD));
            return;
        end
        if (c == 'get') then
            say(('%s: %s. %s It takes %s; the default is %s.'):format(e.key, S.show(e, S.get(A.s, e)), e.help, S.takes(e), S.show(e, e.default)));
        elseif (c == 'reset') then
            S.reset(A.s, e); host.save();
            say(('%s: %s (the default).'):format(e.key, S.show(e, S.get(A.s, e))));
        else
            local v, takes = S.set(A.s, e, rest);
            if (v == nil) then say(('%s takes %s (now %s).'):format(e.key, takes, S.show(e, S.get(A.s, e)))); return; end
            host.save();
            if (e.key == 'mode') then st.mode = resolve_mode(host.clock()); end
            say(('%s: %s.'):format(e.key, S.show(e, S.get(A.s, e))));
        end
        if (A.changed) then A.changed(e); end
    end

    --[[ /xr <c> <v> (lower case; rest: what follows c as typed, for a name with spaces). Returns false for one it
    * does not know (the loader then says the list). --]]
    function A.command(c, v, rest)
        if (c == 'status') then A.status(nil, false, nil, v == 'all');
        elseif (c == 'set' or c == 'get' or c == 'list' or c == 'reset') then
            local key, val = (rest or ''):match('^(%S*)%s*(.-)%s*$');
            settings_cmd(c, key ~= '' and key:lower() or nil, val ~= '' and val or nil);
        elseif (c == 'mode') then
            if (v ~= nil and core.MODE_NAMES[v]) then set_mode(v);
            else say(('Colours: %s. %s mode takes %s.'):format(mode_now(), CMD, MODES)); end
        elseif (core.MODE_NAMES[c]) then set_mode(c);
        elseif (c == 'pet') then switch('show_pet', "Pet's distance", v);
        elseif (c == 'height') then switch('show_height', 'Height', v);
        elseif (c == 'abilities' or c == 'ja') then switch('show_abilities', 'Abilities', v);
        elseif (c == 'decimals') then
            local n = tonumber(v);
            if (n ~= nil and n == math.floor(n) and n >= 0 and n <= 12) then set_decimals(n);
            else say(('Digits after the point: %d. %s decimals takes a whole number from 0 to 12.'):format(A.s.decimals, CMD)); end
        elseif (c == 'maxdecimal') then set_decimals(A.s.decimals == 12 and 2 or 12);
        elseif (c == 'learn') then A.learn();
        else return false; end
        return true;
    end

    return A;
end

return app;
