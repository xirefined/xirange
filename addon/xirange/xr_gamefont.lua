--[[
* xirange - the game's own letters for the overlay, read from your game's files each time xirange loads (nothing is
* shipped or changed): the sheet "font font" in ROM\119\51.DAT (a 256 by 256 DXT3 texture: its lower half the names'
* letters, the game's menus' and nameplates' font; the period a small-font glyph at its top). The sheet is written as
* a PNG to xirange's config folder (Ashita's primitives load textures from files), with each digit's rectangle and
* where its baseline is, measured from the letters' own ink.
--]]

local bit = require 'bit';

local gf = {};

-- the order of the names' letter cells, as the game's records list them row by row (digits first)
local CHARS = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';

local function u16(s, p) return s:byte(p) + s:byte(p + 1) * 256; end
local function i16(s, p) local v = u16(s, p); return v >= 32768 and v - 65536 or v; end
local function u32(s, p) return u16(s, p) + u16(s, p + 2) * 65536; end

-- DXT3 to RGBA rows (a table of 256 strings of 1024 bytes), alpha rescaled so the sheet's fullest is opaque
local function decode(s, p, w, h)
    local px = {};                                -- px[y][x] = { r, g, b, a }
    local amax = 0;
    for by = 0, h / 4 - 1 do
        for bx = 0, w / 4 - 1 do
            local o = p + (by * (w / 4) + bx) * 16;
            local c0, c1, bits = u16(s, o + 8), u16(s, o + 10), u32(s, o + 12);
            local function rgb(c) return { bit.rshift(c, 11) * 255 / 31, bit.band(bit.rshift(c, 5), 63) * 255 / 63, bit.band(c, 31) * 255 / 31 }; end
            local p0, p1 = rgb(c0), rgb(c1);
            local pal = { p0, p1, {}, {} };
            for k = 1, 3 do pal[3][k] = (2 * p0[k] + p1[k]) / 3; pal[4][k] = (p0[k] + 2 * p1[k]) / 3; end
            for i = 0, 15 do
                local y, x = by * 4 + math.floor(i / 4), bx * 4 + i % 4;
                local a = bit.band(bit.rshift(s:byte(o + math.floor(i / 2)), 4 * (i % 2)), 15) * 17;
                local c = pal[bit.band(bit.rshift(bits, 2 * i), 3) + 1];
                px[y] = px[y] or {};
                px[y][x] = { c[1], c[2], c[3], a };
                if (a > amax) then amax = a; end
            end
        end
    end
    return px, amax;
end

-- a PNG of RGBA rows: stored (uncompressed) deflate blocks, so no compressor is needed
local crc_table = nil;
local function crc32(s, crc)
    if (crc_table == nil) then
        crc_table = {};
        for i = 0, 255 do
            local c = i;
            for _ = 1, 8 do c = bit.band(c, 1) ~= 0 and bit.bxor(0xEDB88320, bit.rshift(c, 1)) or bit.rshift(c, 1); end
            crc_table[i] = c;
        end
    end
    crc = bit.bnot(crc or 0);
    for i = 1, #s do crc = bit.bxor(crc_table[bit.band(bit.bxor(crc, s:byte(i)), 255)], bit.rshift(crc, 8)); end
    return bit.bnot(crc);
end
local function be32(v) return string.char(bit.band(bit.rshift(v, 24), 255), bit.band(bit.rshift(v, 16), 255), bit.band(bit.rshift(v, 8), 255), bit.band(v, 255)); end
local function chunk(kind, data) return be32(#data) .. kind .. data .. be32(crc32(kind .. data)); end
function gf.png(w, h, rows)
    local raw = {};
    for y = 0, h - 1 do raw[#raw + 1] = '\0' .. rows[y]; end
    raw = table.concat(raw);
    local a, b = 1, 0;                            -- (adler-32 of the raw data)
    for i = 1, #raw do a = (a + raw:byte(i)) % 65521; b = (b + a) % 65521; end
    local z, pos = { '\120\1' }, 1;
    while pos <= #raw do
        local n = math.min(65535, #raw - pos + 1);
        local last = pos + n > #raw and 1 or 0;
        z[#z + 1] = string.char(last, n % 256, math.floor(n / 256), (65535 - n) % 256, math.floor((65535 - n) / 256)) .. raw:sub(pos, pos + n - 1);
        pos = pos + n;
    end
    z[#z + 1] = be32(b * 65536 + a);
    return '\137PNG\r\n\26\n' .. chunk('IHDR', be32(w) .. be32(h) .. '\8\6\0\0\0') .. chunk('IDAT', table.concat(z)) .. chunk('IEND', '');
end

--[[ `data` into `file`, unless it already holds exactly that: true, or nil and why. Two games started together from one
* folder (multiboxing) both load: rewriting the file every load would cut it short under the other's first frame,
* which makes its texture from it (blank digits until a reload). The same game files make the same bytes, so the
* second finds them there and writes nothing. --]]
function gf.put(file, data)
    local f = io.open(file, 'rb');
    if (f ~= nil) then
        local had = f:read('*a');
        f:close();
        if (had == data) then return true; end
    end
    local out = io.open(file, 'wb');
    if (out == nil) then return nil, 'cannot write ' .. file; end
    out:write(data);
    out:close();
    return true;
end

-- the sheet's records: each letter cell's rectangle (x, y, w, h), in the game's order
local function cells(s)
    local name, out, p = 'font    font    ', {}, 1;
    while true do
        local j = s:find(name, p, true);
        if (j == nil) then break; end
        p = j + 1;
        local b = j + 16;
        if (b + 24 <= #s and s:byte(b) == 1) then
            local tw, th, tx, ty = i16(s, b + 1 + 16), i16(s, b + 1 + 18), i16(s, b + 1 + 20), i16(s, b + 1 + 22);
            if (ty >= 128 and tw <= 20 and th > 0 and th <= 27 and tx + tw <= 256) then out[#out + 1] = { tx, ty, tw, th }; end
        end
    end
    -- row by row (the row at 231 belongs with the one at 227), left to right
    table.sort(out, function (a, b)
        local ya, yb = a[2] == 231 and 227 or a[2], b[2] == 231 and 227 or b[2];
        if (ya ~= yb) then return ya < yb; end
        return a[1] < b[1];
    end);
    return out;
end

-- the lowest row of ink (alpha over half) in a rectangle, counted from its top
local function ink_bottom(px, amax, r)
    for y = r[4] - 1, 0, -1 do
        for x = 0, r[3] - 1 do
            local p = px[r[2] + y] and px[r[2] + y][r[1] + x];
            if (p and p[4] > amax * 0.5) then return y; end
        end
    end
    return r[4] - 1;
end

--[[ Reads the font from `dat` and writes the sheet to `png` (with `dir`, the number's letters each to a file of
* their own there too). Returns the glyphs: glyphs[char] = { x, y, w, h, base } (base: its baseline, from the cell's
* top), or nil and why. --]]
function gf.load(dat, png, dir)
    local f = io.open(dat, 'rb');
    if (f == nil) then return nil, 'cannot open ' .. dat; end
    local s = f:read('*a');
    f:close();
    local t = s:find('\161font    font    ', 1, true);
    if (t == nil) then return nil, 'no "font font" sheet in ' .. dat; end
    local w, h = u32(s, t + 21), u32(s, t + 25);
    if (w ~= 256 or h ~= 256 or s:sub(t + 57, t + 60) ~= '3TXD') then return nil, 'the sheet is not the 256 DXT3 one'; end
    local px, amax = decode(s, t + 17 + 40 + 12, w, h);
    if (amax == 0) then return nil, 'the sheet is empty'; end
    local rows = {};
    for y = 0, h - 1 do
        local r = {};
        for x = 0, w - 1 do
            local p = px[y][x];
            r[x + 1] = string.char(math.floor(p[1] + 0.5), math.floor(p[2] + 0.5), math.floor(p[3] + 0.5), math.min(255, math.floor(p[4] * 255 / amax + 0.5)));
        end
        rows[y] = table.concat(r);
    end
    local ok, why = gf.put(png, gf.png(w, h, rows));
    if (not ok) then return nil, why; end
    local cs = cells(s);
    if (#cs < 10) then return nil, ('%d letter cells found, not the digits'):format(#cs); end
    local glyphs = {};
    for i = 1, math.min(#cs, #CHARS) do
        local c = cs[i];
        glyphs[CHARS:sub(i, i)] = { c[1], c[2], c[3], c[4], base = ink_bottom(px, amax, c) + 1 };
    end
    -- the period: a small-font glyph at the sheet's top (4 by 11 at 23,13), its ink's bottom on the digits' baseline
    local dot = { 23, 13, 4, 11 };
    glyphs['.'] = { dot[1], dot[2], dot[3], dot[4], base = ink_bottom(px, amax, dot) + 1, small = true };
    -- (each of the number's letters in a file of its own too, for a loader that draws whole images only (Windower):
    -- <dir>/<c>.png, the period dot.png; glyphs[c].file says which)
    if (dir ~= nil) then
        for c in ('0123456789.'):gmatch('.') do
            local g = glyphs[c];
            local cut = {};
            for y = 0, g[4] - 1 do cut[y] = rows[g[2] + y]:sub(g[1] * 4 + 1, (g[1] + g[3]) * 4); end
            local file = ('%s/%s.png'):format(dir, c == '.' and 'dot' or c);
            local done, err = gf.put(file, gf.png(g[3], g[4], cut));
            if (not done) then return nil, err; end
            g.file = file;
        end
    end
    return glyphs;
end

return gf;
