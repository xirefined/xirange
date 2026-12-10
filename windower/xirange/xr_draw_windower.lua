--[[
* xirange - drawing on Windower 4: the number in the game's own letters (each read from your game's files into an
* image of its own, drawn with Windower's images library: it draws whole images, not parts of one) or a system font
* (its texts library); the pet, height and ability lines as a text block that can be dragged. Sized as on Ashita:
* size 1 is the game's names in its menus (their cells drawn at half size, on the game's interface scale).
* Windower places and sizes what addons draw in its interface's units (the window over Windower's UI scale: at scale
* 2 a 2560-wide window is 1280 units), not screen pixels; the settings keep screen pixels, as on Ashita, and are
* turned into units here (D.ui: screen pixels a unit).
--]]

local images = require('images');
local S      = require('xr_settings');
local texts  = require('texts');

local D = { glyphs = nil, why = nil, w = 0, h = 0, ui = 1 };
local MAX = 16;                                   -- (characters: 12 decimals and the number before them)
local imgs, font, panel = {}, nil, nil;
local BG = 'xirange_number_bg';                  -- (the box behind the game's letters: a plain quad, made before them)
local shown, fshown, pshown = nil, {}, nil;

-- a number with no trailing zeros, to 2 places (2, 1.5, 1.25)
local function num(x)
    local t = ('%.2f'):format(x or 0):gsub('0+$', ''):gsub('%.$', '');
    return t;
end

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

--[[ Once a second: the scale read again (a window resized, Windower's UI scale changed: the number's size, place and
* drag box, and the panel's place follow). Windower's units are screen pixels over it, so all of them move with it.
* `s`: the settings, for the panel's place. --]]
local next_scale = 0;
function D.rescale(now, s)
    if (now < next_scale) then return; end
    next_scale = now + 1;
    local k = ui_scale();
    if (k <= 0 or math.abs(k - D.ui) < 1e-6) then return; end
    D.ui = k;
    fshown.family = nil;                          -- (the font's size again: it is in units)
    if (panel ~= nil and s ~= nil) then D.panel_at(s.panel_x, s.panel_y); end
end

--[[ Made once: the game's letters from `dat` into `dir` (sheet.png, and each letter's own); the system font and the
* panel. If the game's letters cannot be read, D.why says why and the system font stands in. --]]
function D.init(gf, dat, dir, s)
    D.ui = ui_scale();
    D.ready = true;
    local g, why = nil, 'Windower does not say where the game is';
    if (dat ~= nil) then g, why = gf.load(dat, dir .. '/gamefont.png', dir); end
    D.glyphs, D.why = g, g == nil and why or nil;
    if (g ~= nil) then
        windower.prim.create(BG);                 -- (drawn in the order made: under the letters)
        windower.prim.set_color(BG, 0, 0, 0, 0);
        windower.prim.set_visibility(BG, false);
        for i = 1, MAX do
            imgs[i] = images.new({ texture = { path = g['0'].file, fit = false }, draggable = false, visible = false });
        end
    end
    font = texts.new('', { bg = { visible = false }, flags = { draggable = false },
                           text = { stroke = { width = 2, alpha = 255 } } });
    font:hide();
    panel = texts.new('', { pos = { x = math.floor(s.panel_x / D.ui), y = math.floor(s.panel_y / D.ui) }, bg = { visible = true, alpha = 90 }, flags = { draggable = true },
                            text = { font = 'Arial', size = 11, stroke = { width = 1, alpha = 200 } }, padding = 4 });
    panel:hide();
end

function D.destroy()
    if (#imgs > 0) then windower.prim.delete(BG); end
    for _, i in ipairs(imgs) do i:destroy(); end
    imgs, shown, fshown, pshown = {}, nil, {}, nil;
    if (font ~= nil) then font:destroy(); font = nil; end
    if (panel ~= nil) then panel:destroy(); panel = nil; end
end

local function hide_game()
    if (shown == nil) then return; end
    for _, i in ipairs(imgs) do i:hide(); end
    windower.prim.set_visibility(BG, false);
    shown = nil;
end

-- the text in the game's letters, its right end at x, its top at y (screen pixels), size times the game's; returns its
-- width, height (screen pixels)
local function draw_game(text, c, sx, sy, size, bga, bgs)
    local o = shown;
    if (o ~= nil and o.text == text and o.c == c and o.x == sx and o.y == sy and o.size == size and o.bga == bga and o.bgk == bgs.key and o.ui == D.ui) then return o.w, o.h; end
    local x, y = sx / D.ui, sy / D.ui;            -- (in Windower's units from here)
    local g, kd = D.glyphs, 0.5 * size;           -- (a name cell's texel, in units: the game's interface's own)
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
    -- the box behind (bga: its alpha, 0 none), round the letters' cells
    if (bga > 0 and #list > 0) then
        local pad, br, bgg, bb = bgs.pad, S.rgb(bgs.color);
        windower.prim.set_position(BG, math.floor(x - w - pad + 0.5), math.floor(y - pad + 0.5));
        windower.prim.set_size(BG, math.floor(w + 2 * pad + 0.5), math.floor(d[4] * kd + 2 * pad + 0.5));
        windower.prim.set_color(BG, bga, br, bgg, bb);
        windower.prim.set_visibility(BG, true);
    else
        windower.prim.set_visibility(BG, false);
    end
    shown = { text = text, c = c, x = sx, y = sy, size = size, bga = bga, bgk = bgs.key, ui = D.ui, w = w * D.ui, h = d[4] * kd * D.ui };
    return shown.w, shown.h;
end

--[[ Each frame: text ('' hides it) in colour c (ARGB), on the settings' kind ('game' or 'system'), right end ov_x,
* top ov_y, size ov_size (game) or the font's height (system). --]]
function D.draw(text, c, s)
    -- (nothing to show, as in most frames with xihdui: back before anything is made or asked of Windower)
    if (text == '') then hide_game(); if (font and font:visible()) then font:hide(); end D.w, D.h = 0, 0; return; end
    local game = s.ov_font == 'game' and D.glyphs ~= nil;
    local bga = s.ov_bg ~= false and math.floor(255 * (s.ov_bg_opacity or 0.7) + 0.5) or 0;   -- (the box behind it)
    local bgs = { color = s.ov_bg_color or '000000', pad = s.ov_bg_pad or 2 };
    bgs.key = bgs.color .. '/' .. bgs.pad;
    if (game) then
        if (font and font:visible()) then font:hide(); end
        D.w, D.h = draw_game(text, c, s.ov_x, s.ov_y, s.ov_size, bga, bgs);
    elseif (font) then
        hide_game();
        local f = s.font;
        local look = ('%s/%s/%s/%s'):format(tostring(f.italic), tostring(s.ov_outline), tostring(s.ov_outline_color), bgs.key);
        if (fshown.look ~= look) then
            font:italic(f.italic == true);
            local orr, og, ob = S.rgb(s.ov_outline_color);
            font:stroke_width(s.ov_outline or 2); font:stroke_color(orr, og, ob); font:stroke_alpha(255);
            fshown.look, fshown.bga = look, nil;   -- (the box again too: its colour or margin)
        end
        if (fshown.family ~= f.font_family or fshown.height ~= f.font_height or fshown.bold ~= f.bold) then
            -- (its height in screen pixels, as on Ashita: Windower's size is in points, on its units)
            font:font(f.font_family); font:size(math.max(4, math.floor(f.font_height * 0.75 / D.ui + 0.5))); font:bold(f.bold);
            fshown.family, fshown.height, fshown.bold = f.font_family, f.font_height, f.bold;
        end
        if (fshown.bga ~= bga) then
            local br, bgg, bb = S.rgb(bgs.color);
            font:bg_visible(bga > 0); font:bg_color(br, bgg, bb); font:bg_alpha(bga); font:pad(bgs.pad);
            fshown.bga = bga;
        end
        if (fshown.text ~= text or fshown.c ~= c) then
            local a, r, g, b = argb(c);
            font:text(text); font:color(r, g, b); font:alpha(a);
            fshown.text, fshown.c = text, c;
        end
        font:show();
        -- (its right end at ov_x: placed by its measured width, last frame's for a new text)
        local w, h = font:extents();
        D.w, D.h = (w or 0) * D.ui, (h or 0) * D.ui;
        font:pos(math.floor((s.ov_x - D.w) / D.ui), math.floor(s.ov_y / D.ui));
    end
end

--[[ The pet, height and ability lines ({ text, argb }; none hides them). Returns where the block is when it was
* dragged elsewhere than the settings say (x, y), else nil. --]]
function D.panel(lines, s)
    if (panel == nil) then return nil; end
    if (#lines == 0) then if (pshown ~= nil) then panel:hide(); pshown = nil; end return nil; end
    local parts = {};
    for i, l in ipairs(lines) do
        local _, r, g, b = argb(l[2]);
        parts[i] = ('\\cs(%d,%d,%d)%s'):format(r, g, b, l[1]);
    end
    local t = table.concat(parts, '\n');
    if (t ~= pshown) then panel:text(t); pshown = t; end
    panel:show();
    -- (where it is, in screen pixels: dragged, when that is not where the settings put it)
    local x, y = panel:pos();
    if (x == nil) then return nil; end
    if (math.floor(x) ~= math.floor(s.panel_x / D.ui) or math.floor(y) ~= math.floor(s.panel_y / D.ui)) then
        return math.floor(x * D.ui + 0.5), math.floor(y * D.ui + 0.5);
    end
    return nil;
end

-- what is drawn now, for //xr status and the report: the letters' images (each one's file, place and size) or the font
function D.describe()
    if (shown ~= nil) then
        local parts = {};
        for i, im in ipairs(imgs) do
            if (im:visible()) then
                local x, y = im:pos();
                local w, h = im:size();
                parts[#parts + 1] = ('%s at %d,%d %dx%d'):format(tostring(im:path()):match('[^\\/]+$') or '?', x or -1, y or -1, w or -1, h or -1);
            end
        end
        -- (the images 4 to a line: each line short enough to read in the chat)
        local out = { ('drawn: "%s" in the game\'s letters, Windower\'s units %s pixels each'):format(shown.text, num(D.ui)) };
        for i = 1, #parts, 4 do out[#out + 1] = 'drawn images: ' .. table.concat(parts, '; ', i, math.min(i + 3, #parts)); end
        return out;
    end
    if (font ~= nil and fshown.text ~= nil and font:visible()) then
        local x, y = font:pos();
        return { ('drawn: "%s" in %s at %d,%d, Windower\'s units %s pixels each'):format(fshown.text, tostring(fshown.family), x or -1, y or -1, num(D.ui)) };
    end
    return { ('drawn: nothing, interface scale %s, %d images'):format(num(D.ui), #imgs) };
end

--[[ Dragging the number, as Windower's own text boxes are dragged (its mouse event, in its units): pressed on it,
* it follows the mouse; let go, `done` is called with its new right end and top in screen pixels. Returns true for a
* mouse event that was the number's (the game then does not get it). --]]
local drag = nil;
function D.mouse(kind, x, y, s, moved, done)
    if (kind == 1 and D.w > 0) then
        local r, t = s.ov_x / D.ui, s.ov_y / D.ui;
        local w, h = D.w / D.ui, math.max(D.h / D.ui, 8);
        if (x >= r - w and x <= r and y >= t and y <= t + h) then drag = { dx = r - x, dy = t - y }; return true; end
    elseif (kind == 0 and drag ~= nil) then
        moved(math.floor((x + drag.dx) * D.ui + 0.5), math.floor((y + drag.dy) * D.ui + 0.5));
        return true;
    elseif (kind == 2 and drag ~= nil) then
        drag = nil; done();
        return true;
    end
    return false;
end

-- where DistancePlus puts its number (its default: the right end 178 units from the window's right edge, the top
-- 21 units down), in screen pixels
function D.distanceplus_place()
    local k = ui_scale();                         -- (read now: this can be asked before D.init)
    local w = windower.get_windower_settings();
    local ux = (w and w.ui_x_res and w.ui_x_res > 0) and w.ui_x_res or 1920 / k;
    return math.floor((ux - 178) * k + 0.5), math.floor(21 * k + 0.5);
end

-- the block placed where the settings say (after /xr set panel_x or a reload)
function D.panel_at(x, y) if (panel ~= nil) then panel:pos(math.floor(x / D.ui), math.floor(y / D.ui)); end end

return D;
