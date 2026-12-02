--[[
* xirange - the game as Ashita gives it, for xr_app.lua (the host's fields are listed there). Distances are Ashita's
* squared ones' roots; sizes the game's hitboxes (not Ashita's ModelSize, which can read -1); the height Ashita's Z
* turned over (its Z runs down, the game's).
--]]

local bit = require 'bit';

local H = { name = 'ashita' };

-- Ashita's managers, asked for once: each call into Ashita costs a few microseconds, and they stay the same objects
-- for as long as the game runs
local MM, ENT, TGT;
local function mm() MM = MM or AshitaCore:GetMemoryManager(); return MM; end
local function ent() ENT = ENT or mm():GetEntity(); return ENT; end
local function tgt() TGT = TGT or mm():GetTarget(); return TGT; end

-- an entity index the game's table has, with an entity there. The number is checked first: Ashita reads past the
-- table for a larger one, a crash pcall does not catch (it stops the addon).
function H.valid(i) return i ~= nil and i > 0 and i < 0x900 and GetEntity(i) ~= nil; end

-- (no name: a new string each call; H.ent_name gives it, asked for when the target changes)
function H.ent(i)
    local e = ent();
    return { dist = math.sqrt(e:GetDistance(i)), size = e:GetModelHitboxSize(i), server = e:GetServerId(i),
             hpp = e:GetHPPercent(i), flags = e:GetSpawnFlags(i), claim = e:GetClaimStatus(i), up = -e:GetLocalPositionZ(i) };
end
function H.ent_name(i) return ent():GetName(i); end
-- the distance and the height alone: what a frame needs of the target (H.ent, all of it, 4 times a second)
function H.dist(i) return math.sqrt(ent():GetDistance(i)); end
function H.up(i) return -ent():GetLocalPositionZ(i); end

function H.player()
    local p = mm():GetPlayer();
    return { job = p:GetMainJob(), sub = p:GetSubJob(), level = p:GetMainJobLevel() };
end
function H.me() return mm():GetParty():GetMemberTargetIndex(0); end
function H.zone() return mm():GetParty():GetMemberZone(0); end
function H.my_id() return mm():GetParty():GetMemberServerId(0); end
function H.pet(me) return ent():GetPetTargetIndex(me); end

--[[ The target: the sub-target while you choose one (a spell on <stpc>, say), else the target. The sub-target is what
* you are about to use, and Windower's get_mob_by_target('st') gives it too: both loaders show the same number.
* While choosing, Ashita has two indexes; which slot holds which is not yet seen in the game (the community's
* reading: the sub-target in 0, the main target moved to 1). So neither slot is assumed: the sub-target is the one
* that is not the main target as it was before choosing began. The cursor on the main target itself: that one. --]]
local main = 0;                                     -- (the target as last seen with no sub-target being chosen)
function H.target()
    local t = tgt();
    local a = t:GetTargetIndex(0);
    if (t:GetIsSubTargetActive() == 0) then main = a; return a; end
    local b = t:GetTargetIndex(1);
    if (a ~= 0 and a ~= main) then return a; end
    if (b ~= 0 and b ~= main) then return b; end
    return (a == main or b == main) and main or 0;
end
function H.raw_target()
    local t = mm():GetTarget();
    return ('sub-target %s, targets %s and %s'):format(tostring(t:GetIsSubTargetActive()), tostring(t:GetTargetIndex(0)), tostring(t:GetTargetIndex(1)));
end

-- the party and alliance: their indexes (a set) and server ids
function H.party()
    local party, members, ids = mm():GetParty(), {}, {};
    for i = 0, 17 do
        if (party:GetMemberIsActive(i) == 1) then
            members[party:GetMemberTargetIndex(i)] = true;
            ids[#ids + 1] = party:GetMemberServerId(i);
        end
    end
    return members, ids;
end

local function equipped(slot)
    local inv = mm():GetInventory();
    local e = inv and inv:GetEquippedItem(slot);
    if (e == nil or e.Index == 0) then return nil; end
    local it = inv:GetContainerItem(bit.rshift(bit.band(e.Index, 0xFF00), 8), bit.band(e.Index, 0xFF));
    if (it == nil or it.Id == 0 or it.Id == 65535) then return nil; end
    return AshitaCore:GetResourceManager():GetItemById(it.Id), it.Id;
end
-- the ranged weapon's skill, the ammunition's name and the weapon's item id (for RNG's mode and the calibration log)
function H.gear()
    local rw, id = equipped(2);
    local ammo = equipped(3);
    return rw and rw.Skill or 0, ammo and ammo.Name and ammo.Name[1] or nil, id;
end

-- Your abilities that act on a target (none that can be used on yourself, even if it can be used on others too): job abilities, pet commands, Blood Pacts, Steps.
-- Their ranges are the game's own (Ashita's resource manager reads them from the game's tables).
function H.abilities()
    local p, res = mm():GetPlayer(), AshitaCore:GetResourceManager();
    local list = {};
    for id = 0x200, 0x5FF do
        local a = res:GetAbilityById(id);
        if (a ~= nil and a.Name ~= nil and a.Name[1] ~= nil and a.Name[1] ~= '' and a.Targets ~= 0 and bit.band(a.Targets, 1) == 0 and
            (p:HasAbility(a.Id) or (p.HasPetCommand ~= nil and p:HasPetCommand(a.Id)))) then
            list[#list + 1] = { name = a.Name[1], range = res:GetAbilityRange(a.Id, false), targets = a.Targets };
        end
    end
    return list;
end

function H.clock() return ashita.time.clock().ms / 1000; end   -- (seconds, the wall clock)

-- xirange's folder in Ashita's config folder (config\addons\xirange), made if not there
function H.config_dir()
    local dir = ('%s\\config\\addons\\xirange'):format((AshitaCore:GetInstallPath():gsub('[\\/]+$', '')));
    if (not ashita.fs.exists(dir)) then ashita.fs.create_directory(dir); end
    return dir;
end

-- the game's ROM\119\51.DAT (the letters' sheet), from where Ashita finds the game's files; nil if not found
function H.font_dat()
    local res = AshitaCore:GetResourceManager();
    for _, id in ipairs({ 0, 1, 2, 3, 100, 1000 }) do
        local ok, p = pcall(res.GetFilePath, res, id);
        local root = ok and type(p) == 'string' and p:match('^(.*[\\/])[Rr][Oo][Mm][\\/]') or nil;
        if (root ~= nil) then return root .. 'ROM\\119\\51.DAT'; end
    end
    return nil;
end

return H;
