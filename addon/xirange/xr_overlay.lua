--[[
* xirange - the overlay: the distance on screen, where the user puts it (its right end and top), in the game's own
* letters (read by xr_gamefont.lua, drawn with Ashita's primitives, a character each) or a system font (Ashita's
* fonts). Sized in the game's terms: size 1 is the game's names in its menus (their cells drawn at half size, on
* the game's interface scale); the period is the small font's, drawn at full size.
--]]

local S = require 'xr_settings';

local ov = { glyphs = nil, why = nil, w = 0, h = 0 };
local prims, font, bg = {}, nil, nil;            -- (bg: the box behind the game's letters)
local shown, fset = nil, {};
local font_on = false;                            -- (whether the font shows: kept here, as reading it is a call into Ashita)
local MAX = 16;                                   -- (characters: 12 decimals and the number before them)

-- screen pixels a game interface unit (the game's own scale: its window over its menu size), 1 without it
local function ui_scale()
    local ok, scaling = pcall(require, 'scaling');
    if (ok and scaling and scaling.scaled and scaling.scaled.h and scaling.scaled.h > 0) then return scaling.scaled.h; end
    return 1;
end
ov.ui = 1;

--[[ The same scale read again while running (a live interface scale, a resize: the letters' size and the box follow
* within a second). Ashita's scaling library reads it once, at its load; this reads the same fields of the game's
* YMDB manager, found the same way (Ashita's addons\libs\scaling.lua: its window's height at +0x12, its menus' at
* +0x16). Found once at load (a search of the game's code); nil, or a read that fails, keeps the scale it has. --]]
local ymdb, next_scale = false, 0;
local function find_ymdb()
    local ok, p = pcall(function () return ashita.memory.find(0, 0, 'A1????????85C05E74????80', 0x01, 0x00); end);
    ymdb = ok and type(p) == 'number' and p ~= 0 and p or false;
end
local function live_scale()
    if (not ymdb) then return nil; end
    local ok, k = pcall(function ()
        local mem = ashita.memory;
        local at = mem.read_uint32(ymdb);
        local m = at ~= 0 and mem.read_uint32(at) or 0;
        if (m == 0) then return nil; end
        local wh, mh = mem.read_uint16(m + 0x12), mem.read_uint16(m + 0x16);
        if (wh == 0 or mh == 0) then return nil; end
        return wh / mh;
    end);
    return ok and k or nil;
end

-- once a second, on the drawing thread: the scale read again; a change redraws the number at its new size
function ov.rescale(now)
    if (now < next_scale) then return; end
    next_scale = now + 1;
    local k = live_scale();
    if (k ~= nil and k > 0 and math.abs(k - ov.ui) > 1e-6) then ov.ui = k; end
end

--[[ At load: the game's letters read from `dat` and written to `png`. If they cannot be read, ov.why says why and the
* system font (`fs`, fonts' settings) stands in. The objects that draw them are made at the first frame (ov.make),
* not here: Ashita runs an addon's load on another thread than the one drawing, and a texture made from a file is
* device work. --]]
local pending = nil;
function ov.init(gf, dat, png, fs, primitives, fonts)
    ov.ui = ui_scale();
    find_ymdb();
    local g, why = nil, 'no game folder found';
    if (dat ~= nil) then g, why = gf.load(dat, png); end
    ov.glyphs, ov.why = g, g == nil and why or nil;
    pending = { png = png, fs = fs, primitives = primitives, fonts = fonts };
end

-- On the drawing thread (d3d_present), once: the primitives for the game's letters, the box behind them, the font.
function ov.make()
    local p = pending;
    if (p == nil) then return; end
    pending = nil;
    if (ov.glyphs ~= nil) then
        -- (a plain quad, made before the letters: drawn under them)
        bg = p.primitives.new({ visible = false, can_focus = false, locked = true, color = 0x00000000 });
        for i = 1, MAX do prims[i] = p.primitives.new({ texture = p.png, visible = false, can_focus = false, locked = true }); end
    end
    font = p.fonts.new(p.fs);
    font.visible, font_on = false, false;
end

function ov.destroy()
    pending = nil;
    for _, p in ipairs(prims) do p:destroy(); end
    if (bg ~= nil) then bg:destroy(); bg = nil; end
    prims, shown, fset = {}, nil, {};
    if (font ~= nil) then font:destroy(); font = nil; end
end

-- what is on screen now: the game's letters (nil: hidden) and the system font's settings; the same again is not
-- written again

local function hide_game()
    if (shown == nil) then return; end
    for _, p in ipairs(prims) do p.visible = false; end
    if (bg ~= nil) then bg.visible = false; end
    shown = nil;
end

-- the text in the game's letters, its right end at x, its top at y, size times the game's; returns its width, height
local function draw_game(text, argb, x, y, size, bga, bgs)
    local o = shown;
    if (o ~= nil and o.text == text and o.argb == argb and o.x == x and o.y == y and o.size == size and o.bga == bga and o.bgk == bgs.key and o.ui == ov.ui) then return o.w, o.h; end
    local g, kd = ov.glyphs, ov.ui * 0.5 * size;   -- (a name cell's texel on screen)
    local list, w = {}, 0;
    for i = 1, math.min(#text, MAX) do
        local c = g[text:sub(i, i)];
        if (c ~= nil) then
            local k = c.small and kd * 2 or kd;
            local adv = c.small and (c[3] + 1) * k or (c[3] - 2) * k;   -- (cells overlap a pixel at the game's size)
            list[#list + 1] = { c = c, k = k, x = w };
            w = w + adv;
        end
    end
    local d = g['0'];
    local base = y + d.base * kd;                 -- (the digits' baseline)
    for i, p in ipairs(prims) do
        local e = list[i];
        if (e == nil) then p.visible = false;
        else
            p.texture_offset_x, p.texture_offset_y, p.width, p.height = e.c[1], e.c[2], e.c[3], e.c[4];
            p.scale_x, p.scale_y = e.k, e.k;
            p.position_x = math.floor(x - w + e.x + 0.5);
            p.position_y = math.floor(base - e.c.base * e.k + 0.5);
            p.color = argb;
            p.visible = true;
        end
    end
    -- the box behind (bga: its alpha, 0 none), round the letters' cells
    if (bg ~= nil) then
        local pad = bgs.pad * ov.ui;
        bg.visible = bga > 0 and #list > 0;
        if (bg.visible) then
            bg.position_x, bg.position_y = math.floor(x - w - pad + 0.5), math.floor(y - pad + 0.5);
            bg.width, bg.height = math.floor(w + 2 * pad + 0.5), math.floor(d[4] * kd + 2 * pad + 0.5);
            bg.color = bga * 0x1000000 + tonumber(bgs.color, 16);
        end
    end
    shown = { text = text, argb = argb, x = x, y = y, size = size, bga = bga, bgk = bgs.key, ui = ov.ui, w = w, h = d[4] * kd };
    return shown.w, shown.h;
end

--[[ Each frame: text ('' hides it) in colour argb, on the settings' kind ('game' or 'system'), right end ov_x, top
* ov_y, size ov_size (game) or font_height (system). --]]
function ov.draw(text, argb, s)
    -- (nothing to show, as in most frames with xihdui: back before anything is made or set)
    if (text == '') then hide_game(); if (font and font_on) then font.visible, font_on = false, false; end ov.w, ov.h = 0, 0; return; end
    local game = s.ov_font == 'game' and ov.glyphs ~= nil;
    local bga = s.ov_bg ~= false and math.floor(255 * (s.ov_bg_opacity or 0.7) + 0.5) or 0;   -- (the box behind it)
    local bgs = { color = s.ov_bg_color or '000000', pad = s.ov_bg_pad or 2 };
    bgs.key = bgs.color .. '/' .. bgs.pad;
    if (game) then
        if (font and font_on) then font.visible, font_on = false, false; end
        ov.w, ov.h = draw_game(text, argb, s.ov_x, s.ov_y, s.ov_size, bga, bgs);
    else
        hide_game();
        if (font) then
            local f = s.font;
            if (fset.family ~= f.font_family or fset.height ~= f.font_height or fset.bold ~= f.bold) then
                font.font_family, font.font_height, font.bold = f.font_family, f.font_height, f.bold;
                fset.family, fset.height, fset.bold = f.font_family, f.font_height, f.bold;
            end
            -- (italics; the outline: Ashita's own width, on above 0; its colour)
            local look = ('%s/%s/%s/%s'):format(tostring(f.italic), tostring(s.ov_outline), tostring(s.ov_outline_color), bgs.key);
            if (fset.look ~= look) then
                font.italic = f.italic == true;
                font.draw_flags = (s.ov_outline or 2) > 0 and 0x10 or 0;
                font.color_outline = 0xFF000000 + tonumber(s.ov_outline_color or '000000', 16);
                fset.look, fset.bga = look, nil;
            end
            if (fset.bga ~= bga and font.background ~= nil) then
                font.background.visible, font.background.color = bga > 0, bga * 0x1000000 + tonumber(bgs.color, 16);
                font.padding = bgs.pad;
                fset.bga = bga;
            end
            if (fset.text ~= text or fset.argb ~= argb) then font.text, font.color, fset.text, fset.argb = text, argb, text, argb; end
            if (not font_on) then font.visible, font_on = true, true; end
            -- (its right end at ov_x: placed by its measured width, last frame's for a new text)
            local w, h = font:get_text_size();
            ov.w, ov.h = w or 0, h or 0;
            font.position_x, font.position_y = math.floor(s.ov_x - ov.w), s.ov_y;
        end
    end
end

return ov;
