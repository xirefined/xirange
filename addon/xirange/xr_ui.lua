--[[
* xirange - the settings window (/xr), in tabs: Distance (the colour mode, digits, who draws it, the overlay), More (pet,
* height, ability list), Ranged (the True Shot and Square Shot bands, the calibration log), Status.
--]]

require 'common';
local imgui = require 'imgui';
local S     = require 'xr_settings';

local ui = T{ open = { false } };

-- a hovered setting's tooltip: each sentence on a line of its own, wrapped at about 24 characters' widths
local function tip(t)
    if (not imgui.IsItemHovered()) then return; end
    local fs = imgui.GetFontSize();
    imgui.BeginTooltip();
    imgui.PushTextWrapPos((type(fs) == 'number' and fs or 13) * 24);
    imgui.TextUnformatted((t:gsub('([%.%?!]) +([%u%d])', '%1\n%2')));   -- (a sentence ends, the next begins)
    imgui.PopTextWrapPos();
    imgui.EndTooltip();
end

local HEAD = { 0.95, 0.80, 0.45, 1.0 };          -- (sections' titles: the game's gold)
local W = 210;                                    -- (sliders' width, at ImGui's own font size)
-- n pixels at ImGui's own font size (13), on ImGui's scale now (another addon may scale it all, imguiscale's 2.5 say)
local function px(n) local fs = imgui.GetFontSize(); return n * (type(fs) == 'number' and fs > 0 and fs / 13 or 1); end
local function head(name) imgui.Spacing(); imgui.TextColored(HEAD, name); imgui.Separator(); imgui.Spacing(); end
-- (ImGui's Text calls read their text as a printf format: a % in it, an error's say, doubled)
local function pct(t) return (tostring(t):gsub('%%', '%%%%')); end
local function note(t) imgui.PushTextWrapPos(0); imgui.TextDisabled(pct(t)); imgui.PopTextWrapPos(); end
local function check(label, v, t) local c = { v == true }; local ch = imgui.Checkbox(label, c); tip(t); return ch, c[1]; end
-- sliders: changed (applied at once), the value, and done (let go after a change: saved then, not each frame)
local function fslider(label, v, lo, hi, fmt, t)
    local c = { v }; imgui.PushItemWidth(px(W)); local ch = imgui.SliderFloat(label, c, lo, hi, fmt or '%.2f'); imgui.PopItemWidth();
    local done = imgui.IsItemDeactivatedAfterEdit(); tip(t); return ch, c[1], done;
end
local function islider(label, v, lo, hi, t)
    local c = { v }; imgui.PushItemWidth(px(W)); local ch = imgui.SliderInt(label, c, lo, hi, '%d'); imgui.PopItemWidth();
    local done = imgui.IsItemDeactivatedAfterEdit(); tip(t); return ch, c[1], done;
end
-- a colour setting (xr_settings.lua's), typed as RRGGBB: kept when it is one, on leaving the field
local function hex(label, key, s, env, t)
    local e = S.find(key, 'ashita');
    local buf = { S.get(s, e) };
    imgui.PushItemWidth(px(80));
    imgui.InputText(label, buf, 8);
    if (imgui.IsItemDeactivatedAfterEdit() and S.set(s, e, buf[1]) ~= nil) then env.save(); end
    imgui.PopItemWidth();
    tip(t);
end
local MODE_TIPS = {
    auto = 'The mode your job uses. Mage jobs: Magic. COR: Gun. NIN: Ninjutsu. RNG: from the ranged weapon. Other jobs go by their support job the same way. Otherwise: Plain.',
    bow = 'Blue: True Shot. Green: Square Shot. Yellow: in reach. White: out of reach.',
    xbow = 'Blue: True Shot. Green: Square Shot. Yellow: in reach. White: out of reach.',
    gun = 'Blue: True Shot. Green: Square Shot. Yellow: in reach. White: out of reach.',
    magic = 'Green: in casting range (20 yalms and both sizes). White: too far.',
    ninjutsu = 'Green: in casting range (16.1 yalms and both sizes). White: too far.',
    plain = 'White, always.',
};

local function tab_distance(env, s)
    head('Colours');
    for _, m in ipairs(env.core.MODES) do
        if (imgui.RadioButton(env.core.MODE_NAMES[m] .. '##xr_mode_' .. m, s.mode == m)) then s.mode = m; env.save(); end
        tip(MODE_TIPS[m]);
    end
    if (s.mode == 'auto') then note(('Now: %s.'):fmt(env.core.MODE_NAMES[env.st.mode] or env.st.mode)); end

    head('Digits');
    local ch, v, done = islider('After the point##xr_dec', s.decimals, 0, 12, 'Digits after the point. 2 is a hundredth of a yalm. 12 is a test mode.');
    if (ch) then s.decimals = v; end
    if (done) then env.save(); end

    ch, v = check('Only for what you can act on##xr_kind', s.by_kind ~= false, 'Ranged and ninjutsu colours show only on monsters you can fight: not dead ones, not ones another party has claimed.\nMagic colours also show on players, party members, trusts and pets, and on a dead player for Raise.\nAbilities are green only on targets they can be used on.\nNPCs, doors and the like stay white.\nOff: every target is coloured, as in DistancePlus.');
    if (ch) then s.by_kind = v; env.save(); end

    head('Where');
    ch, v = check('Controlled by xihdui##xr_byx', s.by_xihdui, 'xihdui decides: with its "Distance in the Target window" on, it shows the number there and this overlay steps aside. Off: always this overlay.');
    if (ch) then s.by_xihdui = v; env.save(); end
    -- (what /xr status says: xihdui may show it with nothing drawn, its Network window only or no Target window up)
    if (s.by_xihdui) then note(env.where()); end

    head('Overlay');
    for _, o in ipairs({ { 'game', 'The game\'s letters', 'The game\'s own letters, read from your game\'s files.' },
                         { 'system', 'A system font', 'A font installed in Windows, by name.' } }) do
        if (o[1] ~= 'game') then imgui.SameLine(); end
        if (imgui.RadioButton(o[2] .. '##xr_ovf_' .. o[1], s.ov_font == o[1])) then s.ov_font = o[1]; env.save(); end
        tip(o[3]);
    end
    if (env.ov.why ~= nil) then note(('The game\'s letters could not be read (%s): the system font stands in.'):fmt(env.ov.why)); end
    if (s.ov_font == 'game') then
        ch, v, done = fslider('Size##xr_ovsize', s.ov_size, 0.5, 4, '%.2f', 'The letters\' size. 1 is the size of the names in the game\'s menus.');
        if (ch) then s.ov_size = v; end
        if (done) then env.save(); end
    else
        local buf = { s.font.font_family };
        imgui.PushItemWidth(px(W));
        if (imgui.InputText('Font##xr_family', buf, 64)) then s.font.font_family = buf[1]; end
        if (imgui.IsItemDeactivatedAfterEdit()) then env.save(); end
        imgui.PopItemWidth();
        tip('A font installed in Windows, by its name (Arial, Segoe UI...).');
        ch, v, done = islider('Font size##xr_font', s.font.font_height, 8, 96, 'The letters\' height, in screen pixels.');
        if (ch) then s.font.font_height = v; end
        if (done) then env.save(); end
        ch, v = check('Bold##xr_bold', s.font.bold, 'Bold letters.');
        if (ch) then s.font.bold = v; env.save(); end
        imgui.SameLine();
        ch, v = check('Italic##xr_italic', s.font.italic == true, 'Letters in italics.');
        if (ch) then s.font.italic = v; env.save(); end
        ch, v, done = islider('Outline##xr_outline', s.ov_outline or 2, 0, 6, 'An outline round the letters (0: none). Ashita draws it at its own width: any number above 0 is on.');
        if (ch) then s.ov_outline = v; end
        if (done) then env.save(); end
        hex('Outline colour##xr_outc', 'outline_color', s, env, 'The outline\'s colour, as RRGGBB (000000 black).');
    end
    ch, v = check('Black box behind it##xr_ovbg', s.ov_bg ~= false, 'A black box behind the number, to read it over bright ground (as DistancePlus has). Not in the Target window.');
    if (ch) then s.ov_bg = v; env.save(); end
    if (s.ov_bg ~= false) then
        ch, v, done = fslider('Box\'s opacity##xr_ovbga', s.ov_bg_opacity or 0.7, 0, 1, '%.2f', '1 is solid, 0 none.');
        if (ch) then s.ov_bg_opacity = v; end
        if (done) then env.save(); end
        hex('Box\'s colour##xr_bgc', 'ov_bg_color', s, env, 'The box\'s colour, as RRGGBB (000000 black).');
        ch, v, done = islider('Box\'s margin##xr_bgpad', s.ov_bg_pad or 2, 0, 12, 'Its margin round the number, in the game\'s interface units.');
        if (ch) then s.ov_bg_pad = v; end
        if (done) then env.save(); end
    end
    ch, v, done = islider('Right end##xr_ovx', s.ov_x, 0, 7680, 'Where the number ends, from the screen\'s left edge. In screen pixels.');
    if (ch) then s.ov_x = v; end
    if (done) then env.save(); end
    ch, v, done = islider('Top##xr_ovy', s.ov_y, 0, 4320, 'The number\'s top, from the screen\'s top edge. In screen pixels.');
    if (ch) then s.ov_y = v; end
    if (done) then env.save(); end
    note('Or drag it: while this window is open, it can be dragged (with a target).');
end

local function tab_more(env, s)
    head('Shown');
    local ch, v = check('Pet\'s distance##xr_pet', s.show_pet, 'Your pet\'s distance from you. Green within a command\'s reach (BST, SMN). Not for DRG\'s wyvern.');
    if (ch) then s.show_pet = v; env.save(); end
    ch, v = check('Height##xr_height', s.show_height, 'How far the target is above you (less: below). Green when far enough to avoid a ground area. Red when not.');
    if (ch) then s.show_height = v; env.save(); end
    ch, v = check('Abilities##xr_abilities', s.show_abilities, 'Your abilities that act on a target. Green when it is in reach.');
    if (ch) then s.show_abilities = v; env.save(); end
    note('These show in a small window: drag it where you want it.');
    if (s.show_abilities) then
        head('Abilities and their reach');
        if (#env.st.abilities == 0) then note('None yet (read a moment after a job change).'); end
        for _, a in ipairs(env.st.abilities) do imgui.Text(('%-24s %5.1f'):fmt(pct(a.name), a.range)); end
    end
end

local function tab_ranged(env, s)
    local core = env.core;
    note('A shot\'s bands, in yalms before both model sizes are added. The defaults are DistancePlus\'s.');
    for _, kind in ipairs({ 'bow', 'xbow', 'gun' }) do
        head(core.MODE_NAMES[kind]);
        local b, d = core.bands(kind, s.bands), core.RANGED[kind];
        -- (a band's start no farther than its end: each slider stops at the other, typed numbers too)
        local function band(key, label, t)
            local pre = key:sub(1, -3);
            local lo, hi = key:sub(-2) == 'lo' and 0 or b[pre .. 'lo'], key:sub(-2) == 'hi' and 25 or b[pre .. 'hi'];
            local ch, v, done = fslider(label .. '##xr_' .. kind .. key, b[key], lo, hi, '%.2f', t);
            if (ch) then s.bands[kind] = s.bands[kind] or T{}; s.bands[kind][key] = math.max(lo, math.min(hi, v)); end
            if (done) then env.save(); end
        end
        band('true_lo', 'True Shot from', 'Nearer than this: Square Shot, not True Shot.');
        band('true_hi', 'True Shot to', 'Farther than this: Square Shot, not True Shot.');
        band('sq_lo', 'Square Shot from', 'Nearer than this: neither.');
        band('sq_hi', 'Square Shot to', 'Farther than this: neither.');
        if (s.bands[kind] ~= nil) then
            if (imgui.Button('Back to the defaults##xr_reset_' .. kind)) then s.bands[kind] = nil; env.save(); end
            tip(('True Shot %.2f to %.2f, Square Shot %.2f to %.2f.'):fmt(d.true_lo, d.true_hi, d.sq_lo, d.sq_hi));
        end
    end
    head('Calibration');
    local ch, v = check('Log my ranged hits##xr_log', s.log_hits, 'Each of your ranged hits, with what the game said of it and how far the target was. Kept in calib.csv.');
    if (ch) then s.log_hits = v; env.save(); end
    if (imgui.Button('What the hits say##xr_learn')) then env.learn(); end
    tip('The distances each kind of hit was seen at, in the chat log. Set the bands from them.');
end

local function tab_status(env)
    local st = env.st;
    head('Now');
    imgui.Text(('Mode: %s'):fmt(env.core.MODE_NAMES[st.mode] or st.mode));
    if (st.t ~= 0) then
        imgui.Text(('Target: %s'):fmt(pct(st.t_name or '?')));
        imgui.Text(('Distance: %.4f'):fmt(st.d));
        imgui.Text(('Sizes: you %.2f, target %.2f'):fmt(st.my_size or 0, st.t_size or 0));
        imgui.Text(('Height: %+.2f'):fmt(st.dh or 0));
    else
        imgui.TextDisabled('No target.');
    end
    imgui.Text(env.where());
    if (st.err) then note('Last error: ' .. tostring(st.err)); end
end

function ui.draw(env)
    imgui.SetNextWindowSize({ px(380), px(520) }, ImGuiCond_FirstUseEver or 4);
    if (imgui.Begin(('xirange %s###xr_settings'):fmt(env.version), ui.open, ImGuiWindowFlags_NoCollapse or 0)) then
        if (imgui.BeginTabBar('##xr_tabs')) then
            if (imgui.BeginTabItem('Distance')) then tab_distance(env, env.s); imgui.EndTabItem(); end
            if (imgui.BeginTabItem('More')) then tab_more(env, env.s); imgui.EndTabItem(); end
            if (imgui.BeginTabItem('Ranged')) then tab_ranged(env, env.s); imgui.EndTabItem(); end
            if (imgui.BeginTabItem('Status')) then tab_status(env); imgui.EndTabItem(); end
            imgui.EndTabBar();
        end
    end
    imgui.End();
end

return ui;
