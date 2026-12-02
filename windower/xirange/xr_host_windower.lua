--[[
* xirange - the game as Windower 4 gives it, for xr_app.lua (the host's fields are listed there). Windower's mobs
* carry what Ashita's entity table does: the squared distance (its root taken here), the model's size (the one
* DistancePlus measures with), the height (z, the game's vertical, which runs down: turned round here, so larger
* is higher, as on Ashita), the claimer's id, the pet's index.
--]]

local res = require('resources');
local bit = require('bit');

local H = { name = 'windower' };

-- a mob, read once a frame: Windower makes a whole table of it at each call, and a frame asks for the target's up to
-- three times (H.target, H.valid, H.ent). H.frame (at each frame's start) reads them afresh.
local seen = {};
local function mob(i)
    local m = seen[i];
    if (m == nil) then m = windower.ffxi.get_mob_by_index(i) or false; seen[i] = m; end
    return m or nil;
end
function H.frame() seen = {}; end

-- an entity index inside the game's table, with an entity there the game updates (as on Ashita, whose GetEntity
-- takes only what the game draws, render flag 0x200). Windower lists entities past the game's update range too,
-- their distance and place frozen where they were last seen; valid_target is false for those.
function H.valid(i)
    if (i == nil or i <= 0 or i >= 0x900) then return false; end
    local m = mob(i);
    return m ~= nil and m.valid_target == true;
end

-- the game's spawn flags, as far as the colours go: 0x10 a monster, 0x01 a player (Windower says so in its own terms)
local function flags(m)
    if (not m.is_npc) then return 0x01; end
    if (m.spawn_type == 16) then return 0x10; end
    return 0;
end

function H.ent(i)
    local m = mob(i);
    return { dist = math.sqrt(m.distance or 0), size = m.model_size or 0, name = m.name, server = m.id, hpp = m.hpp or 0,
             flags = flags(m), claim = m.claim_id or 0, up = -(m.z or 0) };
end

function H.ent_name(i) local m = mob(i); return m and m.name; end

function H.player()
    local p = windower.ffxi.get_player();
    if (p == nil) then return nil; end
    return { job = p.main_job_id or 0, sub = p.sub_job_id or 0, level = p.main_job_level or 0 };
end
function H.me() local p = windower.ffxi.get_player(); return p and p.index or 0; end
function H.my_id() local p = windower.ffxi.get_player(); return p and p.id or 0; end
function H.zone() return windower.ffxi.get_info().zone; end
function H.pet(me) local m = mob(me); return m and m.pet_index or 0; end

-- the target: the sub-target while choosing one, else the target
function H.target()
    local t = windower.ffxi.get_mob_by_target('st') or windower.ffxi.get_mob_by_target('t');
    if (t ~= nil and t.index ~= nil) then seen[t.index] = t; end   -- (the same mob H.valid and H.ent read next)
    return t and t.index or 0;
end
function H.raw_target()
    local st, t = windower.ffxi.get_mob_by_target('st'), windower.ffxi.get_mob_by_target('t');
    return ('sub-target %s, target %s'):format(tostring(st and st.index), tostring(t and t.index));
end

-- the party and alliance: their indexes (a set) and server ids
function H.party()
    local party, members, ids = windower.ffxi.get_party() or {}, {}, {};
    for _, k in ipairs({ 'p0', 'p1', 'p2', 'p3', 'p4', 'p5', 'a10', 'a11', 'a12', 'a13', 'a14', 'a15', 'a20', 'a21', 'a22', 'a23', 'a24', 'a25' }) do
        local m = party[k];
        if (m ~= nil) then
            if (m.mob ~= nil) then members[m.mob.index] = true; end
            if (m.id ~= nil) then ids[#ids + 1] = m.id; elseif (m.mob ~= nil) then ids[#ids + 1] = m.mob.id; end
        end
    end
    return members, ids;
end

-- the item in an equipment slot (its resource, its id)
local function equipped(slot)
    local eq = windower.ffxi.get_items('equipment');
    if (eq == nil or eq[slot] == nil or eq[slot] == 0) then return nil; end
    local it = windower.ffxi.get_items(eq[slot .. '_bag'], eq[slot]);
    if (it == nil or it.id == nil or it.id == 0 or it.id == 65535) then return nil; end
    return res.items[it.id], it.id;
end
function H.gear()
    local rw, id = equipped('range');
    local ammo = equipped('ammo');
    return rw and rw.skill or 0, ammo and ammo.en or nil, id;
end

-- Your abilities that act on a target (none that can be used on yourself, even if it can be used on others too), as DistancePlus lists them on Windower: job abilities,
-- pet commands, Blood Pacts, monster abilities, Steps (not Flourishes II). Windower's resources give a range as a
-- step, not yalms: DistancePlus's table turns each step into yalms (DistancePlus 1.3.0.11, Sammeh, BSD licence).
local TYPES = { JobAbility = true, PetCommand = true, BloodPactRage = true, BloodPactWard = true, Monster = true, Step = true };
local RANGE_MULT = { [2] = 1.55, [3] = 1.490909, [4] = 1.44, [5] = 1.377778, [6] = 1.30, [7] = 1.15, [8] = 1.25, [9] = 1.377778,
                     [10] = 1.45, [11] = 1.454545454545455, [12] = 1.666666666666667 };
-- the game's target bits, from Windower's names for them (as xr_core.ability_applies reads them)
local TARGET_BITS = { Self = 0x01, Player = 0x02, Party = 0x04, Ally = 0x08, NPC = 0x10, Enemy = 0x20, Corpse = 0x80 };
function H.abilities()
    local list, have = {}, windower.ffxi.get_abilities() or {};
    for _, id in pairs(have.job_abilities or {}) do   -- (as DistancePlus reads it: the values are the ids)
        local a = res.job_abilities[id];
        if (a ~= nil and TYPES[a.type] and a.en ~= 'Flourishes II' and a.targets ~= nil and not a.targets.Self) then
            local bits = 0;
            for name, b in pairs(TARGET_BITS) do if (a.targets[name]) then bits = bit.bor(bits, b); end end
            local r = a.range or 0;
            list[#list + 1] = { name = a.en, range = r * (RANGE_MULT[r] or 1), targets = bits };
        end
    end
    return list;
end

function H.clock() return os.clock(); end   -- (seconds since the game started: Windows' clock() is the wall clock)

-- xirange's data folder (Windower\addons\xirange\data), made if not there
function H.config_dir()
    local dir = windower.addon_path .. 'data';
    if (not windower.dir_exists(dir)) then windower.create_dir(dir); end
    return dir;
end

-- the game's ROM\119\51.DAT (the letters' sheet); nil if Windower does not say where the game is
function H.font_dat()
    local root = windower.ffxi_path;
    if (type(root) ~= 'string' or root == '') then return nil; end
    if (not root:match('[\\/]$')) then root = root .. '\\'; end
    return root .. 'ROM\\119\\51.DAT';
end

--[[ xirange's own DLL (dll/windower/xr_native.c, beside this file as xirange-<version>-windower.dll): the shared block
* xihdui reads (Local\xirange_<pid>) and the game's loaded modules, for finding xihdui. Windower's Lua has no ffi.
* H.native(version): the module, or nil and why not. --]]
function H.native(version)
    local name = ('xirange-%s-windower.dll'):format(version);
    -- other versions' DLLs (each build has its own name, and installing one leaves the last): deleted, not this one's.
    -- One the game still holds (loaded by an earlier version) fails to delete and goes at a later load.
    for _, f in ipairs(windower.get_dir ~= nil and windower.get_dir(windower.addon_path) or {}) do
        local l = f:lower();
        if (l ~= name:lower() and l:match('^xirange%-[%d%.]+%-windower%.dll$')) then os.remove(windower.addon_path .. f); end
    end
    local path = windower.addon_path .. name;
    local open, why = package.loadlib(path, 'luaopen_xirange');
    if (open == nil) then return nil, tostring(why); end
    local ok, n = pcall(open);
    if (not ok or type(n) ~= 'table') then return nil, tostring(n); end
    return n;
end

-- what xr_xihdui.lua asks (the system layer) and xr_app.lua writes (the shared block), from the module
function H.attach(n, hd)
    hd.use({
        count = n.count,
        modules = n.modules,
        proc = function (h, name)
            local p = n.proc(h, name);
            return p ~= nil and function () return n.call(p, name); end or nil;   -- (nil once its DLL is gone)
        end,
    });
    H.hd = hd;
    H.share = {
        write = function (t, flags) return n.share_write(t.index, t.dist, t.argb, t.text, flags); end,
        close = n.share_close,
    };
end

return H;
