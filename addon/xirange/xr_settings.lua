--[[
* xirange - every setting, declared once: its name, kind, range, default and what it does. The settings window
* (Ashita), the commands (/xr set, /xr get, /xr list, /xr reset) and both loaders' settings files go by this list,
* so a setting the window has is one a command can set, on Ashita and on Windower alike. No loader calls here.
*
* A setting's key is what the commands take ("ov_size", "bow.true_lo"); where it is kept in the settings table is
* its path ({ 'font', 'font_height' }; a band's is { 'bands', 'bow', 'true_lo' }, kept only when it is not the
* default). Kinds: choice (one of a list), int and float (a range), bool (on or off), text, color (RRGGBB).
--]]

local core = require 'xr_core';

local S = {};

local list = {
    { key = 'mode', kind = 'choice', choices = core.MODES, default = 'auto', group = 'distance',
      help = 'The colours: auto (from your job), bow, xbow, gun, magic, ninjutsu or plain.' },
    { key = 'decimals', kind = 'int', lo = 0, hi = 12, default = 2, group = 'distance',
      help = 'Digits after the point. 2 is a hundredth of a yalm; 12 is a test mode.' },
    { key = 'by_kind', kind = 'bool', default = true, group = 'distance',
      help = 'Colours only for what you can act on (a monster you can fight; for magic, players and pets too). Off: every target is coloured.' },
    { key = 'by_xihdui', kind = 'bool', default = true, group = 'distance',
      help = 'Controlled by xihdui: while xihdui shows the distance in the Target window, no overlay of xirange\'s own.' },
    { key = 'ov_font', kind = 'choice', choices = { 'game', 'system' }, default = 'game', group = 'overlay',
      help = 'The overlay\'s letters: game (the game\'s own, read from your game\'s files) or system (a font installed in Windows).' },
    { key = 'ov_size', kind = 'float', lo = 0.5, hi = 4, default = 1.5, group = 'overlay',
      help = 'The game\'s letters\' size: 1 is the size of the names in the game\'s menus.' },
    { key = 'ov_x', kind = 'int', lo = 0, hi = 7680, default = 0, group = 'overlay',
      help = 'Where the number ends, from the screen\'s left edge, in screen pixels (0 with ov_y 0: placed for you).' },
    { key = 'ov_y', kind = 'int', lo = 0, hi = 4320, default = 0, group = 'overlay',
      help = 'The number\'s top, from the screen\'s top edge, in screen pixels.' },
    { key = 'ov_bg', kind = 'bool', default = true, group = 'overlay',
      help = 'A black box behind the on-screen number, to read it over bright ground (as DistancePlus has). Not in the Target window.' },
    { key = 'ov_bg_opacity', kind = 'float', lo = 0, hi = 1, default = 0.7, group = 'overlay',
      help = 'How solid the box behind the number is: 1 solid, 0 none.' },
    { key = 'ov_bg_color', kind = 'color', default = '000000', group = 'overlay',
      help = 'The box\'s colour, as RRGGBB (000000 black, 202040 a dark blue).' },
    { key = 'ov_bg_pad', kind = 'int', lo = 0, hi = 12, default = 2, group = 'overlay',
      help = 'The box\'s margin round the number, in the game\'s interface units.' },
    { key = 'font', path = { 'font', 'font_family' }, kind = 'text', default = 'Arial', group = 'overlay',
      help = 'The system font\'s name (Arial, Segoe UI...), for ov_font system.' },
    { key = 'font_size', path = { 'font', 'font_height' }, kind = 'int', lo = 8, hi = 96, default = 32, group = 'overlay',
      help = 'The system font\'s height, in screen pixels.' },
    { key = 'bold', path = { 'font', 'bold' }, kind = 'bool', default = true, group = 'overlay',
      help = 'The system font in bold.' },
    { key = 'italic', path = { 'font', 'italic' }, kind = 'bool', default = false, group = 'overlay',
      help = 'The system font in italics.' },
    { key = 'outline', path = { 'ov_outline' }, kind = 'int', lo = 0, hi = 6, default = 2, group = 'overlay',
      help = 'An outline round the system font\'s letters, this wide (0: none). On Ashita its width is Ashita\'s own: any number above 0 is on.' },
    { key = 'outline_color', path = { 'ov_outline_color' }, kind = 'color', default = '000000', group = 'overlay',
      help = 'The outline\'s colour, as RRGGBB.' },
    { key = 'show_pet', kind = 'bool', default = true, group = 'more',
      help = 'Your pet\'s distance. Green within a command\'s reach (BST, SMN). Not for DRG\'s wyvern.' },
    { key = 'show_height', kind = 'bool', default = false, group = 'more',
      help = 'How far the target is above you. Green when far enough to avoid a ground area; red when not.' },
    { key = 'show_abilities', kind = 'bool', default = false, group = 'more',
      help = 'Your abilities that act on a target, green when it is in reach.' },
    { key = 'panel_x', kind = 'int', lo = 0, hi = 7680, default = 0, group = 'more', hosts = { windower = true },
      help = 'Where the pet, height and ability lines start, from the screen\'s left edge (0 with panel_y 0: placed for you). They can be dragged.' },
    { key = 'panel_y', kind = 'int', lo = 0, hi = 4320, default = 0, group = 'more', hosts = { windower = true },
      help = 'The top of the pet, height and ability lines, from the screen\'s top edge.' },
    { key = 'log_hits', kind = 'bool', default = true, group = 'ranged',
      help = 'Log your ranged hits (what the game said, how far the target was) to calib.csv, for /xr learn.' },
};
-- the ranged bands: four for each weapon kind, the user's own where set, else DistancePlus's
local BAND_HELP = { true_lo = 'True Shot from: nearer is Square Shot.', true_hi = 'True Shot to: farther is Square Shot.',
                    sq_lo = 'Square Shot from: nearer is neither.', sq_hi = 'Square Shot to: farther is neither.' };
for _, kind in ipairs({ 'bow', 'xbow', 'gun' }) do
    for _, b in ipairs({ 'true_lo', 'true_hi', 'sq_lo', 'sq_hi' }) do
        list[#list + 1] = { key = kind .. '.' .. b, path = { 'bands', kind, b }, band = { kind, b }, kind = 'float', lo = 0, hi = core.RANGED_MAX,
                            default = core.RANGED[kind][b], group = 'ranged',
                            help = ('%s, %s (yalms before both sizes are added). '):format(core.MODE_NAMES[kind], BAND_HELP[b]) ..
                                   'It cannot pass its other end.' };
    end
end
S.list = list;
S.GROUPS = { 'distance', 'overlay', 'more', 'ranged' };

local by_key = {};
for _, e in ipairs(list) do e.path = e.path or { e.key }; by_key[e.key] = e; end

-- the settings on a loader (its name: 'ashita' or 'windower'): those it has
function S.entries(host, group)
    local out = {};
    for _, e in ipairs(list) do
        if ((e.hosts == nil or e.hosts[host]) and (group == nil or e.group == group)) then out[#out + 1] = e; end
    end
    return out;
end
function S.find(key, host)
    local e = key and by_key[key:lower()];
    if (e ~= nil and e.hosts ~= nil and not e.hosts[host]) then return nil; end
    return e;
end

-- the defaults, as the settings table holds them (bands: none, the defaults stand)
function S.defaults(host)
    local d = { bands = {} };
    for _, e in ipairs(S.entries(host)) do
        if (e.band == nil) then
            local t = d;
            for i = 1, #e.path - 1 do t[e.path[i]] = t[e.path[i]] or {}; t = t[e.path[i]]; end
            t[e.path[#e.path]] = e.default;
        end
    end
    return d;
end

function S.get(s, e)
    if (e.band ~= nil) then return core.bands(e.band[1], s.bands)[e.band[2]]; end
    local t = s;
    for i = 1, #e.path - 1 do t = t and t[e.path[i]]; end
    local v = t and t[e.path[#e.path]];
    if (v == nil) then return e.default; end
    return v;
end

local function put(s, e, v)
    if (e.band ~= nil) then
        local kind, b = e.band[1], e.band[2];
        s.bands = s.bands or {};
        s.bands[kind] = s.bands[kind] or {};
        s.bands[kind][b] = v;
        -- (back at the defaults: none kept, as "Back to the defaults" leaves it)
        local same = true;
        for k, d in pairs(core.RANGED[kind]) do if ((s.bands[kind][k] or d) ~= d) then same = false; end end
        if (same) then s.bands[kind] = nil; end
        return;
    end
    local t = s;
    for i = 1, #e.path - 1 do t[e.path[i]] = t[e.path[i]] or {}; t = t[e.path[i]]; end
    t[e.path[#e.path]] = v;
end

-- a value as the commands show it
function S.show(e, v)
    if (e.kind == 'bool') then return v and 'on' or 'off'; end
    if (e.kind == 'float') then return ('%.4g'):format(v); end
    return tostring(v);
end
-- what a setting takes, in words
function S.takes(e)
    if (e.kind == 'bool') then return 'on or off'; end
    if (e.kind == 'choice') then return table.concat(e.choices, ', '); end
    if (e.kind == 'int') then return ('a whole number from %d to %d'):format(e.lo, e.hi); end
    if (e.kind == 'float') then return ('a number from %s to %s'):format(S.show(e, e.lo), S.show(e, e.hi)); end
    if (e.kind == 'color') then return 'a colour as RRGGBB (six hex digits: 000000 black, FFFFFF white)'; end
    return 'a name';
end

--[[ Sets a setting from what was typed (a band stops at its other end, as the window's slider does). Returns the
* value set, or nil and what it takes. --]]
function S.set(s, e, text)
    local v;
    local t = text and tostring(text):lower();
    if (t == nil or t == '') then return nil, S.takes(e); end
    if (e.kind == 'bool') then
        if (t == 'on' or t == 'true' or t == '1' or t == 'yes') then v = true;
        elseif (t == 'off' or t == 'false' or t == '0' or t == 'no') then v = false;
        elseif (t == 'toggle') then v = not S.get(s, e);
        else return nil, S.takes(e); end
    elseif (e.kind == 'choice') then
        for _, c in ipairs(e.choices) do if (c == t) then v = c; end end
        if (v == nil) then return nil, S.takes(e); end
    elseif (e.kind == 'int' or e.kind == 'float') then
        v = tonumber(t);
        if (v == nil or v ~= v or (e.kind == 'int' and v ~= math.floor(v)) or v < e.lo or v > e.hi) then return nil, S.takes(e); end
        if (e.band ~= nil) then
            local b = core.bands(e.band[1], s.bands);
            local pre, lohi = e.band[2]:sub(1, -3), e.band[2]:sub(-2);
            if (lohi == 'lo') then v = math.min(v, b[pre .. 'hi']); else v = math.max(v, b[pre .. 'lo']); end
        end
    elseif (e.kind == 'color') then
        v = t:gsub('^#', ''):gsub('^0x', ''):upper();
        if (not v:match('^%x%x%x%x%x%x$')) then return nil, S.takes(e); end
    else
        -- (one pair of quotes round it taken off: "Segoe UI" as typed for a name with a space. Windower's command line
        -- takes them off itself; Ashita's rest of the line keeps them, and no font is named with them)
        v = tostring(text);
        v = v:match('^"(.*)"$') or v:match("^'(.*)'$") or v;
        if (v == '') then return nil, S.takes(e); end
        if (#v > 64) then return nil, 'a name of 64 letters at most'; end
    end
    put(s, e, v);
    return v;
end

-- back to the default
-- a colour setting as numbers: red, green, blue (0..255)
function S.rgb(v)
    local n = tonumber(v or '000000', 16) or 0;
    return math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256;
end

function S.reset(s, e)
    if (e.band ~= nil) then put(s, e, e.default); return e.default; end
    put(s, e, e.default);
    return e.default;
end

return S;
