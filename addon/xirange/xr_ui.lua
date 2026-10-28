--[[
* xirange - the settings window (/xr), in tabs: Distance (the colour mode, digits, where it is drawn), More (pet,
* height, ability list), Ranged (the True Shot and Square Shot bands, the calibration log), Status.
--]]

require 'common';
local imgui = require 'imgui';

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
local W = 210;                                    -- (sliders' width)
local function head(name) imgui.Spacing(); imgui.TextColored(HEAD, name); imgui.Separator(); imgui.Spacing(); end
local function note(t) imgui.PushTextWrapPos(0); imgui.TextDisabled(t); imgui.PopTextWrapPos(); end
local function check(label, v, t) local c = { v == true }; local ch = imgui.Checkbox(label, c); tip(t); return ch, c[1]; end
local function fslider(label, v, lo, hi, fmt, t)
    local c = { v }; imgui.PushItemWidth(W); local ch = imgui.SliderFloat(label, c, lo, hi, fmt or '%.2f'); imgui.PopItemWidth(); tip(t); return ch, c[1];
end
local function islider(label, v, lo, hi, t)
    local c = { v }; imgui.PushItemWidth(W); local ch = imgui.SliderInt(label, c, lo, hi, '%d'); imgui.PopItemWidth(); tip(t); return ch, c[1];
end
local MODE_TIPS = {
    auto = 'The mode your job uses. Mage jobs: Magic. COR: Gun. NIN: Ninjutsu. RNG: from the ranged weapon. Others: Plain.',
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
    local ch, v = islider('After the point##xr_dec', s.decimals, 0, 12, 'Digits after the point. 2 is a hundredth of a yalm. 12 is a test mode.');
    if (ch) then s.decimals = v; env.save(); end

    head('Where');
    ch, v = check('In the Target window (xihdui)##xr_hdui', s.hdui, 'Drawn by xihdui in the Target window, beside its title. Without xihdui, a font of its own shows it.');
    if (ch) then s.hdui = v; env.save(); end
    if (s.hdui) then
        imgui.Text('Side:');
        for _, o in ipairs({ { 'auto', 'Auto', 'Right of the title. Left of it while the game draws an icon there (a player\'s "?").' },
                             { 'right', 'Right', 'Right of the title, always.' }, { 'left', 'Left', 'Left of the title, always.' } }) do
            imgui.SameLine();
            if (imgui.RadioButton(o[2] .. '##xr_side_' .. o[1], s.hd_side == o[1])) then s.hd_side = o[1]; env.save(); end
            tip(o[3]);
        end
        if (s.hd_side == 'left') then
            ch, v = fslider('Gap##xr_gapl', s.hd_gap_left or 3, -10, 40, '%.1f', 'Room between the number and the title. More moves it left. In the game\'s interface units.');
            if (ch) then s.hd_gap_left = v; env.save(); end
        else
            ch, v = fslider('Right end##xr_dx', s.hd_dx, 30, 70, '%.1f', 'How far right of the title\'s middle the number ends. In the game\'s interface units.');
            if (ch) then s.hd_dx = v; env.save(); end
        end
        ch, v = fslider('Up or down##xr_dy', s.hd_dy, -8, 8, '%.1f', 'Its baseline below the title\'s. Less is higher.');
        if (ch) then s.hd_dy = v; env.save(); end
        ch, v = fslider('Size##xr_size', s.hd_size, 0.5, 1.2, '%.2f', 'Its letters\' size, the game\'s names\' size being 1. A long number is drawn smaller to fit.');
        if (ch) then s.hd_size = v; env.save(); end
    end
    note('Without xihdui, drag the number to move it.');
    ch, v = islider('Font size##xr_font', s.font.font_height, 8, 48, 'The number\'s size when it is not in the Target window.');
    if (ch) then s.font.font_height = v; env.save(); env.refont(); end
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
        for _, a in ipairs(env.st.abilities) do imgui.Text(('%-24s %5.1f'):fmt(a.name, a.range)); end
    end
end

local function tab_ranged(env, s)
    local core = env.core;
    note('A shot\'s bands, in yalms before both model sizes are added. The defaults are DistancePlus\'s.');
    for _, kind in ipairs({ 'bow', 'xbow', 'gun' }) do
        head(core.MODE_NAMES[kind]);
        local b, d = core.bands(kind, s.bands), core.RANGED[kind];
        local function band(key, label, t)
            local ch, v = fslider(label .. '##xr_' .. kind .. key, b[key], 0, 25, '%.2f', t);
            if (ch) then s.bands[kind] = s.bands[kind] or T{}; s.bands[kind][key] = v; env.save(); end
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
        imgui.Text(('Target: %s'):fmt(st.t_name or '?'));
        imgui.Text(('Distance: %.4f'):fmt(st.d));
        imgui.Text(('Sizes: you %.2f, target %.2f'):fmt(st.my_size or 0, st.t_size or 0));
        imgui.Text(('Height: %+.2f'):fmt(st.dh or 0));
    else
        imgui.TextDisabled('No target.');
    end
    imgui.Text(st.drawn and 'Drawn by xihdui.' or (#env.hd_names > 0 and 'xihdui found; the font shows it now.' or 'xihdui not loaded.'));
    if (st.err) then note('Last error: ' .. tostring(st.err)); end
end

function ui.draw(env)
    imgui.SetNextWindowSize({ 380, 520 }, ImGuiCond_FirstUseEver or 4);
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
