-- xr_core.lua's rules under plain LuaJIT. Run: luajit test_core.lua (from tests\).
package.path = '../addon/xirange/?.lua;' .. package.path
local core = require 'xr_core'
local C = core.COLORS
local fails, n = 0, 0
local function check(c, msg) n = n + 1; if not c then fails = fails + 1; print('FAIL  ' .. msg) end end

-- ranged bands: DistancePlus's gun numbers, both sizes (and 0.1 for a target over 1.6) added
local gun = core.bands('gun', {})
check(core.ranged_class(1.0 + 3.5, gun, 0.5, 0.5) == 'true', 'gun 3.5 past the sizes: True Shot')
check(core.ranged_class(1.0 + 2.5, gun, 0.5, 0.5) == 'square', 'gun 2.5: Square Shot (near side)')
check(core.ranged_class(1.0 + 5.0, gun, 0.5, 0.5) == 'square', 'gun 5.0: Square Shot (far side)')
check(core.ranged_class(1.0 + 1.0, gun, 0.5, 0.5) == 'normal', 'gun 1.0: in reach, no bonus')
check(core.ranged_class(24.9, gun, 0.5, 0.5) == 'normal', 'gun 24.9: in reach')
check(core.ranged_class(25.0, gun, 0.5, 0.5) == 'out', 'gun 25: out of reach (25 is not offset by sizes)')
check(core.ranged_class(0.5 + 2.0 + 4.38, gun, 0.5, 2.0) == 'true', 'a big target: 0.1 more (4.38 past the sizes is True Shot)')
check(core.ranged_class(0.5 + 1.0 + 4.38, gun, 0.5, 1.0) == 'square', 'a small target: 4.38 is Square Shot')
check(core.color('bow', 1 + 7.0, 0.5, 0.5) == C.blue, 'bow 7.0: blue')
check(core.color('xbow', 1 + 10.0, 0.5, 0.5) == C.green, 'crossbow 10.0: green')
check(core.color('gun', 0, 0.5, 0.5) == C.white, 'no distance: white')
check(core.color('plain', 5, 0.5, 0.5) == C.white, 'plain: white')

-- own (calibrated) bands win, key by key
local own = { gun = { true_lo = 3.5 } }
check(core.bands('gun', own).true_lo == 3.5 and core.bands('gun', own).true_hi == gun.true_hi, 'calibrated band: its keys, the rest the defaults')
check(core.color('gun', 1 + 3.2, 0.5, 0.5, own) == C.green, 'calibrated: 3.2 now Square Shot')

-- casting range: 20 (magic), 16.1 (ninjutsu), both sizes; over 2.0 big: 0.1 more
check(core.color('magic', 20.9, 0.5, 0.5) == C.green and core.color('magic', 21.0, 0.5, 0.5) == C.white, 'magic: 20 and both sizes')
check(core.color('magic', 22.65, 0.5, 2.1) == C.green and core.color('magic', 22.75, 0.5, 2.1) == C.white, 'magic: a big target 0.1 more')
check(core.color('ninjutsu', 17.0, 0.5, 0.5) == C.green and core.color('ninjutsu', 17.2, 0.5, 0.5) == C.white, 'ninjutsu: 16.1')

-- the mode from the job
check(core.auto_mode(4) == 'magic' and core.auto_mode(21) == 'magic' and core.auto_mode(10) == 'magic', 'BLM, GEO, BRD: magic')
check(core.auto_mode(17) == 'gun', 'COR: gun')
check(core.auto_mode(13) == 'ninjutsu', 'NIN: ninjutsu')
check(core.auto_mode(11, 25) == 'bow', 'RNG with a bow: bow')
check(core.auto_mode(11, 26, 'Darksteel Bolt') == 'xbow', 'RNG with bolts: crossbow')
check(core.auto_mode(11, 26, 'Iron Bullet') == 'gun', 'RNG with bullets: gun')
check(core.auto_mode(11, 0) == 'plain' and core.auto_mode(1) == 'plain', 'RNG unarmed, WAR: plain')
check(core.auto_mode(1, 0, nil, 13) == 'ninjutsu', 'WAR/NIN: ninjutsu')
check(core.auto_mode(7, 0, nil, 5) == 'magic', 'PLD/RDM: magic')
check(core.auto_mode(4, 0, nil, 13) == 'magic', 'BLM/NIN: magic (the main job first)')
check(core.auto_mode(17, 25, nil, 11) == 'gun', 'COR/RNG: gun')
check(core.auto_mode(1, 26, 'Iron Bullet', 17) == 'gun' and core.auto_mode(1, 25, nil, 11) == 'bow', 'WAR/COR with a gun, WAR/RNG with a bow')
check(core.auto_mode(1, 0, nil, 11) == 'plain' and core.auto_mode(1, 0, nil, 2) == 'plain', 'WAR/RNG unarmed, WAR/MNK: plain')
check(core.auto_mode(11, 0, nil, 13) == 'ninjutsu', 'RNG/NIN unarmed: ninjutsu')
check(core.auto_needs_gear(11, 13) and core.auto_needs_gear(1, 17) and not core.auto_needs_gear(4, 11) and not core.auto_needs_gear(1, 13), 'gear read only when it decides')

-- pet, height, abilities
check(core.pet_color(4.9, 0.5, 0.5) == C.green and core.pet_color(5.0, 0.5, 0.5) == C.white, 'pet: 4 and both sizes')
check(core.pet_color(6.15, 0.5, 1.7) == C.green, 'a big pet: 0.1 more')
check(core.height_color(8.5) == C.green and core.height_color(-7.5) == C.green and core.height_color(0) == C.red, 'height: 8.5 above, 7.5 below')
check(core.num(2) == '2' and core.num(1.5) == '1.5' and core.num(1.25) == '1.25' and core.num(0.004) == '0' and core.num(nil) == '0' and core.num(-0.001) == '0',
      'status numbers: no trailing zeros (got ' .. core.num(1.5) .. ')')
check(core.height_text(-0.003) == '+0.00' and core.height_text(-0.006) == '-0.01' and core.height_text(4.114) == '+4.11', 'height text: a hair below level is +0.00, not -0.00 (got ' .. core.height_text(-0.003) .. ')')
check(core.ability_in_range(4.9, 4, 0.5, 0.5) and not core.ability_in_range(5.0, 4, 0.5, 0.5), 'ability: its range and both sizes')
check(not core.ability_in_range(0, 4, 0.5, 0.5), 'ability: no distance, not in reach')

-- text
check(core.text(5.071, 2) == '5.07' and #core.text(5.071, 12) == 14, 'text: 2 or 12 decimals')

-- the calibration log, read back
local lines = {
    core.calib_line('gun', 21267, 577, 5.0, 0.5, 1.0),
    core.calib_line('gun', 21267, 577, 6.0, 0.5, 1.0),
    core.calib_line('gun', 21267, 576, 7.0, 0.5, 1.0),
    core.calib_line('gun', 21267, 353, 7.0, 0.5, 1.0),   -- (a critical hit: says nothing of the distance)
}
local r = core.calib_read(lines)
check(r.gun and r.gun.n == 3, 'calibration: 3 hits read (a critical hit left out)')
check(r.gun['true'].n == 2 and math.abs(r.gun['true'].lo - 3.5) < 1e-6 and math.abs(r.gun['true'].hi - 4.5) < 1e-6, 'calibration: True Shot seen 3.5 to 4.5 past the sizes')

-- an action packet: built bit by bit as the game packs it, read back
local function pack(fields)
    local bytes = {}
    for i = 1, 64 do bytes[i] = 0 end
    for _, f in ipairs(fields) do
        local pos, len, v = f[1], f[2], f[3]
        for i = 0, len - 1 do
            if math.floor(v / 2 ^ i) % 2 == 1 then
                local p = pos + i
                local b = math.floor(p / 8) + 1
                bytes[b] = bytes[b] + 2 ^ (p % 8)
            end
        end
    end
    local s = {}
    for i = 1, 64 do s[i] = string.char(bytes[i]) end
    return table.concat(s)
end
local act = 150 + 32 + 4
local pkt = pack({ { 40, 32, 0x01234567 }, { 72, 10, 1 }, { 82, 4, 2 }, { 150, 32, 0x0107ABCD }, { act + 27, 17, 345 }, { act + 44, 10, 577 } })
local a = core.action(pkt)
check(a.actor == 0x01234567 and a.targets == 1 and a.category == 2, 'action: actor, target count, category')
check(a.target == 0x0107ABCD and a.param == 345 and a.message == 577, 'action: first target, damage, message')

-- the game's letters: the PNG writer, and the sheet read from the game's files when this PC has them
local gf = require 'xr_gamefont'
local rows = {}
for y = 0, 1 do rows[y] = string.rep('\255\0\0\255', 2) end
local png = gf.png(2, 2, rows)
check(png:sub(1, 8) == '\137PNG\r\n\26\n' and png:sub(13, 16) == 'IHDR' and png:sub(-8, -5) == 'IEND', 'PNG: signature, header, end')
-- a file written only when it changes (two games loading from one folder: the second must not cut it short)
local tmp = (os.getenv('TMPDIR') or '/tmp') .. '/xr_put.png'
os.remove(tmp)
local real_open, writes = io.open, 0
io.open = function (p, m) if m == 'wb' then writes = writes + 1 end return real_open(p, m) end
check(gf.put(tmp, png) and gf.put(tmp, png) and writes == 1, 'put: written once, not again when it holds the same (got ' .. writes .. ' writes)')
check(gf.put(tmp, png .. 'x') and writes == 2, 'put: written again when it differs')
local f0 = real_open(tmp, 'rb'); local got = f0:read('*a'); f0:close()
check(got == png .. 'x', 'put: the new bytes in the file')
io.open = real_open
os.remove(tmp)
local dat = require('localenv').GAME .. 'ROM/119/51.DAT'   -- (local.env: this PC's game folder)
local fdat = io.open(dat, 'rb')
if fdat then
    fdat:close()
    local out = (os.getenv('TMPDIR') or '/tmp') .. '/xr_gamefont.png'
    local g, why = gf.load(dat, out)
    check(g ~= nil, 'game font: read (' .. tostring(why) .. ')')
    if g then
        check(g['0'][1] == 16 and g['0'][2] == 131 and g['0'][3] == 19 and g['0'][4] == 23, 'game font: the 0\'s cell (16,131 19x23)')
        check(g['9'][1] == 192 and g['.'].small and g['.'][3] == 4, 'game font: the 9, and the period from the small font')
        local f = io.open(out, 'rb'); local p = f:read('*a'); f:close()
        check(#p > 262144 and p:sub(1, 4) == '\137PNG', 'game font: the sheet written as a PNG')
    end
end

-- which targets a mode colours
check(core.kind(0x10, false, 5) == 'mob' and core.kind(0x01, false, 0x400) == 'pc' and core.kind(0x0D, false, 0x400) == 'pc', 'kind: monster, player, you')
check(core.kind(0x02, true, 0x700) == 'pc' and core.kind(0x02, false, 9) == 'other' and core.kind(nil, false, nil) == 'other', 'kind: a trust in the party, an NPC')
check(core.kind(0, false, 0x710) == 'pet' and core.kind(0x10, false, 0x710) == 'mob', "kind: a player's pet; a monster's pet is a monster")
local mob, pc, pet, npc = { kind = 'mob' }, { kind = 'pc' }, { kind = 'pet' }, { kind = 'other' }
check(core.applies('gun', mob) and not core.applies('gun', pc) and not core.applies('ninjutsu', pet), 'applies: ranged and ninjutsu on monsters only')
check(core.applies('magic', pc) and core.applies('magic', pet) and not core.applies('magic', npc) and not core.applies('bow', npc), 'applies: magic on players and pets too; NPCs never')
check(not core.applies('bow', { kind = 'mob', dead = true }) and not core.applies('magic', { kind = 'mob', foreign = true }), 'applies: not a dead or foreign-claimed monster')
check(core.applies('magic', { kind = 'pc', dead = true }) and not core.applies('magic', { kind = 'pet', dead = true }), 'applies: a dead player for Raise, not a dead pet')
check(core.ability_applies(0x20, mob) and not core.ability_applies(0x20, npc) and core.ability_applies(0x04, pc), 'ability: by its targets')
check(not core.ability_applies(0x20, { kind = 'mob', foreign = true }) and not core.ability_applies(0x04, { kind = 'pc', dead = true }), 'ability: not foreign, not the dead')
check(not core.foreign_claim(0, { 7 }) and core.foreign_claim(0x01000999, { 0x0100ABCD }) and not core.foreign_claim(0xABCD, { 0x0100ABCD }), 'claim: none, foreign, ours by its low 16 bits')

print(fails == 0 and ('test_core.lua: %d checks passed'):format(n) or ('test_core.lua: %d of %d FAILED'):format(fails, n))
os.exit(fails == 0 and 0 or 1)
