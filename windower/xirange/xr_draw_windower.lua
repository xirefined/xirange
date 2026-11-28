--[[
* xirange - drawing on Windower 4: the number in the game's own letters (each read from your game's files into an
* image of its own, drawn with Windower's images library: it draws whole images, not parts of one) or a system font
* (its texts library); the pet, height and ability lines as a text block that can be dragged. Sized as on Ashita:
* size 1 is the game's names in its menus (their cells drawn at half size, on the game's interface scale).
--]]

local images = require('images');
local texts  = require('texts');

local D = { glyphs = nil, why = nil, w = 0, h = 0, ui = 1 };
local MAX = 16;                                   -- (characters: 12 decimals and the number before them)
local imgs, font, panel = {}, nil, nil;
local shown, fshown, pshown = nil, {}, nil;

local function argb(c)
    return math.floor(c / 0x1000000) % 256, math.floor(c / 0x10000) % 256, math.floor(c / 0x100) % 256, c % 256;
end

-- the game's window over its interface, in screen pixels an interface unit (1 when Windower does not say)
local function ui_scale()
    local w = windower.get_windower_settings();
    if (w and w.y_res and w.ui_y_res and w.ui_y_res > 0) then return w.y_res / w.ui_y_res; end
    return 1;
end
function D.window_size()
    local w = windower.get_windower_settings();
    if (w and w.x_res and w.x_res > 0) then return w.x_res, w.y_res; end
    return 1920, 1080;
end

--[[ Made once: the game's letters from `dat` into `dir` (sheet.png, and each letter's own); the system font and the
* panel. If the game's letters cannot be read, D.why says why and the system font stands in. --]]
function D.init(gf, dat, dir, s)
    D.ui = ui_scale();
    local g, why = nil, 'Windower does not say where the game is';
    if (dat ~= nil) then g, why = gf.load(dat, dir .. '/gamefont.png', dir); end
    D.glyphs, D.why = g, g == nil and why or nil;
    if (g ~= nil) then
        for i = 1, MAX do
            imgs[i] = images.new({ texture = { path = g['0'].file, fit = false }, draggable = false, visible = false });
        end
    end
    font = texts.new('', { bg = { visible = false }, flags = { draggable = false },
                           text = { stroke = { width = 2, alpha = 255 } } });
    font:hide();
    panel = texts.new('', { pos = { x = s.panel_x, y = s.panel_y }, bg = { visible = true, alpha = 90 }, flags = { draggable = true },
                            text = { font = 'Arial', size = 11, stroke = { width = 1, alpha = 200 } }, padding = 4 });
    panel:hide();
end

function D.destroy()
    for _, i in ipairs(imgs) do i:destroy(); end
    imgs, shown, fshown, pshown = {}, nil, {}, nil;
    if (font ~= nil) then font:destroy(); font = nil; end
    if (panel ~= nil) then panel:destroy(); panel = nil; end
end

local function hide_game()
    if (shown == nil) then return; end
    for _, i in ipairs(imgs) do i:hide(); end
    shown = nil;
end

-- the text in the game's letters, its right end at x, its top at y, size times the game's; returns its width, height
local function draw_game(text, c, x, y, size)
    local o = shown;
    if (o ~= nil and o.text == text and o.c == c and o.x == x and o.y == y and o.size == size) then return o.w, o.h; end
    local g, kd = D.glyphs, D.ui * 0.5 * size;   -- (a name cell's texel on screen)
    local list, w = {}, 0;
    for i = 1, math.min(#text, MAX) do
        local gl = g[text:sub(i, i)];
        if (gl ~= nil and gl.file ~= nil) then
            local k = gl.small and kd * 2 or kd;
            local adv = gl.small and (gl[3] + 1) * k or (gl[3] - 2) * k;   -- (cells overlap a pixel at the game's size)
            list[#list + 1] = { g = gl, k = k, x = w };
            w = w + adv;
        end
    end
    local d = g['0'];
    local base = y + d.base * kd;                 -- (the digits' baseline)
    local a, r, gg, b = argb(c);
    for i, im in ipairs(imgs) do
        local e = list[i];
        if (e == nil) then im:hide();
        else
            im:path(e.g.file);
            im:size(math.floor(e.g[3] * e.k + 0.5), math.floor(e.g[4] * e.k + 0.5));
            im:pos(math.floor(x - w + e.x + 0.5), math.floor(base - e.g.base * e.k + 0.5));
            im:color(r, gg, b);
            im:alpha(a);
            im:show();
        end
    end
    shown = { text = text, c = c, x = x, y = y, size = size, w = w, h = d[4] * kd };
    return shown.w, shown.h;
end

--[[ Each frame: text ('' hides it) in colour c (ARGB), on the settings' kind ('game' or 'system'), right end ov_x,
* top ov_y, size ov_size (game) or the font's height (system). --]]
function D.draw(text, c, s)
    local game = s.ov_font == 'game' and D.glyphs ~= nil;
    if (text == '') then hide_game(); if (font) then font:hide(); end D.w, D.h = 0, 0; return; end
    if (game) then
        if (font) then font:hide(); end
        D.w, D.h = draw_game(text, c, s.ov_x, s.ov_y, s.ov_size);
    elseif (font) then
        hide_game();
        local f = s.font;
        if (fshown.family ~= f.font_family or fshown.height ~= f.font_height or fshown.bold ~= f.bold) then
            font:font(f.font_family); font:size(f.font_height); font:bold(f.bold);
            fshown.family, fshown.height, fshown.bold = f.font_family, f.font_height, f.bold;
        end
        if (fshown.text ~= text or fshown.c ~= c) then
            local a, r, g, b = argb(c);
            font:text(text); font:color(r, g, b); font:alpha(a);
            fshown.text, fshown.c = text, c;
        end
        font:show();
        -- (its right end at ov_x: placed by its measured width, last frame's for a new text)
        local w, h = font:extents();
        D.w, D.h = w or 0, h or 0;
        font:pos(math.floor(s.ov_x - D.w), s.ov_y);
    end
end

--[[ The pet, height and ability lines ({ text, argb }; none hides them). Returns where the block is when it was
* dragged elsewhere than the settings say (x, y), else nil. --]]
function D.panel(lines, s)
    if (panel == nil) then return nil; end
    if (#lines == 0) then panel:hide(); pshown = nil; return nil; end
    local parts = {};
    for i, l in ipairs(lines) do
        local _, r, g, b = argb(l[2]);
        parts[i] = ('\\cs(%d,%d,%d)%s'):format(r, g, b, l[1]);
    end
    local t = table.concat(parts, '\n');
    if (t ~= pshown) then panel:text(t); pshown = t; end
    panel:show();
    local x, y = panel:pos();
    if (x ~= nil and (x ~= s.panel_x or y ~= s.panel_y)) then return x, y; end
    return nil;
end

-- the block placed where the settings say (after /xr set panel_x or a reload)
function D.panel_at(x, y) if (panel ~= nil) then panel:pos(x, y); end end

return D;
