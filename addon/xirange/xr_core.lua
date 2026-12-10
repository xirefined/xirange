--[[
* xirange - the numbers and rules: colour modes, ranged bands, the mode picked from the job, the ability list's test,
* and the calibration log read back. No Ashita calls here (tests\test_core.lua runs it under plain LuaJIT).
*
* Every distance is the game's own (the entity's distance, centre to centre, in yalms). A range check adds both
* model sizes to the range: you and the target (as DistancePlus does; see TECHNICAL.md, "Where the numbers come from").
--]]

local bit = require 'bit';

local core = {};

-- the colour modes, in the order the settings window lists them
core.MODES = { 'auto', 'bow', 'xbow', 'gun', 'magic', 'ninjutsu', 'plain' };
core.MODE_NAMES = { auto = 'From the job', bow = 'Bow', xbow = 'Crossbow', gun = 'Gun', magic = 'Magic', ninjutsu = 'Ninjutsu', plain = 'Plain' };

-- Ranged bands (yalms, before the model sizes are added): True Shot ("strikes true", the game's !!) inside true_lo..
-- true_hi, Square Shot ("hits squarely", !) inside sq_lo..sq_hi. From DistancePlus 1.3.0.11 (Sammeh, BSD licence).
core.RANGED = {
    bow  = { true_lo = 6.02,   true_hi = 9.5199, sq_lo = 4.62,   sq_hi = 14.5199 },
    xbow = { true_lo = 5.0007, true_hi = 8.3999, sq_lo = 3.6199, sq_hi = 11.7199 },
    gun  = { true_lo = 3.0209, true_hi = 4.3189, sq_lo = 2.2219, sq_hi = 6.8199 },
};
core.RANGED_MAX = 25;          -- a ranged attack's reach (not offset by sizes)
core.MAGIC      = 20;          -- casting range
core.NINJUTSU   = 16.1;        -- ninjutsu's casting range
core.PET        = 4;           -- a pet command's reach (BST, SMN)
core.HEIGHT_UP, core.HEIGHT_DOWN = 8.5, -7.5;   -- far enough above or below to be out of a ground area's reach
core.BIG_PET    = 1.6;         -- a model larger than this: 0.1 more reach (pets, ranged bands)
core.BIG_MOB    = 2.0;         -- a target larger than this: 0.1 more casting range

-- colours (ARGB)
core.COLORS = {
    white = 0xFFFFFFFF, blue = 0xFF5AA0FF, green = 0xFF50E050, yellow = 0xFFF0E040, red = 0xFFFF5050,
};
local C = core.COLORS;
local CLASS_COLOR = { ['true'] = C.blue, square = C.green, normal = C.yellow, out = C.white };
core.CLASS_COLOR = CLASS_COLOR;

-- the bands for a weapon kind: the user's own (calibrated) where set, else the defaults
function core.bands(kind, own)
    local d = core.RANGED[kind];
    if (d == nil) then return nil; end
    local o = own and own[kind];
    if (o == nil) then return d; end
    return { true_lo = o.true_lo or d.true_lo, true_hi = o.true_hi or d.true_hi, sq_lo = o.sq_lo or d.sq_lo, sq_hi = o.sq_hi or d.sq_hi };
end

-- what a ranged attack at distance d does: 'true', 'square', 'normal' (in reach) or 'out'
function core.ranged_class(d, b, my_size, t_size)
    local off = my_size + t_size + (t_size > core.BIG_PET and 0.1 or 0);
    if (d >= b.true_lo + off and d <= b.true_hi + off) then return 'true'; end
    if (d >= b.sq_lo + off and d <= b.sq_hi + off) then return 'square'; end
    if (d < core.RANGED_MAX) then return 'normal'; end
    return 'out';
end

-- in casting range (magic: 20, ninjutsu: 16.1; a target over 2.0 big: 0.1 more)
function core.cast_in_range(d, range, my_size, t_size)
    return d < range + (t_size > core.BIG_MOB and 0.1 or 0) + my_size + t_size;
end

-- the distance's colour in a mode (d 0: no distance, white)
function core.color(mode, d, my_size, t_size, own)
    if (d == nil or d <= 0) then return C.white; end
    local b = core.bands(mode, own);
    if (b) then return CLASS_COLOR[core.ranged_class(d, b, my_size, t_size)]; end
    if (mode == 'magic') then return core.cast_in_range(d, core.MAGIC, my_size, t_size) and C.green or C.white; end
    if (mode == 'ninjutsu') then return core.cast_in_range(d, core.NINJUTSU, my_size, t_size) and C.green or C.white; end
    return C.white;
end

--[[ What is targeted, for the colours: o.kind is 'mob' (a monster, a monster's pet too), 'pc' (a player or a party
* member, trusts too), 'pet' (a player's pet: entities 0x700 and up, not a monster) or 'other' (an NPC, a door, a ???
* spot); o.dead (at 0 HP); o.foreign (a monster another party or alliance has claimed: you cannot act on it). --]]
function core.kind(flags, in_party, index)
    if (bit.band(flags or 0, 0x10) ~= 0) then return 'mob'; end
    if (in_party or bit.band(flags or 0, 0x01) ~= 0) then return 'pc'; end
    if ((index or 0) >= 0x700) then return 'pet'; end
    return 'other';
end

-- whether a mode's colours apply: ranged attacks and ninjutsu act on monsters, magic on monsters, players and pets (a
-- cure; Raise on a dead player); none on a dead monster or another party's claimed one
function core.applies(mode, o)
    if (o.kind == 'mob') then return not o.dead and not o.foreign; end
    if (mode ~= 'magic') then return false; end
    return o.kind == 'pc' or (o.kind == 'pet' and not o.dead);
end

-- whether an ability (its valid targets, the game's bits: 0x02 player, 0x04 party, 0x08 alliance, 0x10 NPC, 0x20
-- enemy, 0x80 the dead) can be used on the target
function core.ability_applies(targets, o)
    if (o.foreign) then return false; end
    if (o.dead and bit.band(targets, 0x80) == 0) then return false; end
    if (o.kind == 'mob') then return bit.band(targets, 0x20) ~= 0; end
    if (o.kind == 'pc') then return bit.band(targets, 0x0E) ~= 0; end
    if (o.kind == 'other') then return bit.band(targets, 0x10) ~= 0; end
    return false;
end

-- whether a claim (an entity's claim status, the claimer's server id) is another party's: ids, your party's and
-- alliance's server ids (the claim's low 16 bits matched too: the game keeps only those in some cases)
function core.foreign_claim(claim, ids)
    if (claim == nil or claim == 0) then return false; end
    for _, id in ipairs(ids) do
        if (claim == id or bit.band(claim, 0xFFFF) == bit.band(id, 0xFFFF)) then return false; end
    end
    return true;
end

-- the mode for the ranged weapon (skill 25 archery: bow; 26 marksmanship: crossbow with bolts, else gun), nil for none
local function by_gear(ranged_skill, ammo_name)
    if (ranged_skill == 25) then return 'bow'; end
    if (ranged_skill == 26) then return (ammo_name ~= nil and ammo_name:find('Bolt') ~= nil) and 'xbow' or 'gun'; end
    return nil;
end

-- the mode for a job (main job id), as DistancePlus picks it (WHM, BLM, RDM, BRD, SCH, GEO magic; COR gun; NIN
-- ninjutsu); RNG's from the ranged weapon. DistancePlus stops there; here a main job with no mode of its own takes
-- the support job's (sub: mage magic, NIN ninjutsu, RNG or COR from the ranged weapon)
local MAGE = { [3] = true, [4] = true, [5] = true, [10] = true, [20] = true, [21] = true };
function core.auto_mode(job, ranged_skill, ammo_name, sub)
    if (MAGE[job]) then return 'magic'; end
    if (job == 17) then return 'gun'; end
    if (job == 13) then return 'ninjutsu'; end
    if (job == 11 and by_gear(ranged_skill, ammo_name)) then return by_gear(ranged_skill, ammo_name); end
    if (MAGE[sub]) then return 'magic'; end
    if (sub == 13) then return 'ninjutsu'; end
    if (sub == 11 or sub == 17) then return by_gear(ranged_skill, ammo_name) or 'plain'; end
    return 'plain';
end

-- true if the auto mode for these jobs goes by the ranged weapon (the gear needs reading)
function core.auto_needs_gear(job, sub)
    return job == 11 or (core.auto_mode(job, 0, nil, sub) == 'plain' and (sub == 11 or sub == 17));
end

-- the pet's distance colour: green within a command's reach (BST, SMN), else white
function core.pet_color(d, my_size, pet_size)
    local reach = core.PET + my_size + pet_size + (pet_size > core.BIG_PET and 0.1 or 0);
    return d < reach and C.green or C.white;
end

-- the height difference's colour: green far enough above or below, red within a ground area's reach
function core.height_color(dh)
    return (dh >= core.HEIGHT_UP or dh <= core.HEIGHT_DOWN) and C.green or C.red;
end

-- the height difference as shown, signed to two places: a hair below level reads +0.00, not -0.00
function core.height_text(dh)
    local r = math.floor(dh * 100 + 0.5) / 100;
    if (r == 0) then r = 0; end   -- (-0 is 0 too: made plain 0, which prints unsigned)
    return ('%+.2f'):format(r);
end

-- an ability in reach of the target: its range (the game's own, from Ashita's resources) plus both sizes
function core.ability_in_range(d, range, my_size, t_size)
    return d > 0 and d < range + my_size + t_size;
end

-- the distance as text: 0 to 12 decimals (2 if not given; 12 is the test mode)
function core.text(d, decimals) return ('%.' .. (decimals or 2) .. 'f'):format(d); end

-- a number as /xr status writes it: to `places` (2 by default), with no trailing zeros (2, 1.5, 1.25)
function core.num(x, places)
    local t = ('%.' .. (places or 2) .. 'f'):format(x or 0);
    if (t:find('.', 1, true)) then t = t:gsub('0+$', ''):gsub('%.$', ''); end
    if (t == '-0') then t = '0'; end
    return t;
end

-- a colour as the numbers ImGui takes (r, g, b, a in 0..1)
function core.rgba(c)
    return { bit.band(bit.rshift(c, 16), 255) / 255, bit.band(bit.rshift(c, 8), 255) / 255, bit.band(c, 255) / 255, bit.band(bit.rshift(c, 24), 255) / 255 };
end

--[[ Calibration: each ranged hit of yours, with what the game said of it, is logged (calib.csv, one line a hit):
*   weapon kind, item id, message (352 hit, 576 squarely, 577 strikes true), distance, your size, the target's size
* Read back, each kind's hits give the edges seen: for each class, the smallest and largest distance less both sizes
* (and the 0.1 of a big target), the numbers the bands are made of. --]]
core.MSG_CLASS = { [352] = 'normal', [576] = 'square', [577] = 'true' };

function core.calib_line(kind, item, msg, d, my_size, t_size)
    return ('%s,%d,%d,%.4f,%.4f,%.4f'):format(kind, item or 0, msg, d, my_size, t_size);
end

function core.calib_read(lines)
    local out = {};
    for _, l in ipairs(lines) do
        local kind, item, msg, d, ms, ts = l:match('^(%w+),(%d+),(%d+),([%d%.%-]+),([%d%.%-]+),([%d%.%-]+)');
        local cls = kind and core.MSG_CLASS[tonumber(msg)];
        if (cls) then
            ms, ts = tonumber(ms), tonumber(ts);
            local e = tonumber(d) - ms - ts - (ts > core.BIG_PET and 0.1 or 0);
            local k = out[kind] or { n = 0 };
            out[kind] = k;
            local c = k[cls] or { n = 0, lo = math.huge, hi = -math.huge };
            k[cls] = c;
            c.n = c.n + 1; c.lo = math.min(c.lo, e); c.hi = math.max(c.hi, e);
            k.n = k.n + 1;
        end
    end
    return out;
end

-- Bits of a packet (a Lua string), LSB first, as FFXI packs its action packets
function core.bits(s, pos, n)
    local v = 0;
    for i = 0, n - 1 do
        local p = pos + i;
        local byte = s:byte(math.floor(p / 8) + 1) or 0;
        if (bit.band(byte, bit.lshift(1, p % 8)) ~= 0) then v = v + 2 ^ i; end
    end
    return v;
end

-- An action packet (0x28): its actor, category, and its first target's id and first action's message
--   (byte 4 the data's size, then: actor 32 bits, target count 10, category 4, param 16, unknown 16, recast 32;
--    each target from bit 150: id 32, action count 4, then each action: reaction 5, animation 12, effect 4,
--    stagger 3, knockback 3, param 17, message 10)
function core.action(s)
    if (#s < 32) then return nil; end
    local a = { actor = core.bits(s, 40, 32), targets = core.bits(s, 72, 10), category = core.bits(s, 82, 4) };
    if (a.targets < 1) then return a; end
    a.target = core.bits(s, 150, 32);
    a.param = core.bits(s, 150 + 32 + 4 + 5 + 12 + 4 + 3 + 3, 17);
    a.message = core.bits(s, 150 + 32 + 4 + 5 + 12 + 4 + 3 + 3 + 17, 10);
    return a;
end

return core;
