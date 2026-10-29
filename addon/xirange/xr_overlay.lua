--[[
* xirange - the overlay: the distance on screen, where the user puts it (its right end and top), in the game's own
* letters (read by xr_gamefont.lua, drawn with Ashita's primitives, a character each) or a system font (Ashita's
* fonts). Sized in the game's terms: size 1 is the game's names in its menus (their cells drawn at half size, on
* the game's interface scale); the period is the small font's, drawn at full size.
--]]

local ov = { glyphs = nil, why = nil, w = 0, h = 0 };
local prims, font = {}, nil;
local MAX = 16;                                   -- (characters: 12 decimals and the number before them)

-- screen pixels a game interface unit (the game's own scale: its window over its menu size), 1 without it
local function ui_scale()
    local ok, scaling = pcall(require, 'scaling');
    if (ok and scaling and scaling.scaled and scaling.scaled.h and scaling.scaled.h > 0) then return scaling.scaled.h; end
    return 1;
end
ov.ui = 1;

--[[ Made once (with the device there): the game's letters from `dat`, written to `png`; the system font from
* `fs` (fonts' settings). If the game's letters cannot be read, ov.why says why and the system font stands in. --]]
function ov.init(gf, dat, png, fs, primitives, fonts)
    ov.ui = ui_scale();
    local g, why = nil, 'no game folder found';
    if (dat ~= nil) then g, why = gf.load(dat, png); end
    ov.glyphs, ov.why = g, g == nil and why or nil;
    if (g ~= nil) then
        for i = 1, MAX do prims[i] = primitives.new({ texture = png, visible = false, can_focus = false, locked = true }); end
    end
    font = fonts.new(fs);
    font.visible = false;
end

function ov.destroy()
    for _, p in ipairs(prims) do p:destroy(); end
    prims, shown, fset = {}, nil, {};
    if (font ~= nil) then font:destroy(); font = nil; end
end

-- what is on screen now: the game's letters (nil: hidden) and the system font's settings; the same again is not
-- written again
local shown, fset = nil, {};

local function hide_game()
    if (shown == nil) then return; end
    for _, p in ipairs(prims) do p.visible = false; end
    shown = nil;
end

-- the text in the game's letters, its right end at x, its top at y, size times the game's; returns its width, height
local function draw_game(text, argb, x, y, size)
    local o = shown;
    if (o ~= nil and o.text == text and o.argb == argb and o.x == x and o.y == y and o.size == size) then return o.w, o.h; end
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
    shown = { text = text, argb = argb, x = x, y = y, size = size, w = w, h = d[4] * kd };
    return shown.w, shown.h;
end

--[[ Each frame: text ('' hides it) in colour argb, on the settings' kind ('game' or 'system'), right end ov_x, top
* ov_y, size ov_size (game) or font_height (system). --]]
function ov.draw(text, argb, s)
    local game = s.ov_font == 'game' and ov.glyphs ~= nil;
    if (text == '') then hide_game(); if (font) then font.visible = false; end ov.w, ov.h = 0, 0; return; end
    if (game) then
        if (font) then font.visible = false; end
        ov.w, ov.h = draw_game(text, argb, s.ov_x, s.ov_y, s.ov_size);
    else
        hide_game();
        if (font) then
            local f = s.font;
            if (fset.family ~= f.font_family or fset.height ~= f.font_height or fset.bold ~= f.bold) then
                font.font_family, font.font_height, font.bold = f.font_family, f.font_height, f.bold;
                fset.family, fset.height, fset.bold = f.font_family, f.font_height, f.bold;
            end
            if (fset.text ~= text or fset.argb ~= argb) then font.text, font.color, fset.text, fset.argb = text, argb, text, argb; end
            font.visible = true;
            -- (its right end at ov_x: placed by its measured width, last frame's for a new text)
            local w, h = font:get_text_size();
            ov.w, ov.h = w or 0, h or 0;
            font.position_x, font.position_y = math.floor(s.ov_x - ov.w), s.ov_y;
        end
    end
end

return ov;
